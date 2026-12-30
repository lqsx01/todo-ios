import SwiftUI

/// 提醒设置：滚轮选时间 + 三种重复方式 + 提醒音乐入口
struct ReminderPickerView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var time: Date
    @State private var mode: RepeatMode
    @State private var showSoundSheet = false
    @State private var soundName: String = SoundChoice.current().displayName

    private let onDone: () -> Void

    init(onDone: @escaping () -> Void) {
        self.onDone = onDone
        var comps = DateComponents()
        comps.hour = TodoStore.pickHour
        comps.minute = TodoStore.pickMinute
        let date = Calendar.current.date(from: comps) ?? Date()
        _time = State(initialValue: date)
        _mode = State(initialValue: TodoStore.pickMode)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    Text("提醒设置")
                        .font(.system(size: 21, weight: .bold))
                        .foregroundColor(Theme.text)

                    Text("选时间 + 重复方式，不用选日期")
                        .font(.system(size: 14))
                        .foregroundColor(Theme.text)
                        .padding(.top, 4)

                    DatePicker("", selection: $time, displayedComponents: .hourAndMinute)
                        .datePickerStyle(.wheel)
                        .labelsHidden()
                        .frame(maxWidth: .infinity)
                        .padding(.top, 6)

                    ForEach(RepeatMode.allCases) { m in
                        Button {
                            mode = m
                        } label: {
                            HStack(spacing: 10) {
                                Image(systemName: mode == m ? "largecircle.fill.circle" : "circle")
                                    .font(.system(size: 20))
                                    .foregroundColor(mode == m ? Color(red: 0.11, green: 0.36, blue: 0.80) : Theme.text.opacity(0.45))
                                Text(m.full)
                                    .font(.system(size: 18))
                                    .foregroundColor(Theme.text)
                                    .multilineTextAlignment(.leading)
                                Spacer(minLength: 0)
                            }
                            .padding(.vertical, 8)
                        }
                        .buttonStyle(.plain)
                    }

                    Button {
                        showSoundSheet = true
                    } label: {
                        Text("提醒音乐：" + soundName)
                            .font(.system(size: 16))
                            .foregroundColor(Theme.text)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 12)
                            .background(RoundedRectangle(cornerRadius: 14).fill(Theme.card))
                            .overlay(RoundedRectangle(cornerRadius: 14).stroke(Theme.border, lineWidth: 1))
                    }
                    .padding(.top, 12)

                    Text("节假日按国务院 2026、2027 年放假安排判断")
                        .font(.system(size: 14))
                        .foregroundColor(Theme.text.opacity(0.6))
                        .padding(.top, 10)

                    HStack(spacing: 10) {
                        Spacer()
                        Button {
                            dismiss()
                        } label: {
                            Text("取消")
                                .font(.system(size: 17))
                                .foregroundColor(Theme.text)
                                .padding(.horizontal, 24)
                                .padding(.vertical, 12)
                                .background(RoundedRectangle(cornerRadius: 12).fill(Theme.card))
                                .overlay(RoundedRectangle(cornerRadius: 12).stroke(Theme.border, lineWidth: 1))
                        }
                        Button {
                            save()
                            dismiss()
                        } label: {
                            Text("确定")
                                .font(.system(size: 17, weight: .bold))
                                .foregroundColor(Theme.text)
                                .padding(.horizontal, 28)
                                .padding(.vertical, 12)
                                .background(RoundedRectangle(cornerRadius: 12).fill(Color(red: 0.89, green: 0.92, blue: 0.99)))
                                .overlay(RoundedRectangle(cornerRadius: 12).stroke(Theme.accentBorder, lineWidth: 1))
                        }
                    }
                    .padding(.top, 16)
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 18)
            }
            .background(Theme.bg.ignoresSafeArea())
            .navigationBarTitleDisplayMode(.inline)
            .sheet(isPresented: $showSoundSheet) {
                SoundPickerView {
                    soundName = SoundChoice.current().displayName
                    onDone()
                }
            }
        }
        .preferredColorScheme(.light)
    }

    private func save() {
        let comps = Calendar.current.dateComponents([.hour, .minute], from: time)
        let hour = comps.hour ?? 23
        let minute = comps.minute ?? 0
        TodoStore.pickHour = hour
        TodoStore.pickMinute = minute
        TodoStore.pickMode = mode
        // 只作为新建待办的默认值（已有待办保留自己的设置，和安卓版一致）
        ReminderService.sync()
        onDone()
    }
}
