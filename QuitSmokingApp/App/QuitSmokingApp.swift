import SwiftUI

@main
struct QuitSmokingApp: App {
    @StateObject private var store: AppStore

    init() {
        let notifications = NotificationManager()
        let store = AppStore(notificationManager: notifications)
        _store = StateObject(wrappedValue: store)

        #if DEBUG
        // 以下启动参数仅供 CI 截图/演示验证（Release 构建完全忽略）：
        // -skipPermissionPrompt  跳过通知权限弹窗，避免遮挡截图
        // -seedDemoData          在首次启动写入 6 天示例数据，让图表可见
        if ProcessInfo.processInfo.arguments.contains("-seedDemoData"), store.records.isEmpty {
            seedDemoData(into: store)
        }
        let skipPermissionPrompt = ProcessInfo.processInfo.arguments.contains("-skipPermissionPrompt")
        #else
        let skipPermissionPrompt = false
        #endif

        let initialSettings = store.settings
        // 首次启动请求通知权限；随后校正每日提醒的调度。
        Task {
            if !skipPermissionPrompt {
                await notifications.requestAuthorizationIfNeeded()
            }
            notifications.syncDailyReminder(with: initialSettings)
        }
    }

    var body: some Scene {
        WindowGroup {
            RootTabView()
                .environmentObject(store)
        }
    }
}

#if DEBUG
/// 写入最近 6 天的示例记录（仅当还没有任何记录时）。
/// 需要 @MainActor：内部调用 AppStore（主 actor 隔离）的同步方法。
@MainActor
private func seedDemoData(into store: AppStore) {
    let calendar = Calendar.current
    let today = calendar.startOfDay(for: Date())
    let counts = [6, 8, 11, 5, 9, 4]
    for (offset, count) in counts.enumerated() {
        guard let day = calendar.date(byAdding: .day, value: -offset, to: today) else { continue }
        store.setCount(on: day, to: count)
    }
}
#endif
