import Foundation
import UserNotifications

/// iOS 的提醒：把未来 40 天内要响的每一次都排成一条本地通知（一次性）。
/// 这样“工作日 / 跳过法定节假日 / 补班日”都能精确表达，不受系统重复规则限制。
enum ReminderService {

    static let idPrefix = "todo."

    /// 会请求系统通知权限（首次自动弹窗）
    static func requestAuthIfNeeded() {
        let center = UNUserNotificationCenter.current()
        center.getNotificationSettings { settings in
            guard settings.authorizationStatus == .notDetermined else { return }
            center.requestAuthorization(options: [.alert, .sound, .badge]) { _, _ in }
        }
    }

    static func authStatusText(_ completion: @escaping (String) -> Void) {
        UNUserNotificationCenter.current().getNotificationSettings { s in
            let text: String
            switch s.authorizationStatus {
            case .authorized, .provisional, .ephemeral: text = "开"
            case .denied: text = "关"
            default: text = "未设置"
            }
            DispatchQueue.main.async { completion(text) }
        }
    }

    /// 重新排全部提醒
    static func sync() {
        let center = UNUserNotificationCenter.current()
        center.removeAllPendingNotificationRequests()

        let todos = TodoStore.load().filter { !$0.done }
        guard !todos.isEmpty else { return }

        let cal = Calendar.current
        let now = Date()
        var plans: [(Date, Todo)] = []

        for t in todos {
            for offset in 0..<40 {
                guard let day = cal.date(byAdding: .day, value: offset, to: cal.startOfDay(for: now)) else { continue }
                guard HolidayTable.matches(t.mode, day) else { continue }
                var comps = cal.dateComponents([.year, .month, .day], from: day)
                comps.hour = t.hour
                comps.minute = t.minute
                comps.second = 0
                guard let at = cal.date(from: comps), at.timeIntervalSince(now) > 5 else { continue }
                plans.append((at, t))
            }
        }

        plans.sort { $0.0 < $1.0 }
        // iOS 每个 App 最多 64 条待发通知，留出余量按时间先后取 60 条
        for (index, plan) in plans.prefix(60).enumerated() {
            let todo = plan.1
            let content = UNMutableNotificationContent()
            content.title = "该做：\(todo.text)"
            content.body = "\(Shared.patternLong(todo.mode, todo.hour, todo.minute)) 提醒"
            switch SoundChoice.current() {
            case .systemDefault:
                content.sound = .default
            case .silent:
                content.sound = nil
            case .bundled:
                content.sound = UNNotificationSound(named: UNNotificationSoundName("reminder.caf"))
            }
            let comps = cal.dateComponents([.year, .month, .day, .hour, .minute], from: plan.0)
            let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)
            let request = UNNotificationRequest(identifier: "\(idPrefix)\(todo.id).\(index)",
                                                content: content,
                                                trigger: trigger)
            center.add(request, withCompletionHandler: nil)
        }
    }

    /// 10 秒后的测试提醒（用来验证权限、声音、弹窗）
    static func scheduleTest() {
        let content = UNMutableNotificationContent()
        content.title = "待办清单 · 测试提醒"
        content.body = "看到这条，说明通知是通的"
        switch SoundChoice.current() {
        case .systemDefault: content.sound = .default
        case .silent: content.sound = nil
        case .bundled: content.sound = UNNotificationSound(named: UNNotificationSoundName("reminder.caf"))
        }
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 10, repeats: false)
        UNUserNotificationCenter.current().add(
            UNNotificationRequest(identifier: "test.\(Int(Date().timeIntervalSince1970))",
                                  content: content,
                                  trigger: trigger),
            withCompletionHandler: nil)
    }

    static func cancelAll() {
        UNUserNotificationCenter.current().removeAllPendingNotificationRequests()
    }
}
