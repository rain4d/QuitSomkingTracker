import Foundation

/// 核心逻辑测试：不依赖 iOS SDK，可在装有 Swift 工具链的 macOS 上运行。
/// 通过 scripts/verify_core.sh 编译并执行（需要包成 .app bundle 以兼容 UserNotifications）。
@main
@MainActor
struct CoreLogicTests {

    static func main() {
        let tests: [(String, () throws -> Void)] = [
            ("每日/每周序列", testSeries),
            ("连续达标天数", testStreak),
            ("少抽与省钱折算", testAvoided),
            ("日均与趋势", testAverage),
            ("金额格式化", testYuan),
            ("鼓励语分级", testEncouragement),
            ("默认设置", testDefaults),
            ("通知决策：接近/超过目标", testNotificationPlanner),
            ("持久化往返与落盘 JSON", testPersistence),
        ]

        var failed = 0
        for (name, test) in tests {
            do {
                try test()
                print("✅ \(name)")
            } catch {
                failed += 1
                print("❌ \(name): \(error)")
            }
        }

        if failed > 0 {
            print("\(failed) 个测试失败")
            exit(1)
        }
        print("全部核心逻辑测试通过 ✅")
    }

    // MARK: - 统计

    private static func testSeries() throws {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        func day(_ offset: Int) -> Date { calendar.date(byAdding: .day, value: offset, to: today)! }
        let records = [
            DailyCount(day: day(0), count: 5),
            DailyCount(day: day(-1), count: 8),
            DailyCount(day: day(-2), count: 12),
            DailyCount(day: day(-3), count: 3),
        ]

        try check(SmokingStatistics.count(on: day(0), records: records) == 5, "当日支数")
        try check(SmokingStatistics.total(records) == 28, "合计")

        let series = SmokingStatistics.dailySeries(days: 3, records: records)
        try check(series.count == 3, "每日序列长度")
        try check(series[0].day == day(-2) && series[0].count == 12, "每日序列按时间升序")
        try check(series[2].day == day(0) && series[2].count == 5, "每日序列包含今天")

        let weekly = SmokingStatistics.weeklySeries(weeks: 2, records: records)
        try check(weekly.count == 2, "每周序列长度")
        try check(weekly.reduce(0) { $0 + $1.count } == 28, "每周序列合计等于总量")
    }

    private static func testStreak() throws {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        func day(_ offset: Int) -> Date { calendar.date(byAdding: .day, value: offset, to: today)! }
        let records = [
            DailyCount(day: day(0), count: 5),
            DailyCount(day: day(-1), count: 8),
            DailyCount(day: day(-2), count: 12),
            DailyCount(day: day(-3), count: 3),
        ]

        // 达标线 10：今天 5 ✅、昨天 8 ✅、前天 12 ❌ → 连续 2 天
        try check(SmokingStatistics.streak(records: records, dailyLimit: 10) == 2, "达标线 10 → 2 天")
        // 达标线 20：4 天都有记录且达标，第 5 天无记录停止 → 4 天
        try check(SmokingStatistics.streak(records: records, dailyLimit: 20) == 4, "达标线 20 → 4 天")
        // 今天超标 → 从昨天数：昨天 8 ✅、前天 12 ❌ → 1 天
        var over = records
        over[0] = DailyCount(day: day(0), count: 20)
        try check(SmokingStatistics.streak(records: over, dailyLimit: 10) == 1, "今天超标从昨天数")
        // 今天未记录 → 从昨天数
        let noToday = records.filter { $0.day != day(0) }
        try check(SmokingStatistics.streak(records: noToday, dailyLimit: 10) == 1, "今天未记录 → 1 天")
        try check(SmokingStatistics.streak(records: noToday, dailyLimit: 20) == 3, "今天未记录全达标 → 3 天")
        // 全新用户无记录 → 0
        try check(SmokingStatistics.streak(records: [], dailyLimit: 10) == 0, "全新用户 → 0 天")
    }

    private static func testAvoided() throws {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        func day(_ offset: Int) -> Date { calendar.date(byAdding: .day, value: offset, to: today)! }
        let records = [
            DailyCount(day: day(0), count: 5),
            DailyCount(day: day(-1), count: 8),
            DailyCount(day: day(-2), count: 12),
            DailyCount(day: day(-3), count: 3),
        ]

        // 从 -3 天开始：4 天 × 10 = 40 应抽，实际 28 → 少抽 12
        let avoided = SmokingStatistics.avoidedCigarettes(records: records, dailyLimit: 10, startDate: day(-3))
        try check(avoided == 12, "少抽 12 支")
        // 实际超过应抽 → 下限 0
        let smokedMore = [DailyCount(day: day(0), count: 50)]
        try check(SmokingStatistics.avoidedCigarettes(records: smokedMore, dailyLimit: 10, startDate: day(0)) == 0, "少抽下限 0")
        // 开始日期在未来 → 0
        try check(SmokingStatistics.avoidedCigarettes(records: records, dailyLimit: 10, startDate: day(2)) == 0, "未来开始 → 0")
    }

    private static func testAverage() throws {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        func day(_ offset: Int) -> Date { calendar.date(byAdding: .day, value: offset, to: today)! }
        let records = [
            DailyCount(day: day(0), count: 5),
            DailyCount(day: day(-1), count: 8),
            DailyCount(day: day(-2), count: 12),
        ]
        let avg = SmokingStatistics.averagePerDay(days: 3, endingAt: day(0), records: records)
        try check(abs(avg - 25.0 / 3.0) < 0.0001, "日均 = (5+8+12)/3")
        try check(SmokingStatistics.averagePerDay(days: 3, records: []) == 0, "空记录日均 0")
    }

    // MARK: - 格式化与鼓励语

