# 戒烟记录（QuitSmokingTracker）

简洁、私密的 iPhone 戒烟记录 App（SwiftUI MVP）。

- 数据**仅保存在本机**：JSON 文件存于应用沙盒，不登录、不联网、不上传任何数据
- 中文界面，干净克制，深色模式自动适配
- 最低支持 **iOS 16.0**（Swift Charts 需要）
- 无任何第三方依赖

## 功能对照

| 需求 | 实现 |
| --- | --- |
| 首页显示“今天已抽 X 支”，+1 / 撤销 / 手动修改 | 首页大数字 + “+1 支”主按钮 + 撤销按钮 + 修改弹层（Stepper） |
| 戒烟目标日期、每日支数目标、开始日期；倒计时与今日目标完成情况 | 设置页三项配置；首页倒计时卡片 + 今日进度条（X / 目标 支） |
| 每日与每周统计图：支数、趋势、连续达标天数 | 统计页：近 7 天每日柱状图、近 8 周每周柱状图（含目标虚线）、趋势对比、连续达标天数 |
| 本地通知：每日固定时间提醒；接近/超过目标时温和提醒 | 每日提醒（`UNCalendarNotificationTrigger` 循环触发）+ 接近（≥ 目标-2）/超过目标的一次性提醒（每天每种至多一次），全部本机调度 |
| 少抽数量、预计省钱、鼓励语 | 首页“你的进步”卡片：按“每日目标 × 已过天数 − 实际支数”折算少抽数与省钱金额，按里程碑给出鼓励语 |

## 项目结构

```
QuitSmokingApp/
├── QuitSmokingApp.xcodeproj/        # Xcode 工程（由脚本生成，已提交）
├── scripts/
│   └── generate_project.py          # 重新生成工程文件的脚本
└── QuitSmokingApp/
    ├── App/
    │   ├── QuitSmokingApp.swift     # @main 入口：初始化 Store、请求通知权限
    │   └── RootTabView.swift        # 底部三页：首页 / 统计 / 设置
    ├── Models/
    │   ├── DailyCount.swift         # 按天聚合的抽烟记录（Codable）
    │   ├── GoalSettings.swift       # 目标与提醒设置（Codable）
    │   ├── Statistics.swift         # 纯函数统计：序列、连续达标、少抽折算
    │   └── Encouragement.swift      # 鼓励语分级
    ├── Stores/
    │   └── AppStore.swift           # 唯一数据入口：状态 + JSON 原子落盘 + 通知联动
    ├── Services/
    │   ├── NotificationManager.swift# 本地通知调度（系统 API 副作用）
    │   ├── NotificationPlanner.swift# 通知决策纯逻辑：要不要发、发什么、ID 去重
    │   └── DateHelpers.swift        # 日期与金额格式化
    ├── Views/
    │   ├── HomeView.swift           # 首页
    │   ├── StatsView.swift          # 统计页（Swift Charts）
    │   ├── SettingsView.swift       # 设置页
    │   └── Components/
    │       ├── SummaryCard.swift    # 圆角卡片容器
    │       └── EditTodayCountView.swift
    └── Resources/
        └── Assets.xcassets          # 强调色 + App 图标占位
Tests/
└── CoreLogicTests/Runner.swift      # 核心逻辑断言测试（无需 iOS SDK）
scripts/
├── generate_project.py             # 重新生成工程文件
└── verify_core.sh                   # 一键本地验证（无需 Xcode）
.github/
└── workflows/ios-build.yml          # 云端构建 + 模拟器截图
```

## 运行步骤

环境要求：macOS + **Xcode 15 或更高**（含 iOS 16+ 模拟器）。

1. 打开工程：

   ```sh
   open QuitSmokingApp.xcodeproj
   ```

2. 在 Xcode 顶部选择任意 iPhone 模拟器（如 iPhone 15 Pro），按 `Cmd + R` 运行。
3. 首次启动会弹出通知权限请求；允许后即可收到每日提醒。
4. 验证通知：`设置 → 本地提醒 → 发送一条测试提醒`（2 秒后弹出）。
5. 真机运行：在 `Signing & Capabilities` 里选择你的 Apple 开发者账号即可（模拟器无需签名）。

> App 图标暂为占位（构建时会有图标警告，不影响运行）；后续可在
> `Assets.xcassets/AppIcon.appiconset` 放入 1024×1024 图标。

## 如何验证（没有 Xcode / 模拟器时）

分三个层级，前两层不需要 Xcode。

### 1. 本机一键验证核心逻辑（macOS，零 Xcode）

只需 macOS 自带的 Swift 工具链：

```sh
bash scripts/verify_core.sh
```

它会做三件事：类型检查核心源码 → 运行断言测试（统计、通知决策、持久化往返，
并打印真实的 store.json 样例）→ 视图层冒烟类型检查。

### 2. 云端构建 + 模拟器截图（免费 GitHub Actions）

GitHub 的 macOS runner 自带 Xcode 和 iPhone 模拟器，把项目推到 GitHub 后，
`.github/workflows/ios-build.yml` 会自动：编译整个 iOS 目标（校验全部 SwiftUI
视图，包括本机无法检查的设置页）→ 启动模拟器安装运行 → 给首页 / 统计 / 设置
三个页面各截一张图（含演示数据），作为 Actions 产物下载查看。

```sh
git init && git add . && git commit -m "init"
git remote add origin git@github.com:<你的账号>/QuitSmokingTracker.git
git push -u origin main
```

