import SwiftUI

/// 提醒音乐：当前生效的那条前面打 ✓（iOS 只能用系统提示音 / 静音 / 工程自带音频文件）
struct SoundPickerView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var current: SoundChoice = SoundChoice.current()
    @State private var customName: String = Shared.defaults.string(forKey: Shared.soundNameKey) ?? "自带音乐"

    private let onDone: () -> Void

    init(onDone: @escaping () -> Void) {
        self.onDone = onDone
    }

    private var options: [(SoundChoice, String)] {
        [
            (.systemDefault, "系统默认提示音"),
            (.silent, "静音（只震动/横幅，不发声）"),
            (.bundled, "自带音乐文件 reminder.caf")
        ]
    }

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 0) {
                Text("提醒音乐（当前：\(current.displayName)）")
                    .font(.system(size: 18, weight: .bold))
                    .foregroundColor(Theme.text)
                    .padding(.horizontal, 20)
                    .padding(.top, 16)

                ForEach(Array(options.enumerated()), id: \.offset) { pair in
                    let opt = pair.element
                    Button {
                        pick(opt.0)
                    } label: {
                        HStack(spacing: 10) {
                            Image(systemName: current == opt.0 ? "checkmark.circle.fill" : "circle")
                                .font(.system(size: 20))
                                .foregroundColor(current == opt.0 ? Color(red: 0.11, green: 0.36, blue: 0.80) : Theme.text.opacity(0.4))
                            Text(opt.1)
                                .font(.system(size: 16))
                                .foregroundColor(Theme.text)
                                .multilineTextAlignment(.leading)
                            Spacer(minLength: 0)
                        }
                        .padding(.horizontal, 20)
                        .padding(.vertical, 14)
                    }
                    .buttonStyle(.plain)
                }

                if current == .bundled {
                    HStack(spacing: 8) {
                        Text("显示名称")
                            .font(.system(size: 14))
                            .foregroundColor(Theme.text.opacity(0.6))
                        TextField("自带音乐", text: $customName)
                            .font(.system(size: 15))
                            .foregroundColor(Theme.text)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 9)
                            .background(RoundedRectangle(cornerRadius: 10).fill(Theme.card))
                            .overlay(RoundedRectangle(cornerRadius: 10).stroke(Theme.border, lineWidth: 1))
                            .onChange(of: customName) { value in
                                Shared.defaults.set(value, forKey: Shared.soundNameKey)
                            }
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 4)
                }

                Text("iOS 限制：本地通知只能用 App 里自带的音频文件，不能像安卓那样直接挑手机里的任意歌曲。把一段 ≤30 秒的音频命名成 reminder.caf 加进 App target，就会用上它。")
                    .font(.system(size: 13))
                    .foregroundColor(Theme.text.opacity(0.6))
                    .padding(.horizontal, 20)
                    .padding(.top, 12)

                Spacer(minLength: 0)

                Button {
                    ReminderService.scheduleTest()
                } label: {
                    Text("响一次试试（10 秒后）")
                        .font(.system(size: 16))
                        .foregroundColor(Theme.text)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(RoundedRectangle(cornerRadius: 14).fill(Theme.accent))
                        .overlay(RoundedRectangle(cornerRadius: 14).stroke(Theme.accentBorder, lineWidth: 1))
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 10)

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
                .padding(.horizontal, 20)
                .padding(.bottom, 16)
            }
            .background(Theme.bg.ignoresSafeArea())
        }
        .preferredColorScheme(.light)
    }

    private func pick(_ choice: SoundChoice) {
        current = choice
        SoundChoice.set(choice)
        onDone()
    }
}
