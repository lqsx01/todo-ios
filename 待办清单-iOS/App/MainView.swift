import SwiftUI
import WidgetKit

struct MainView: View {
    @State private var todos: [Todo] = TodoStore.load()
    @State private var input: String = ""
    @State private var showPicker = false
    @State private var showSound = false
    @State private var showPerm = false
    @State private var statusText = "通知 未设置 · 待提醒 0 条"

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("待办清单")
                .font(.system(size: 28, weight: .bold))
                .foregroundColor(Theme.text)

            Text(subtitle)
                .font(.system(size: 15))
                .foregroundColor(Theme.text)
                .padding(.top, 4)

            HStack(spacing: 10) {
                TextField("写点什么…", text: $input)
                    .font(.system(size: 17))
                    .foregroundColor(Theme.text)
                    .padding(.horizontal, 14)
                    .frame(height: 52)
                    .background(RoundedRectangle(cornerRadius: 14).fill(Color.white))
                    .overlay(RoundedRectangle(cornerRadius: 14).stroke(Theme.border, lineWidth: 1))
                    .submitLabel(.done)
                    .onSubmit { addTask() }

                Button {
                    addTask()
                } label: {
                    Text("＋")
                        .font(.system(size: 24))
                        .foregroundColor(Theme.text)
                        .frame(width: 52, height: 52)
                        .background(RoundedRectangle(cornerRadius: 14).fill(Theme.addFill))
                }
            }
            .padding(.top, 16)

            Button {
                showPicker = true
            } label: {
                Text("提醒设置 · " + Shared.patternLong(TodoStore.pickMode, TodoStore.pickHour, TodoStore.pickMinute))
                    .font(.system(size: 16))
                    .foregroundColor(Theme.text)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(RoundedRectangle(cornerRadius: 14).fill(Theme.accent))
                    .overlay(RoundedRectangle(cornerRadius: 14).stroke(Theme.accentBorder, lineWidth: 1))
            }
            .padding(.top, 12)

            list
            modules

            Text(statusText)
                .font(.system(size: 13))
                .foregroundColor(Theme.text)
                .padding(.top, 8)
        }
        .padding(.horizontal, 20)
        .padding(.top, 28)
        .padding(.bottom, 12)
        .background(Theme.bg.ignoresSafeArea())
        .sheet(isPresented: $showPicker) {
            ReminderPickerView { reload() }
        }
        .sheet(isPresented: $showSound) {
            SoundPickerView { reload() }
        }
        .sheet(isPresented: $showPerm) {
            PermissionView()
        }
        .onAppear {
            ReminderService.requestAuthIfNeeded()
            reload()
        }
    }

    // MARK: - 列表

    private var list: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 8) {
                if todos.isEmpty {
                    Text("还没有待办，上面加一件")
                        .font(.system(size: 15))
                        .foregroundColor(Theme.text.opacity(0.5))
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.top, 18)
                } else {
                    ForEach(todos) { t in
                        row(t)
                    }
                }
            }
            .padding(.top, 14)
        }
        .frame(maxHeight: .infinity)
    }

    private func row(_ t: Todo) -> some View {
        HStack(spacing: 12) {
            Button {
                TodoStore.toggle(t.id)
                reload()
            } label: {
                Image(systemName: t.done ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 24))
                    .foregroundColor(t.done ? Color(red: 0.11, green: 0.36, blue: 0.80) : Theme.text.opacity(0.45))
            }
            .buttonStyle(.plain)

            VStack(alignment: .leading, spacing: 4) {
                Text(t.text)
                    .font(.system(size: 17))
                    .foregroundColor(t.done ? Theme.text.opacity(0.45) : Theme.text)
                    .strikethrough(t.done, color: Theme.text.opacity(0.35))
                HStack(spacing: 8) {
                    Text(t.done ? "已完成" : t.mode.short)
                        .font(.system(size: 13))
                        .foregroundColor(Theme.text.opacity(0.55))
                    if !t.done {
                        Text(Shared.timeText(t.hour, t.minute))
                            .font(.system(size: 13, weight: .bold))
                            .foregroundColor(Theme.text)
                    }
                }
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .background(RoundedRectangle(cornerRadius: 16).fill(t.done ? Color(red: 0.945, green: 0.953, blue: 0.972) : Color.white))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(Theme.border, lineWidth: 1))
    }

    // MARK: - 模块按钮（两列两行）

    private var modules: some View {
        VStack(spacing: 10) {
            HStack(spacing: 10) {
                moduleButton("提醒音乐") { showSound = true }
                moduleButton("权限设置") { showPerm = true }
            }
            HStack(spacing: 10) {
                moduleButton("测试提醒") {
                    ReminderService.requestAuthIfNeeded()
                    ReminderService.scheduleTest()
                }
                moduleButton("清除已完成") {
                    TodoStore.clearDone()
                    reload()
                }
            }
        }
        .padding(.top, 10)
    }

    private func moduleButton(_ title: String, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 16))
                .foregroundColor(Theme.text)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(RoundedRectangle(cornerRadius: 14).fill(Theme.card))
                .overlay(RoundedRectangle(cornerRadius: 14).stroke(Theme.border, lineWidth: 1))
        }
    }

    // MARK: - 动作

    private var subtitle: String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "zh_CN")
        f.dateFormat = "M月d日"
        let names = ["周日", "周一", "周二", "周三", "周四", "周五", "周六"]
        let idx = max(0, min(6, Calendar.current.component(.weekday, from: Date()) - 1))
        let pending = todos.filter { !$0.done }.count
        return "\(f.string(from: Date())) · \(names[idx]) · 需要处理 \(pending) 件"
    }

    private func addTask() {
        let text = input.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }
        let todo = Todo(text: text,
                        hour: TodoStore.pickHour,
                        minute: TodoStore.pickMinute,
                        mode: TodoStore.pickMode)
        TodoStore.add(todo)
        input = ""
        reload()
    }

    private func reload() {
        TodoStore.resetDoneIfNewDay()
        todos = TodoStore.load()
        ReminderService.sync()
        WidgetCenter.shared.reloadAllTimelines()
        ReminderService.authStatusText { auth in
            statusText = "通知 \(auth) · 待提醒 \(TodoStore.pendingCount()) 条"
        }
    }
}