然后在仓库的 **Actions** 页面查看 `iOS 构建与验证` 运行结果，构建成功后
在 **Summary → Artifacts** 下载 `app-screenshots` 即可看到三个页面的截图。
（也可以在 Actions 页手动触发 `workflow_dispatch`。）

> 截图相关是 DEBUG 专用启动参数：`-skipPermissionPrompt`（跳过权限弹窗）、
> `-seedDemoData`（写入 6 天示例数据）、`-tabStats` / `-tabSettings`（定位到
> 指定 Tab）。Release 构建完全忽略它们，不影响正式行为。

### 3. 想在自己机器上真正运行

安装 Xcode（App Store，约 11 GB），然后按上面的「运行步骤」打开工程运行模拟器，
或连接 iPhone 真机（需在 Signing & Capabilities 选择你的开发者账号）。

## 发布（打包）清单

⚠️ **`scripts/verify_core.sh` 通过 ≠ 可以发布。** 它只验证核心逻辑与 macOS 侧类型
检查；iOS 目标的真实编译（设置页、Charts、App 入口）从未被验证过。发布前请逐项
确认：

| # | 事项 | 说明 | 状态 |
| --- | --- | --- | --- |
| 1 | iOS 目标编译通过 | 推 GitHub 跑 `ios-build.yml`（方案 2），或装 Xcode 本地构建 | ⬜ 待做 |
| 2 | 模拟器/真机冒烟 | 三页切换、+1/撤销/修改、图表渲染、通知投递（真机才能完全确认） | ⬜ 待做 |
| 3 | App 图标 | 已生成 1024×1024 无 alpha 图标（`scripts/generate_app_icon.swift`） | ✅ 已完成 |
| 4 | 版本号 / 构建号 | 当前 `MARKETING_VERSION = 1.0`、`CURRENT_PROJECT_VERSION = 1`（pbxproj 中） | ✅ 已配置 |
| 5 | 签名 | App Store / TestFlight 需要 Apple Developer Program（$99/年）；免费 Apple ID 只能本机自签 7 天自用 | ⬜ 需账号 |
| 6 | App Store Connect 信息 | 本应用无网络、无账号、不收集数据，隐私栏只需如实声明“不收集数据”；需上传截图与预览 | ⬜ 需账号 |

常见发布路径：

- **只想自己用**：装 Xcode → 连接 iPhone → 选自己（免费）账号 → `Cmd+R` 真机运行
  （免费签名 7 天过期，需重新安装）。
- **TestFlight 内测**：Apple Developer 账号 → Xcode `Product → Archive` →
  上传到 App Store Connect → TestFlight 分发测试。
- **App Store 上架**：同上，另外在 App Store Connect 填写审核信息（截图、隐私声明等）。

## 侧载安装到自己的 iPhone（免费，无需 Xcode）

前提：iPhone 系统 iOS 16+；有一台 macOS 或 Windows 电脑；一个免费 Apple ID。

1. 在 GitHub Actions 的绿色运行里下载 **app-ipa** 产物（`QuitSmokingTracker.ipa`，真机目标、未签名）。
2. 电脑安装 [AltServer](https://altstore.io)（或 Windows 的 [Sideloadly](https://sideloadly.io)）。
3. AltStore 方式：
   - 电脑运行 AltServer → iPhone 用数据线连电脑（并开启 Wi-Fi 同步）→ 在手机上安装 AltStore
   - 把 `.ipa` 传到手机（隔空投送或文件 App）→ 用 AltStore 打开并安装，输入你的 Apple ID 与密码（仅用于免费签名）
   - 首次安装后：iPhone「设置 → 通用 → VPN 与设备管理」→ 信任该开发者证书
4. 免费签名的限制：**7 天过期**（AltStore 会在电脑开着 AltServer 且同一 Wi-Fi 时自动续签；Sideloadly 需 7 天后重装）；免费账号同时最多安装 3 个签名 App。
5. 需要长期稳定分发（家人朋友、无 7 天限制）时，改用 TestFlight（Apple Developer Program，$99/年）。

## 数据与隐私

- 数据文件：`Application Support/QuitSmokingTracker/store.json`（应用沙盒内），
  每次修改都原子写入；删除应用即删除全部数据。
- 通知全部由系统在本机调度，不涉及网络。
- 设置页可一键“清空所有数据”。

## 工程文件维护

新增/删除源文件后重新生成 `project.pbxproj`（对象 ID 由路径哈希生成，保持稳定）：

```sh
python3 scripts/generate_project.py
```

## 本地验证（无 Xcode 时）

本仓库的纯逻辑部分（模型、统计、持久化、通知）不依赖 iOS 专属框架，
可用 macOS 自带的 Swift 工具链检查：

```sh
cd QuitSmokingApp
swiftc -typecheck -module-cache-path build/modulecache \
  Models/DailyCount.swift Models/GoalSettings.swift Models/Statistics.swift \
  Models/Encouragement.swift Services/DateHelpers.swift \
  Services/NotificationManager.swift Stores/AppStore.swift
```

## 统计口径说明

- **少抽数量** = `每日目标 × (今天 − 开始日 + 1) − 实际支数`（下限 0）；
  **预计省钱** = 少抽数量 × 每包价格 ÷ 每包支数。
- **连续达标天数**：只统计“有记录且未超过每日目标”的连续天数；
  今天已超标或今天尚未记录时，从昨天开始数。
- **趋势**：近 7 天日均 vs 前 7 天日均的差值。

## 后续可扩展（非 MVP 范围）

- 按小时的分布分析（需要把记录改为带时间戳的单支记录）
- 小组件（WidgetKit）显示今日支数与连续达标天数
- 可选的 iCloud 私有同步（仍不引入账号体系）
