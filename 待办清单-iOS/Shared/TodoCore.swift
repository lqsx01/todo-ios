import Foundation

// MARK: - 重复方式

enum RepeatMode: Int, Codable, CaseIterable, Identifiable {
    case daily = 0
    case workday = 1
    case skipHoliday = 2

    var id: Int { rawValue }

    var short: String {
        switch self {
        case .daily: return "每天"
        case .workday: return "工作日"
        case .skipHoliday: return "跳节假日"
        }
    }

    var full: String {
        switch self {
        case .daily: return "每天"
        case .workday: return "工作日（跳过法定节假日，补班日照常）"
        case .skipHoliday: return "每天，但跳过法定节假日"
        }
    }
}

// MARK: - 一条待办

struct Todo: Codable, Identifiable, Equatable {
    var id: String
    var text: String
    var hour: Int
    var minute: Int
    var mode: RepeatMode
    var done: Bool
    /// 打勾那天的 yyyyMMdd，用来隔天自动重置
    var doneDay: Int

    init(id: String = UUID().uuidString,
         text: String,
         hour: Int = 23,
         minute: Int = 0,
         mode: RepeatMode = .daily,
         done: Bool = false,
         doneDay: Int = 0) {
        self.id = id
        self.text = text
        self.hour = hour
        self.minute = minute
        self.mode = mode
        self.done = done
        self.doneDay = doneDay
    }
}

// MARK: - 共享存储（App 与小组件共用 App Group）

enum Shared {
    /// 与 project.yml 里的 App Group 保持一致
    static let groupID = "group.com.doubao.glasstodo"
    static let todosKey = "todos.v1"
    static let soundKindKey = "sound_kind"
    static let soundNameKey = "sound_name"
    static let pickModeKey = "pick_mode"
    static let pickHourKey = "pick_hour"
    static let pickMinuteKey = "pick_minute"

    static var defaults: UserDefaults {
        UserDefaults(suiteName: groupID) ?? UserDefaults.standard
    }

    static func dayInt(_ date: Date = Date()) -> Int {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "yyyyMMdd"
        return Int(f.string(from: date)) ?? 0
    }

    static func timeText(_ hour: Int, _ minute: Int) -> String {
        String(format: "%02d:%02d", hour, minute)
    }

    static func patternLong(_ mode: RepeatMode, _ hour: Int, _ minute: Int) -> String {
        "\(mode.short) \(timeText(hour, minute))"
    }
}

enum TodoStore {

    static func load() -> [Todo] {
        guard let data = Shared.defaults.data(forKey: Shared.todosKey) else { return [] }
        return (try? JSONDecoder().decode([Todo].self, from: data)) ?? []
    }

    static func save(_ list: [Todo]) {
        guard let data = try? JSONEncoder().encode(list) else { return }
        Shared.defaults.set(data, forKey: Shared.todosKey)
    }

    static func add(_ todo: Todo) {
        var list = load()
        list.append(todo)
        save(list)
    }

    static func remove(id: String) {
        save(load().filter { $0.id != id })
    }

    static func setDone(_ id: String, _ done: Bool) {
        var list = load()
        guard let i = list.firstIndex(where: { $0.id == id }) else { return }
        list[i].done = done
        list[i].doneDay = done ? Shared.dayInt() : 0
        save(list)
    }

    static func toggle(_ id: String) {
        let list = load()
        guard let t = list.first(where: { $0.id == id }) else { return }
        setDone(id, !t.done)
    }

    /// 隔天把打勾清掉；有变更返回 true
    @discardableResult
    static func resetDoneIfNewDay() -> Bool {
        var list = load()
        let today = Shared.dayInt()
        var changed = false
        for i in list.indices where list[i].done {
            let d = list[i].doneDay
            // 老数据（没记日期）按“今天打的勾”处理，明天再重置
            if d == 0 {
                list[i].doneDay = today
                changed = true
            } else if d != today {
                list[i].done = false
                list[i].doneDay = 0
                changed = true
            }
        }
        if changed { save(list) }
        return changed
    }

