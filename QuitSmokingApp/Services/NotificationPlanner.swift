import Foundation

/// 一次待调度的本地通知（纯数据，可测试）。
struct ScheduledNotification: Equatable {
    let identifier: String
    let title: String
    let body: String
}

/// 通知调度的“决策”层：只根据输入算出要不要发、发什么、用什么 ID，
/// 不接触任何系统 API，因此可以在没有 iOS 环境的机器上测试。
enum NotificationPlanner {

    /// 接近/超过当天目标时的一次性温和提醒；返回 nil 表示今天暂时不需要提醒。
    /// 同一天内每种提醒使用固定的 ID（以日期为后缀），天然去重。
    static func goalStatusReminder(count: Int, limit: Int, dayKey: String) -> ScheduledNotification? {
        guard limit > 0, count > 0 else { return nil }
        if count >= limit {
            return ScheduledNotification(
                identifier: "goal-reach-\(dayKey)",
                title: "已达今天的目标",
                body: "今天已抽 \(count) 支，达到目标 \(limit) 支。剩下的时间，让身体休息一下吧。"
            )
        }
        if count >= max(1, limit - 2) {
            return ScheduledNotification(
                identifier: "goal-near-\(dayKey)",
                title: "接近今天的目标",
                body: "今天已抽 \(count) 支，离目标 \(limit) 支不远了，可以停一停。"
            )
        }
        return nil
    }

    /// 每日固定提醒的触发时间；返回 nil 表示提醒已关闭。
    static func dailyReminderTime(hour: Int, minute: Int, enabled: Bool) -> DateComponents? {
        guard enabled else { return nil }
        var components = DateComponents()
        components.hour = hour
        components.minute = minute
        return components
    }
}
