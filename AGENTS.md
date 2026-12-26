# AGENTS.md — VeneraX Auto（fork 开发规范）

本文件是 AI 与开发者进入本仓库的入口；所有改动必须遵守。更细的规则见 `doc/fork/`：

- 需求与已确认决策：`doc/fork/REQUIREMENTS.md`
- 构建环境与必需工具（安装/验证命令）：`doc/fork/BUILD_ENV.md`
- 上游 Hook 与设置键清单：`doc/fork/HOOKS.md`
- 变更记录：`doc/fork/CHANGELOG.md`
- 上游同步手册：`doc/fork/UPSTREAM_SYNC.md`

## 项目定位

- 上游基线：`Kyosee/VeneraX` 3.0.6+272（本地 Git tag `upstream-3.0.6`，当前开发分支 `custom`）。
- 本 fork 远端：`origin` = `https://github.com/aogua318/VeneraX-Auto.git`（`master` 上游基线 / `custom` 开发分支 / `upstream-3.0.6` tag 已推送；默认分支建议在 GitHub 设置为 `custom`）。
- 本 fork 应用名：**VeneraX Auto**；Android `applicationId`：`io.github.kyosee.venera.auto`。
- 当前版本：`3.1.0+273`。与官方 `io.github.kyosee.venera` 共存：**必须同时使用独立包名和独立签名 keystore**。
- 应用内更新检查已禁用（`lib/fork/fork_config.dart` 中 `ForkConfig.appUpdateCheckEnabled = false`）；不得重新启用上游更新/下载流程，除非改指本 fork 仓库并确认签名策略。
- 上游多平台 CI 工作流/脚本与 `altstore-source*.json` 已清理，`.github` 仅保留 Issue 模板；Actions 保持禁用，APK 采用本地构建 + GitHub Releases 手动上传（如需 CI 新建 Android-only workflow，不要恢复上游全平台流程）。
- 参考实现仅作行为参考：`../_archive/VeneraX-Auto-master`（旧版 2.3.4）与官方 APK `../_archive/VeneraX-3.0.6.apk` 均在仓库外，**不要提交进本仓库**。
- 许可证：GPLv3，保留 `LICENSE`、上游归属与免责声明，不冒充官方发布。

## 版本规则

- 小构建：`versionName` +0.0.1，同时 build 号（`+` 后数字）+1（例：`3.1.0+273` → `3.1.1+274`）。
- 大改：`versionName` +0.1.0，build 号 +1（例：`3.1.0+273` → `3.2.0+274`）。
- 每次版本变更同步更新 `doc/fork/CHANGELOG.md`；若走 GitHub Release，需补 `release-notes/v<versionName>.en.md` 与 `.zh-CN.md`。
- 不重写已推送的 tag / 已发布 Release（上游 CI 会拒绝重建）。

## 环境与基线

> 完整工具清单、版本要求与 PowerShell 安装/验证命令见 **`doc/fork/BUILD_ENV.md`**，修改/构建前先读。

- 必须使用 **Flutter 3.44.3**（本机：`D:/demoapp/flutter-3.44.3/bin/flutter`；其他设备自行安装同版本，不要把本机绝对路径写进仓库文档或脚本）。
- 项目路径尽量保持纯 ASCII、无空格；避免 Flutter AOT 在非 ASCII 路径下报 `app.dill` 读取失败。
- **必需构建工具总览**：
  - Git；Flutter 3.44.3（Dart 3.12.2）；
  - JDK 17（CI）或 21（本机已验证）；
  - Android SDK：`platforms;android-36`、`build-tools;36.0.0`、`platform-tools`（adb）、NDK `28.0.13004108`；
  - Python 3.x（`python` 需在 PATH，用于 `native/ocr/build.py`）；
  - Rust **1.95** + targets：`aarch64-linux-android`、`armv7-linux-androideabi`、`x86_64-linux-android`、`aarch64-apple-darwin`、`x86_64-apple-darwin`（由 `rust-toolchain.toml` 固定；OCR 与 rhttp 编译需要）；
  - Gradle 8.13（wrapper 首次构建自动下载，需要网络）；Node.js 20+（可选，未来 CI/辅助脚本；本机已验证 v24），本地 APK 构建不需要。
