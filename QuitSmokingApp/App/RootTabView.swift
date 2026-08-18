import SwiftUI

/// 底部三页：首页 / 统计 / 设置。
/// DEBUG 下支持启动参数 `-tabStats` / `-tabSettings`，供 CI 截图定位到指定页。
struct RootTabView: View {
    private enum Tab: Hashable {
        case home, stats, settings
    }

    @State private var selection: Tab

    init() {
        #if DEBUG
        let arguments = ProcessInfo.processInfo.arguments
        if arguments.contains("-tabStats") {
            _selection = State(initialValue: .stats)
        } else if arguments.contains("-tabSettings") {
            _selection = State(initialValue: .settings)
        } else {
            _selection = State(initialValue: .home)
        }
        #else
        _selection = State(initialValue: .home)
        #endif
    }

    var body: some View {
        TabView(selection: $selection) {
            HomeView()
                .tabItem { Label("首页", systemImage: "flame") }
                .tag(Tab.home)
            StatsView()
                .tabItem { Label("统计", systemImage: "chart.bar.xaxis") }
                .tag(Tab.stats)
            SettingsView()
                .tabItem { Label("设置", systemImage: "gearshape") }
                .tag(Tab.settings)
        }
    }
}
