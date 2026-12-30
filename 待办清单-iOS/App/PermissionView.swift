import SwiftUI
import UserNotifications
import UIKit

/// 权限设置：看当前通知权限，一键跳系统设置
struct PermissionView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var status = "未设置"
    @State private var alertStyle = ""

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 14) {
                Text("通知权限：\(status)")
                    .font(.system(size: 18, weight: .bold))
                    .foregroundColor(Theme.text)

                Text("iOS 的提醒依赖系统通知：要允许「通知」，并建议打开「声音」和「横幅/锁定屏幕」。没授权的话，到点不会弹也不会响。")
                    .font(.system(size: 14))
                    .foregroundColor(Theme.text.opacity(0.7))

                if !alertStyle.isEmpty {
                    Text("当前提醒样式：\(alertStyle)")
                        .font(.system(size: 14))
                        .foregroundColor(Theme.text.opacity(0.7))
                }

                Button {
                    ReminderService.requestAuthIfNeeded()
                    refresh()
                } label: {
                    Text("请求通知权限")
                        .font(.system(size: 16))
                        .foregroundColor(Theme.text)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(RoundedRectangle(cornerRadius: 14).fill(Theme.accent))
                        .overlay(RoundedRectangle(cornerRadius: 14).stroke(Theme.accentBorder, lineWidth: 1))
                }

                Button {
                    if let url = URL(string: UIApplication.openSettingsURLString) {
                        UIApplication.shared.open(url)
                    }
                } label: {
                    Text("打开系统设置")
                        .font(.system(size: 16))
                        .foregroundColor(Theme.text)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(RoundedRectangle(cornerRadius: 14).fill(Theme.card))
                        .overlay(RoundedRectangle(cornerRadius: 14).stroke(Theme.border, lineWidth: 1))
                }

                Button {
                    dismiss()
                } label: {
                    Text("完成")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundColor(Theme.text)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(RoundedRectangle(cornerRadius: 14).fill(Theme.card))
                        .overlay(RoundedRectangle(cornerRadius: 14).stroke(Theme.border, lineWidth: 1))
                }

                Spacer(minLength: 0)
            }
            .padding(.horizontal, 20)
            .padding(.top, 18)
            .background(Theme.bg.ignoresSafeArea())
            .onAppear { refresh() }
        }
        .preferredColorScheme(.light)
    }

    private func refresh() {
        UNUserNotificationCenter.current().getNotificationSettings { settings in
            let text: String
            switch settings.authorizationStatus {
            case .authorized, .provisional, .ephemeral: text = "已允许"
            case .denied: text = "已拒绝（需去系统设置手动打开）"
            default: text = "未设置"
            }
            DispatchQueue.main.async {
                status = text
                alertStyle = settings.alertStyle == .banner ? "横幅" : (settings.alertStyle == .alert ? "提醒" : "无")
            }
        }
    }
}
