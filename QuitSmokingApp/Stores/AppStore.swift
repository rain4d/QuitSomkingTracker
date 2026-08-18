import Foundation
import Combine

/// 应用唯一数据入口：持有全部记录与设置，任何修改立即原子落盘到本机 JSON 文件。
@MainActor
final class AppStore: ObservableObject {

    /// 按日聚合的抽烟记录，按日期升序。
    @Published private(set) var records: [DailyCount]

    /// 目标与提醒设置；改动会触发持久化与通知同步。
    @Published var settings: GoalSettings {
        didSet {
            guard settings != oldValue else { return }
            save()
            notifications.syncDailyReminder(with: settings)
            notifications.handleTodayProgress(count: todayCount, limit: settings.dailyLimit)
        }
    }

    let notifications: NotificationManager

    private let fileURL: URL

    init(notificationManager: NotificationManager, fileURL: URL? = nil) {
        self.notifications = notificationManager
        let url = fileURL ?? Self.defaultStoreURL()
        self.fileURL = url
        let loaded = Self.load(from: url)
        self.records = loaded.records
        self.settings = loaded.settings
    }

    // MARK: - 今日

    var today: Date { Calendar.current.startOfDay(for: Date()) }

    var todayCount: Int {
        records.first { $0.day == today }?.count ?? 0
    }

    // MARK: - 记录修改

    /// +1 支。
    func addOne() {
        setCount(on: today, to: todayCount + 1)
    }

    /// 撤销今天的最后一支（下限 0）。
    func undoLast() {
        setCount(on: today, to: todayCount - 1)
    }

    /// 手动修改某一天的支数（0 会删除该天记录）。
    func setCount(on day: Date, to newCount: Int) {
        let start = Calendar.current.startOfDay(for: day)
        let count = max(0, newCount)
        if let index = records.firstIndex(where: { $0.day == start }) {
            if count == 0 {
                records.remove(at: index)
            } else {
                records[index].count = count
            }
        } else if count > 0 {
            records.append(DailyCount(day: start, count: count))
            records.sort { $0.day < $1.day }
        }
        save()
        notifications.handleTodayProgress(count: todayCount, limit: settings.dailyLimit)
    }

    /// 清空全部记录（设置保留）。
    func resetAllData() {
        records = []
        save()
    }

    // MARK: - 持久化

    private static func defaultStoreURL() -> URL {
        let directory = FileManager.default
            .urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("QuitSmokingTracker", isDirectory: true)
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        return directory.appendingPathComponent("store.json")
    }

    private static func load(from url: URL) -> (records: [DailyCount], settings: GoalSettings) {
        guard let data = try? Data(contentsOf: url),
              let envelope = try? JSONDecoder().decode(StoreEnvelope.self, from: data) else {
            return ([], .default)
        }
        return (envelope.records, envelope.settings)
    }

    private func save() {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        guard let data = try? encoder.encode(StoreEnvelope(records: records, settings: settings)) else { return }
        try? data.write(to: fileURL, options: .atomic)
    }
}

/// 落盘文件的整体结构：记录 + 设置存于同一个 JSON。
private struct StoreEnvelope: Codable {
    var records: [DailyCount]
    var settings: GoalSettings
}
