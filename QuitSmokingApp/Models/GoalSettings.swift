import Foundation

/// 用户的戒烟目标与提醒设置，全部保存在本机。
struct GoalSettings: Codable, Equatable {
    /// 戒烟开始日期。
    var startDate: Date
    /// 戒烟目标日期（倒计时的终点）。
    var quitDate: Date
    /// 每日支数目标。
    var dailyLimit: Int
    /// 每包烟的价格（元）。
    var pricePerPack: Double
    /// 每包烟的支数。
    var cigarettesPerPack: Int
    /// 是否开启每日固定时间提醒。
    var reminderEnabled: Bool
    /// 每日提醒的小时（0-23）。
    var reminderHour: Int
    /// 每日提醒的分钟（0-59）。
    var reminderMinute: Int

    /// 每支烟的单价（元）。
    var pricePerCigarette: Double {
        pricePerPack / Double(max(1, cigarettesPerPack))
    }

    static var `default`: GoalSettings {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        let quitDate = calendar.date(byAdding: .day, value: 30, to: today) ?? today
        return GoalSettings(
            startDate: today,
            quitDate: quitDate,
            dailyLimit: 10,
            pricePerPack: 25,
            cigarettesPerPack: 20,
            reminderEnabled: true,
            reminderHour: 21,
            reminderMinute: 0
        )
    }
}
