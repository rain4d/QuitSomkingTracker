import SwiftUI
import Charts

struct StatsView: View {
    @EnvironmentObject private var store: AppStore

    private var daily: [DailyPoint] {
        SmokingStatistics.dailySeries(days: 7, records: store.records)
    }

    private var weekly: [WeeklyPoint] {
        SmokingStatistics.weeklySeries(weeks: 8, records: store.records)
    }

    private var streak: Int {
        SmokingStatistics.streak(records: store.records, dailyLimit: store.settings.dailyLimit)
    }

    private var recentAverage: Double {
        SmokingStatistics.averagePerDay(days: 7, records: store.records)
    }

    private var previousAverage: Double {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        let previousEnd = calendar.date(byAdding: .day, value: -7, to: today) ?? today
        return SmokingStatistics.averagePerDay(days: 7, endingAt: previousEnd, records: store.records)
    }

    private var trendDiff: Double { recentAverage - previousAverage }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    streakCard
                    trendCard
                    dailyChartCard
                    weeklyChartCard
                }
                .padding()
            }
            .navigationTitle("统计")
        }
    }

    // MARK: - 连续达标

    private var streakCard: some View {
        SummaryCard(title: "连续达标") {
            HStack(spacing: 14) {
                Image(systemName: "flame.fill")
                    .font(.system(size: 32))
                    .foregroundStyle(.orange)
                VStack(alignment: .leading, spacing: 2) {
                    Text("\(streak) 天")
                        .font(.system(size: 32, weight: .bold, design: .rounded))
                    Text("每天不超过 \(store.settings.dailyLimit) 支")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Spacer()
            }
        }
    }

    // MARK: - 趋势

    private var trendCard: some View {
        SummaryCard(title: "趋势") {
            HStack(spacing: 8) {
                Image(systemName: trendDiff <= 0 ? "arrow.down.right" : "arrow.up.right")
                    .foregroundStyle(trendDiff <= 0 ? .green : .orange)
                Text(trendText)
                    .font(.subheadline)
                Spacer()
            }
        }
    }

    private var trendText: String {
        let recent = String(format: "%.1f", recentAverage)
        let delta = abs(trendDiff)
        if delta < 0.05 {
            return "近 7 天日均 \(recent) 支，与前 7 天基本持平"
        }
        if trendDiff < 0 {
            return "近 7 天日均 \(recent) 支，比前 7 天少 \(String(format: "%.1f", delta)) 支"
        }
        return "近 7 天日均 \(recent) 支，比前 7 天多 \(String(format: "%.1f", delta)) 支"
    }

    // MARK: - 每日图表

    private var dailyChartCard: some View {
        SummaryCard(title: "每日支数（近 7 天）") {
            Chart(daily) { point in
                BarMark(
                    x: .value("日期", point.day, unit: .day),
                    y: .value("支数", point.count)
                )
                .foregroundStyle(.orange.gradient)
                .cornerRadius(4)
                RuleMark(y: .value("目标", store.settings.dailyLimit))
                    .foregroundStyle(.secondary)
                    .lineStyle(StrokeStyle(lineWidth: 1, dash: [4, 4]))
            }
            .chartXAxis {
                AxisMarks(values: .stride(by: .day)) { _ in
                    AxisGridLine()
                    AxisValueLabel(format: .dateTime.weekday(.abbreviated))
                }
            }
            .frame(height: 180)
        }
    }

    // MARK: - 每周图表

    private var weeklyChartCard: some View {
        SummaryCard(title: "每周支数（近 8 周）") {
            Chart(weekly) { point in
                BarMark(
                    x: .value("周", point.weekStart, unit: .weekOfYear),
                    y: .value("支数", point.count)
                )
                .foregroundStyle(.orange.gradient)
                .cornerRadius(4)
                RuleMark(y: .value("周目标", store.settings.dailyLimit * 7))
                    .foregroundStyle(.secondary)
                    .lineStyle(StrokeStyle(lineWidth: 1, dash: [4, 4]))
            }
            .chartXAxis {
                AxisMarks(values: .stride(by: .weekOfYear, count: 2)) { _ in
                    AxisGridLine()
                    AxisValueLabel(format: .dateTime.month(.defaultDigits).day())
                }
            }
            .frame(height: 180)
        }
    }
}
