import SwiftUI

struct HomeView: View {
    @EnvironmentObject private var store: AppStore
    @State private var showEditSheet = false

    private var limit: Int { store.settings.dailyLimit }

    private var avoided: Int {
        SmokingStatistics.avoidedCigarettes(
            records: store.records,
            dailyLimit: limit,
            startDate: store.settings.startDate
        )
    }

    private var moneySaved: Double {
        Double(avoided) * store.settings.pricePerCigarette
    }

    private var streak: Int {
        SmokingStatistics.streak(records: store.records, dailyLimit: limit)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    hero
                    actionButtons
                    todayProgress
                    countdown
                    progressSummary
                }
                .padding()
            }
            .navigationTitle("戒烟记录")
            .sheet(isPresented: $showEditSheet) {
                EditTodayCountView()
            }
        }
    }

    // MARK: - 今日支数

    private var hero: some View {
        VStack(spacing: 6) {
            Text("今天已抽")
                .font(.subheadline)
                .foregroundStyle(.secondary)
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text("\(store.todayCount)")
                    .font(.system(size: 64, weight: .bold, design: .rounded))
                Text("支")
                    .font(.title2)
                    .foregroundStyle(.secondary)
            }
            .animation(.default, value: store.todayCount)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
    }

    // MARK: - 操作

    private var actionButtons: some View {
        VStack(spacing: 10) {
            Button {
                store.addOne()
            } label: {
                Label("+1 支", systemImage: "plus.circle.fill")
                    .font(.title3.weight(.semibold))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
            }
            .buttonStyle(.borderedProminent)
            .tint(.orange)

            HStack(spacing: 10) {
                Button {
                    store.undoLast()
                } label: {
                    Label("撤销", systemImage: "arrow.uturn.backward")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                .disabled(store.todayCount == 0)

                Button {
                    showEditSheet = true
                } label: {
                    Label("修改", systemImage: "slider.horizontal.3")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
            }
        }
    }

    // MARK: - 今日目标

    private var todayProgress: some View {
        SummaryCard(title: "今日目标") {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Text("\(store.todayCount) / \(limit) 支")
                        .font(.headline)
                    Spacer()
                    Text(remainingText)
                        .font(.subheadline)
                        .foregroundStyle(remainingColor)
                }
                ProgressView(value: Double(min(store.todayCount, limit)), total: Double(max(limit, 1)))
                    .tint(.orange)
                if store.todayCount > limit {
                    Text("已超过目标 \(store.todayCount - limit) 支。温柔地提醒自己：每一步都算数。")
                        .font(.footnote)
                        .foregroundStyle(.orange)
                }
            }
        }
    }

    private var remainingText: String {
        let diff = limit - store.todayCount
        if diff > 0 { return "还可抽 \(diff) 支" }
        if diff == 0 { return "已达标" }
        return "已超 \(-diff) 支"
    }

    private var remainingColor: Color {
        limit - store.todayCount >= 0 ? .green : .orange
    }

    // MARK: - 倒计时

    private var countdown: some View {
        SummaryCard(title: "戒烟倒计时") {
            HStack(spacing: 12) {
                Image(systemName: "hourglass")
                    .font(.title2)
                    .foregroundStyle(.orange)
                VStack(alignment: .leading, spacing: 4) {
                    Text(countdownTitle)
                        .font(.title3.weight(.semibold))
                    Text("目标日：\(DateHelpers.mediumDate(store.settings.quitDate))")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Spacer()
            }
        }
    }

    private var countdownTitle: String {
        let days = DateHelpers.days(until: store.settings.quitDate)
        if days > 0 { return "距离目标日还有 \(days) 天" }
        if days == 0 { return "今天就是目标日" }
        return "已超过目标日 \(-days) 天"
    }

    // MARK: - 进步总结

    private var progressSummary: some View {
        SummaryCard(title: "你的进步") {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    statItem(value: "\(avoided)", label: "少抽（支）")
                    Divider().frame(height: 34)
                    statItem(value: DateHelpers.yuan(moneySaved), label: "预计省下")
                }
                Text(encouragement)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private func statItem(value: String, label: String) -> some View {
        VStack(spacing: 4) {
            Text(value)
                .font(.title3.weight(.semibold))
                .foregroundStyle(.orange)
            Text(label)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
    }

    private var encouragement: String {
        Encouragement.message(avoided: avoided, savedYuan: moneySaved, streak: streak)
    }
}
