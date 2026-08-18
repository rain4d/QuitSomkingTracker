import Foundation

/// 日期与格式化辅助。
enum DateHelpers {

    /// 从今天到目标日的天数差；负数表示目标日已过。
    static func days(until date: Date) -> Int {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        let target = calendar.startOfDay(for: date)
        return calendar.dateComponents([.day], from: today, to: target).day ?? 0
    }

    static func mediumDate(_ date: Date) -> String {
        date.formatted(.dateTime.year().month().day())
    }

    /// 金额显示：整数不带小数，否则保留一位。
    static func yuan(_ value: Double) -> String {
        if value == value.rounded() {
            return String(format: "¥%.0f", value)
        }
        return String(format: "¥%.1f", value)
    }
}
