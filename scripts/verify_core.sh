#!/usr/bin/env bash
# 核心逻辑验证：无需 Xcode / iOS 模拟器，只需 macOS 自带的 Swift 工具链。
#   1) 类型检查核心源码（模型 / 服务 / Store）
#   2) 运行核心逻辑测试（统计、通知决策、持久化往返）
#   3) 视图层冒烟类型检查（macOS SDK；iOS 专属的设置页用桩替代）
set -euo pipefail
cd "$(dirname "$0")/.."

SRC="QuitSmokingApp"
BUILD="build/verify"
CORE_SOURCES=(
  "$SRC/Models/DailyCount.swift"
  "$SRC/Models/GoalSettings.swift"
  "$SRC/Models/Statistics.swift"
  "$SRC/Models/Encouragement.swift"
  "$SRC/Services/DateHelpers.swift"
  "$SRC/Services/NotificationPlanner.swift"
  "$SRC/Services/NotificationManager.swift"
  "$SRC/Stores/AppStore.swift"
)

mkdir -p "$BUILD/modulecache" "$BUILD/TestApp.app/Contents/MacOS" "$BUILD/tmp-tests"

echo "== 1/3 类型检查核心源码（含 DEBUG 条件编译） =="
swiftc -typecheck -D DEBUG -module-cache-path "$BUILD/modulecache" "${CORE_SOURCES[@]}"
echo "通过"

echo "== 2/3 运行核心逻辑测试 =="
# 测试进程需要 app bundle 才能使用 UserNotifications（不弹权限，仅验证不崩溃）。
swiftc -parse-as-library -module-cache-path "$BUILD/modulecache" \
  -o "$BUILD/TestApp.app/Contents/MacOS/runner" \
  "${CORE_SOURCES[@]}" Tests/CoreLogicTests/Runner.swift
cat > "$BUILD/TestApp.app/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleIdentifier</key>
    <string>com.quitsmoking.tracker.tests</string>
    <key>CFBundleName</key>
    <string>CoreLogicTests</string>
    <key>CFBundleExecutable</key>
    <string>runner</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>CFBundleVersion</key>
    <string>1</string>
    <key>CFBundleShortVersionString</key>
    <string>1.0</string>
</dict>
</plist>
PLIST
"$BUILD/TestApp.app/Contents/MacOS/runner"

echo "== 3/3 视图层冒烟类型检查（macOS SDK，设置页用桩；含 DEBUG 条件编译） =="
cat > "$BUILD/SettingsViewStub.swift" <<'SWIFT'
import SwiftUI
struct SettingsView: View {
    var body: some View { Text("stub") }
}
SWIFT
swiftc -typecheck -D DEBUG -module-cache-path "$BUILD/modulecache" \
  "${CORE_SOURCES[@]}" \
  "$SRC/App/QuitSmokingApp.swift" \
  "$SRC/App/RootTabView.swift" \
  "$SRC/Views/HomeView.swift" \
  "$SRC/Views/StatsView.swift" \
  "$SRC/Views/Components/SummaryCard.swift" \
  "$SRC/Views/Components/EditTodayCountView.swift" \
  "$BUILD/SettingsViewStub.swift"
echo "通过"

echo ""
echo "全部验证通过 ✅"
