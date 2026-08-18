import Foundation

/// 一天的抽烟记录，按自然日聚合（key 为本地日历的当天 0 点）。
struct DailyCount: Codable, Identifiable, Equatable {
    /// 当天 0 点（本地日历），作为唯一键。
    let day: Date
    /// 当天抽烟支数，恒为非负数。
    var count: Int

    var id: Date { day }

    init(day: Date, count: Int = 0) {
        self.day = Calendar.current.startOfDay(for: day)
        self.count = max(0, count)
    }
}
