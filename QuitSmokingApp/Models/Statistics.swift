import Foundation

/// 图表用的一日数据点。
struct DailyPoint: Identifiable {
    let day: Date
    let count: Int
    var id: Date { day }
}

/// 图表用的一周数据点（按周起始日聚合）。
struct WeeklyPoint: Identifiable {
    let weekStart: Date
    let count: Int
    var id: Date { weekStart }
}

/// 纯函数统计：只依赖传入的 records，便于复用与测试。
enum SmokingStatistics {

    /// 某一天的支数。
    static func count(on day: Date, records: [DailyCount]) -> Int {
        let start = Calendar.current.startOfDay(for: day)
        return records.first { $0.day == start }?.count ?? 0
    }

    /// 全部支数合计。
    static func total(_ records: [DailyCount]) -> Int {
        records.reduce(0) { $0 + $1.count }
    }

    /// 最近 `days` 天（含结束日）的逐日数据，按时间升序。
    static func dailySeries(days: Int, endingAt end: Date = Date(), records: [DailyCount]) -> [DailyPoint] {
        let calendar = Calendar.current
        let endDay = calendar.startOfDay(for: end)
        return (0..<days).reversed().compactMap { offset in
            guard let day = calendar.date(byAdding: .day, value: -offset, to: endDay) else { return nil }
            return DailyPoint(day: day, count: count(on: day, records: records))
        }
    }

    /// 最近 `weeks` 周（含结束日所在周）的按周数据，按时间升序。
    static func weeklySeries(weeks: Int, endingAt end: Date = Date(), records: [DailyCount]) -> [WeeklyPoint] {
        let calendar = Calendar.current
        let endWeek = calendar.dateInterval(of: .weekOfYear, for: end)?.start ?? calendar.startOfDay(for: end)
        return (0..<weeks).reversed().compactMap { offset in
            guard let start = calendar.date(byAdding: .weekOfYear, value: -offset, to: endWeek),
                  let interval = calendar.dateInterval(of: .weekOfYear, for: start) else { return nil }
            let weekCount = records
                .filter { $0.day >= interval.start && $0.day < interval.end }
                .reduce(0) { $0 + $1.count }
            return WeeklyPoint(weekStart: interval.start, count: weekCount)
        }
    }

    /// 连续达标天数：只统计有记录且未超过目标的天数。
    /// 今天已超标则从昨天开始数；今天尚未记录也从昨天开始数（新的一天不立即清零）。
    static func streak(records: [DailyCount], dailyLimit: Int, endingAt end: Date = Date()) -> Int {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: end)
        var cursor = today
        if count(on: today, records: records) > dailyLimit,
           let yesterday = calendar.date(byAdding: .day, value: -1, to: today) {
            cursor = yesterday
        } else if count(on: today, records: records) == 0,
                  let yesterday = calendar.date(byAdding: .day, value: -1, to: today) {
            cursor = yesterday
        }
        var days = 0
        while days < 10_000 {
            guard let record = records.first(where: { $0.day == cursor }),
                  record.count <= dailyLimit else { break }
            days += 1
            guard let previous = calendar.date(byAdding: .day, value: -1, to: cursor) else { break }
            cursor = previous
        }
        return days
    }

    /// 从开始日（含）到今天（含）按每日目标折算的“应抽支数”与实际支数之差，下限为 0。
    static func avoidedCigarettes(records: [DailyCount], dailyLimit: Int, startDate: Date, endingAt end: Date = Date()) -> Int {
        let calendar = Calendar.current
        let start = calendar.startOfDay(for: startDate)
        let endDay = calendar.startOfDay(for: end)
        guard endDay >= start,
              let days = calendar.dateComponents([.day], from: start, to: endDay).day else { return 0 }
        let expected = dailyLimit * (days + 1)
        let actual = records
            .filter { $0.day >= start && $0.day <= endDay }
            .reduce(0) { $0 + $1.count }
        return max(0, expected - actual)
    }

    /// 最近 `days` 天的日均支数。
    static func averagePerDay(days: Int, endingAt end: Date = Date(), records: [DailyCount]) -> Double {
        let series = dailySeries(days: days, endingAt: end, records: records)
        guard !series.isEmpty else { return 0 }
        return Double(series.reduce(0) { $0 + $1.count }) / Double(series.count)
    }
}
