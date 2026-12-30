import SwiftUI
import WidgetKit

@main
struct TodoApp: App {
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            MainView()
                .preferredColorScheme(.light)
        }
        .onChange(of: scenePhase) { phase in
            if phase == .active {
                // 回到前台：跨天重置 + 重排提醒 + 刷新小组件
                TodoStore.resetDoneIfNewDay()
                ReminderService.sync()
                WidgetCenter.shared.reloadAllTimelines()
            }
        }
    }
}
