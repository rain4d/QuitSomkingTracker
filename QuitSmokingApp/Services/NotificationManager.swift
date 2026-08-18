import Foundation
import UserNotifications

/// 本地通知：每日固定提醒 + 接近/超过当天目标时的温和提醒。
/// 全部由系统在本机调度，不涉及任何网络。
final class NotificationManager: NSObject, UNUserNotificationCenterDelegate {

    static let dailyReminderID = "daily-reminder"

    private let center = UNUserNotificationCenter.current()

    override init() {
        super.init()
        center.delegate = self
    }

    // MARK: - 权限

    func authorizationStatus() async -> UNAuthorizationStatus {
        let settings = await center.notificationSettings()
        return settings.authorizationStatus
    }

    /// 仅在从未询问过时请求授权，避免反复打扰。
    func requestAuthorizationIfNeeded() async {
        let settings = await center.notificationSettings()
        guard settings.authorizationStatus == .notDetermined else { return }
        _ = try? await center.requestAuthorization(options: [.alert, .sound, .badge])
    }

    // MARK: - 每日固定提醒

    func syncDailyReminder(with settings: GoalSettings) {
        center.removePendingNotificationRequests(withIdentifiers: [Self.dailyReminderID])
        guard let components = NotificationPlanner.dailyReminderTime(
            hour: settings.reminderHour,
            minute: settings.reminderMinute,
            enabled: settings.reminderEnabled
        ) else { return }

        let content = UNMutableNotificationContent()
        content.title = "戒烟记录"
        content.body = "今天抽了几支？花 10 秒记录一下吧。"
        content.sound = .default

        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: true)
        let request = UNNotificationRequest(
            identifier: Self.dailyReminderID,
            content: content,
            trigger: trigger
        )
        center.add(request)
    }

    // MARK: - 接近 / 超过目标

    /// 根据今天已抽支数与目标安排一次性的温和提醒；同一天每种提醒至多一次。
    func handleTodayProgress(count: Int, limit: Int) {
        guard let reminder = NotificationPlanner.goalStatusReminder(
            count: count,
            limit: limit,
            dayKey: Self.currentDayKey()
        ) else { return }
        scheduleOnce(id: reminder.identifier, title: reminder.title, body: reminder.body)
    }

    /// 发送一条测试通知，方便在设置页验证权限与提醒效果。
    func sendTestNotification() {
        let content = UNMutableNotificationContent()
        content.title = "测试提醒"
        content.body = "通知功能正常。之后每天会在固定时间提醒你记录。"
        content.sound = .default
        let request = UNNotificationRequest(
            identifier: "test-notification",
            content: content,
            trigger: UNTimeIntervalNotificationTrigger(timeInterval: 2, repeats: false)
        )
        center.add(request)
    }

    // MARK: - 私有

    private func scheduleOnce(id: String, title: String, body: String) {
        center.removePendingNotificationRequests(withIdentifiers: [id])
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default
        let request = UNNotificationRequest(
            identifier: id,
            content: content,
            trigger: UNTimeIntervalNotificationTrigger(timeInterval: 5, repeats: false)
        )
        center.add(request)
    }

    private static func currentDayKey() -> String {
        let formatter = DateFormatter()
        formatter.calendar = Calendar.current
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.string(from: Date())
    }

    // MARK: - 前台展示

    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        completionHandler([.banner, .sound, .badge])
    }
}