    static func clearDone() {
        var list = load()
        list.removeAll { $0.done }
        save(list)
    }

    static func pendingCount() -> Int {
        load().filter { !$0.done }.count
    }

    // MARK: 新建待办的默认提醒

    static var pickHour: Int {
        get {
            if Shared.defaults.object(forKey: Shared.pickHourKey) == nil { return 23 }
            return Shared.defaults.integer(forKey: Shared.pickHourKey)
        }
        set { Shared.defaults.set(newValue, forKey: Shared.pickHourKey) }
    }

    static var pickMinute: Int {
        get { Shared.defaults.integer(forKey: Shared.pickMinuteKey) }
        set { Shared.defaults.set(newValue, forKey: Shared.pickMinuteKey) }
    }

    static var pickMode: RepeatMode {
        get { RepeatMode(rawValue: Shared.defaults.integer(forKey: Shared.pickModeKey)) ?? .daily }
        set { Shared.defaults.set(newValue.rawValue, forKey: Shared.pickModeKey) }
    }
}

// MARK: - 节假日表（国务院 2026 / 2027 放假与调休补班）

enum HolidayTable {
    /// 放假日（这些天不提醒）
    static let holidays: Set<Int> = [
        // 2026
        20260101, 20260102, 20260103,
        20260215, 20260216, 20260217, 20260218, 20260219, 20260220, 20260221, 20260222, 20260223,
        20260404, 20260405, 20260406,
        20260501, 20260502, 20260503, 20260504, 20260505,
        20260619, 20260620, 20260621,
        20260925, 20260926, 20260927,
        20261001, 20261002, 20261003, 20261004, 20261005, 20261006, 20261007,
        // 2027
        20270101, 20270102, 20270103,
        20270205, 20270206, 20270207, 20270208, 20270209, 20270210, 20270211, 20270212, 20270213,
        20270403, 20270404, 20270405,
        20270501, 20270502, 20270503, 20270504, 20270505,
        20270609,
        20270915,
        20271001, 20271002, 20271003, 20271004, 20271005, 20271006, 20271007
    ]

    /// 调休补班日（周末但算上班）
    static let workdays: Set<Int> = [
        20260104, 20260214, 20260228, 20260509, 20260920, 20261010,
        20270131, 20270214, 20270508, 20270926, 20271009
    ]

    /// 这一天要不要提醒
    static func matches(_ mode: RepeatMode, _ date: Date) -> Bool {
        let day = Shared.dayInt(date)
        let weekday = Calendar.current.component(.weekday, from: date) // 1=周日 7=周六

        if mode == .skipHoliday {
            return !holidays.contains(day)
        }
        if mode == .daily {
            return true
        }
        // workday
        if workdays.contains(day) { return true }
        if holidays.contains(day) { return false }
        return weekday != 1 && weekday != 7
    }
}

// MARK: - 提醒音乐

enum SoundChoice: Equatable {
    case systemDefault
    case silent
    /// 工程里自带的音频（需命名为 reminder.caf / reminder.aiff，≤30 秒）
    case bundled

    static func current() -> SoundChoice {
        switch Shared.defaults.integer(forKey: Shared.soundKindKey) {
        case 1: return .silent
        case 2: return .bundled
        default: return .systemDefault
        }
    }

    static func set(_ choice: SoundChoice) {
        let kind: Int
        switch choice {
        case .systemDefault: kind = 0
        case .silent: kind = 1
        case .bundled: kind = 2
        }
        Shared.defaults.set(kind, forKey: Shared.soundKindKey)
    }

    var name: String {
        switch self {
        case .systemDefault: return "系统默认提示音"
        case .silent: return "静音"
        case .bundled: return "自带音乐（reminder.caf）"
        }
    }

    var displayName: String {
        if self == .bundled,
           let custom = Shared.defaults.string(forKey: Shared.soundNameKey),
           !custom.isEmpty {
            return custom
        }
        return name
    }
}
