import SwiftUI

/// 手动修改今天支数的半高弹层。
struct EditTodayCountView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss
    @State private var count = 0

    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                Stepper(value: $count, in: 0...200) {
                    Text("今天已抽 \(count) 支")
                        .font(.title3)
                }
                Text("修改会立即保存到本机。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                Spacer(minLength: 0)
            }
            .padding()
            .navigationTitle("修改今日记录")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("完成") {
                        store.setCount(on: Date(), to: count)
                        dismiss()
                    }
                }
            }
            .onAppear { count = store.todayCount }
        }
        .presentationDetents([.height(220)])
    }
}