    private static func testYuan() throws {
        try check(DateHelpers.yuan(15) == "¥15", "整数金额不带小数")
        try check(DateHelpers.yuan(15.5) == "¥15.5", "一位小数")
        try check(DateHelpers.yuan(0) == "¥0", "零金额")
    }

    private static func testEncouragement() throws {
        try check(Encouragement.message(avoided: 0, savedYuan: 0, streak: 0).contains("加油"), "新手鼓励语")
        try check(Encouragement.message(avoided: 0, savedYuan: 0, streak: 8).contains("连续达标 8"), "长连击鼓励语")
        try check(Encouragement.message(avoided: 120, savedYuan: 5, streak: 0).contains("少抽 120"), "支数里程碑")
        try check(Encouragement.message(avoided: 0, savedYuan: 200, streak: 0).contains("200"), "省钱里程碑")
    }

    private static func testDefaults() throws {
        let settings = GoalSettings.default
        try check(settings.dailyLimit == 10, "默认每日目标 10 支")
        try check(abs(settings.pricePerCigarette - 25.0 / 20.0) < 0.0001, "默认每支 1.25 元")
        let gap = Calendar.current.dateComponents([.day], from: settings.startDate, to: settings.quitDate).day ?? 0
        try check(gap == 30, "默认 30 天后为目标日")
        try check(settings.reminderEnabled, "默认开启每日提醒")
        try check(settings.reminderHour == 21 && settings.reminderMinute == 0, "默认 21:00 提醒")
    }

    // MARK: - 通知决策（纯逻辑）

    private static func testNotificationPlanner() throws {
        // 接近目标：count >= limit-2 且 < limit
        let near = NotificationPlanner.goalStatusReminder(count: 9, limit: 10, dayKey: "2026-01-15")
        try check(near?.identifier == "goal-near-2026-01-15", "接近提醒 ID 带日期去重")
        try check(near?.title == "接近今天的目标", "接近提醒标题")
        // 超过目标
        let reach = NotificationPlanner.goalStatusReminder(count: 12, limit: 10, dayKey: "2026-01-15")
        try check(reach?.identifier == "goal-reach-2026-01-15", "超过提醒 ID 带日期去重")
        // 未接近 / 零支 / 无效目标 → 不提醒
        try check(NotificationPlanner.goalStatusReminder(count: 7, limit: 10, dayKey: "x") == nil, "未接近不提醒")
        try check(NotificationPlanner.goalStatusReminder(count: 0, limit: 10, dayKey: "x") == nil, "零支不提醒")
        try check(NotificationPlanner.goalStatusReminder(count: 5, limit: 0, dayKey: "x") == nil, "目标为 0 不提醒")
        // 极小目标：limit=1 时抽 1 支即“已达目标”
        let one = NotificationPlanner.goalStatusReminder(count: 1, limit: 1, dayKey: "x")
        try check(one?.identifier == "goal-reach-x", "limit=1 抽 1 支即达标")

        // 每日提醒时间
        let time = NotificationPlanner.dailyReminderTime(hour: 21, minute: 30, enabled: true)
        try check(time?.hour == 21 && time?.minute == 30, "每日提醒时间组件")
        try check(NotificationPlanner.dailyReminderTime(hour: 21, minute: 30, enabled: false) == nil, "关闭提醒返回 nil")
    }

    // MARK: - 持久化往返

    private static func testPersistence() throws {
        let fm = FileManager.default
        let dir = URL(fileURLWithPath: "build/tmp-tests/\(UUID().uuidString)")
        try fm.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? fm.removeItem(at: dir) }
        let url = dir.appendingPathComponent("store.json")

        let first = AppStore(notificationManager: NotificationManager(), fileURL: url)
        try check(first.todayCount == 0, "初始为 0")
        first.addOne()
        first.addOne()
        first.addOne()
        try check(first.todayCount == 3, "+1 三支")
        first.undoLast()
        try check(first.todayCount == 2, "撤销一支")
        first.setCount(on: Date(), to: 7)
        try check(first.todayCount == 7, "手动修改为 7")
        let yesterday = Calendar.current.date(byAdding: .day, value: -1, to: Date())!
        first.setCount(on: yesterday, to: 3)
        first.settings.dailyLimit = 12
        try check(first.records.count == 2, "两条记录")

        // 重新加载验证持久化
        let second = AppStore(notificationManager: NotificationManager(), fileURL: url)
        try check(second.todayCount == 7, "重载后今日支数")
        try check(second.records.count == 2, "重载后记录数")
        try check(second.settings.dailyLimit == 12, "重载后设置")

        // 落盘文件是合法 JSON，且结构与模型一致
        let data = try Data(contentsOf: url)
        let envelope = try JSONDecoder().decode(PublicEnvelope.self, from: data)
        try check(envelope.records.count == 2, "文件解码记录数")
        try check(envelope.settings.dailyLimit == 12, "文件解码设置")
        print("----- store.json 样例 -----")
        print(String(data: data, encoding: .utf8) ?? "<非 UTF-8>")
        print("----------------------------")

        // 清空后重载
        second.resetAllData()
        try check(second.records.isEmpty, "清空记录")
        let third = AppStore(notificationManager: NotificationManager(), fileURL: url)
        try check(third.records.isEmpty, "清空后重载为空")
    }

    // MARK: - 工具

    private struct TestFailure: Error, CustomStringConvertible {
        let message: String
        var description: String { message }
    }

    private static func check(_ condition: Bool, _ message: String) throws {
        if !condition {
            throw TestFailure(message: message)
        }
    }
}

/// 与 AppStore 内部 StoreEnvelope 同构，仅用于测试解码落盘文件。
private struct PublicEnvelope: Codable {
    var records: [DailyCount]
    var settings: GoalSettings
}
