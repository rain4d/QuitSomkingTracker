import SwiftUI
import UserNotifications
import UIKit

struct SettingsView: View {
    @EnvironmentObject private var store: AppStore
    @State private var authorizationStatus: UNAuthorizationStatus = .notDetermined
    @State private var showResetConfirmation = false

    var body: some View {
        NavigationStack {
            Form {
                goalSection
                reminderSection
                dataSection
                aboutSection
            }
            .navigationTitle("设置")
            .task { await refreshAuthorization() }
        }
    }

    // MARK: - 戒烟目标

    private var goalSection: some View {
        Section("戒烟目标") {
            DatePicker("开始日期", selection: $store.settings.startDate, displayedComponents: .date)
            DatePicker("目标日期", selection: $store.settings.quitDate, displayedComponents: .date)
            Stepper(value: $store.settings.dailyLimit, in: 1...99) {
                LabeledContent("每日支数目标", value: "\(store.settings.dailyLimit) 支")
            }
            Stepper(value: $store.settings.pricePerPack, in: 0...200, step: 1) {
                LabeledContent("每包价格", value: "\(Int(store.settings.pricePerPack)) 元")
            }
            Stepper(value: $store.settings.cigarettesPerPack, in: 1...40) {
                LabeledContent("每包支数", value: "\(store.settings.cigarettesPerPack) 支")
            }
        }
    }

    // MARK: - 本地提醒

    private var reminderSection: some View {
        Section {
            Toggle("每日提醒", isOn: $store.settings.reminderEnabled)
            if store.settings.reminderEnabled {
                DatePicker("提醒时间", selection: reminderTimeBinding, displayedComponents: .hourAndMinute)
            }
            HStack {
                Text("通知权限")
                Spacer()
                Text(authorizationText)
                    .foregroundStyle(.secondary)
            }
            if authorizationStatus == .denied {
                Button("去系统设置开启") {
                    if let url = URL(string: UIApplication.openSettingsURLString) {
                        UIApplication.shared.open(url)
                    }
                }
            }
            Button("发送一条测试提醒") {
                store.notifications.sendTestNotification()
            }
        } header: {
            Text("本地提醒")
        } footer: {
            Text("每天在固定时间提醒你记录；当今天接近或超过目标支数时，会发一条温和提醒。所有通知都在本机生成，无需联网。")
        }
    }

    private var reminderTimeBinding: Binding<Date> {
        Binding(
            get: {
                var components = DateComponents()
                components.hour = store.settings.reminderHour
                components.minute = store.settings.reminderMinute
                return Calendar.current.date(from: components) ?? Date()
            },
            set: { date in
                let components = Calendar.current.dateComponents([.hour, .minute], from: date)
                store.settings.reminderHour = components.hour ?? 21
                store.settings.reminderMinute = components.minute ?? 0
            }
        )
    }

    private var authorizationText: String {
        switch authorizationStatus {
        case .authorized, .provisional, .ephemeral:
            return "已允许"
        case .denied:
            return "已拒绝"
        default:
            return "未授权"
        }
    }

    // MARK: - 数据

    private var dataSection: some View {
        Section {
            HStack {
                Label("数据存储", systemImage: "internaldrive")
                Spacer()
                Text("仅保存在本机")
                    .foregroundStyle(.secondary)
            }
            Button("清空所有数据", role: .destructive) {
                showResetConfirmation = true
            }
        } footer: {
            Text("应用不联网、不登录、不上传任何数据。所有记录以 JSON 文件保存在本机应用沙盒中，删除应用即同时删除。")
        }
        .confirmationDialog(
            "确定要清空所有记录吗？此操作不可撤销。",
            isPresented: $showResetConfirmation,
            titleVisibility: .visible
        ) {
            Button("清空全部数据", role: .destructive) {
                store.resetAllData()
            }
            Button("取消", role: .cancel) {}
        }
    }

    // MARK: - 关于

    private var aboutSection: some View {
        Section("关于") {
            HStack {
                Text("版本")
                Spacer()
                Text(versionString)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private var versionString: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
    }

    private func refreshAuthorization() async {
        authorizationStatus = await store.notifications.authorizationStatus()
    }
}