- 基线状态（3.0.6 原样）：`flutter pub get` 成功；`flutter analyze` 为 0 error / 0 warning / 216 条既有 info（多来自本地 `packages/` 与上游代码）。新代码不允许引入 error/warning，尽量不新增 info。
- 国内镜像环境（`PUB_HOSTED_URL=https://pub.flutter-io.cn` 等）偶尔会导致首次 `flutter pub get` 下载失败，重试即可。
- **不要自动下载新工具链**：用户要求遇到需要下载额外工具（Rust/NDK/模型/大型 SDK 等）时先停下告知并让用户自行下载。当前 `rust-toolchain.toml` 要求 Rust `1.95` 及上述 5 个 targets；本机已安装 `1.95-x86_64-pc-windows-msvc` 且 5 个 targets 齐全（本机 `RUSTUP_HOME=E:\huancun\rustup`）。在其他设备缺失时先按 `doc/fork/BUILD_ENV.md` 安装，再执行完整 APK 构建。
- 迁移或移动目录后需清理 `.dart_tool/`、`build/`、`android/.gradle/`、`android/app/.cxx/` 后重新 `flutter pub get`。
- 常用命令：
  ```bash
  flutter pub get
  flutter analyze
  flutter test --no-pub test/fork
  flutter build apk --release
  adb install -r build/app/outputs/apk/release/VeneraX-<version>-arm64-v8a.apk
  ```
  （以 `flutter --version` 确认当前 SDK 为 3.44.3；本机可直接用上面的绝对路径可执行文件。）

## 签名与共存

- 生成/使用独立 release keystore（`android/keystore.jks`，alias `venera`；模板见 `android/key.properties.example`），通过本地 `android/key.properties` 引用；**两者都被 `.gitignore` 忽略，禁止提交**。
- 本机已生成的新证书 SHA-256：`84:8A:A3:3C:43:59:2A:91:C3:E4:13:60:1D:34:63:D2:71:C6:B1:3C:53:B9:45:F6:5F:A1:5F:89:E8:E2:A1:F2`；官方 3.0.6 APK 证书 SHA-256：`497a8ded1cfb818b12226cffee3012e92d86801f5f2129ef0a32a8f2c59f9634`（已确认不同）。
- 所有设备与 CI 必须使用同一把 release keystore，否则 APK 无法覆盖升级；Keystore 与密码另行备份，不写进仓库或聊天记录。
- 当前 `android/app/build.gradle` 缺少 `android/key.properties` 会直接报错；`storeFile` 使用相对 `android/` 的路径（`keystore.jks`）。
- 修改 `applicationId` 后需检查 `MainActivity.kt` 中依赖 `packageName` 的组件名逻辑（启动图标 alias 使用 `namespace` 包名，不能用 `applicationId` 拼接）。

## 代码组织与 Hook 规范

- 新增功能逻辑优先放在独立目录 `lib/fork/`（纯策略、设置模型、UI 组件、工具类）；对应测试放 `test/fork/`。
- 尽量不改上游大文件；确需修改的每一处都加注释标记：
  ```dart
  // FORK-HOOK: <ID> — <一句话说明>
  ```
  并在 `doc/fork/HOOKS.md` 登记 ID、上游文件/符号、用途与适配版本。修改上游文件时保持最小 diff，禁止顺手格式化或重排无关代码。
- 禁止整文件复制上游源码后再改；禁止把旧版 `VeneraX-Auto-master` 的大文件直接覆盖进来。
- 不随意新增第三方依赖；确需新增时先说明理由并同步检查 `pubspec.lock` 与各平台构建。
- Android 原生新代码放独立 Kotlin 文件（如 `HardwareKeys.kt`），`MainActivity.kt` 只保留最小注册/转发 hook。
- 新增设置项必须：
  1. 在 `lib/foundation/appdata.dart` 的 `Settings._data` 提供默认值；
  2. 使用现有阅读设置作用域（`getReaderSetting` / `setEffectiveReaderSetting`）；
  3. 在 `doc/fork/HOOKS.md` 的设置键登记表登记；
  4. 补设置搜索索引（如适用）与中文 `.tl` 翻译。
- 新功能优先纯函数/小类便于单测；涉及阅读器行为必须补对应测试。
- 不主动添加与任务无关的功能、重构、注释或兼容层；注释只写不明显的约束/原因。

## 工作流程

- 与用户使用中文沟通；探索性问题先给建议与取舍，不擅自大改。
- 新需求先做需求分析并确认关键决策（默认值、边界行为、命名），再实施。
- 每个功能独立提交，提交信息说明“为什么”；提交前检查 `git status`、`git diff --cached`，禁止包含 keystore、`key.properties`、APK、本机路径、个人数据。
- 功能完成标准：静态分析无新增问题 → 相关测试通过 → 更新需求状态/`HOOKS.md`/`CHANGELOG.md` → 构建 APK 并（按需）实机验证共存与功能。
- 不执行 `git push`、发布 Release、删除归档文件等外部/不可逆操作，除非用户明确要求。
- 用户偏好端到端交付：分析、实现、测试、构建；若需在实机验证会说明未验证项。

## 上游同步

见 `doc/fork/UPSTREAM_SYNC.md`。核心原则：保持 `upstream-*` 基线 tag；`custom` 分支承载 fork 改动；上游更新后按 `HOOKS.md` 逐项核对并跑测试/构建；`REQUIREMENTS.md` 是用户需求的唯一权威记录。
