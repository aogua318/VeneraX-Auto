# Fork 变更记录

只记录里程碑与版本摘要；逐次代码细节以 Git 提交历史为准。每次版本变更同步更新本文件。

## 待发布 — 3.1.0+273（基于上游 3.0.6+272）

### 基础设施（已完成）
- 从 `E:/Demo/github/VeneraX new/VeneraX-master` 迁移到纯 ASCII 路径 `E:/Demo/github/venerax-auto/VeneraX-master`。
- 初始化本地 Git 仓库：`master` 基线提交并打 tag `upstream-3.0.6`，开发在 `custom` 分支。
- 基线验证：Flutter 3.44.3 `flutter pub get` 成功；`flutter analyze` 0 error / 0 warning / 216 条既有 info（仅 lint）。
- 新增 `AGENTS.md`、`doc/fork/{REQUIREMENTS,HOOKS,CHANGELOG,UPSTREAM_SYNC}.md`。
- `.gitignore` 增加 fork 防误提交规则（APK/AAB/JKS/keystore/env/本机文件）。
- fork 身份：`pubspec.yaml` 版本 `3.1.0+273`；`applicationId = io.github.kyosee.venera.auto`；Manifest/资源应用名 `VeneraX Auto`；关于页标题使用 `VeneraX Auto`。
- 独立签名：生成 `android/keystore.jks`（alias `venera`，PKCS12，RSA 2048，10000 天）与本地 `android/key.properties`（均不入库）；证书 SHA-256 `84:8A:A3:3C:43:59:2A:91:C3:E4:13:60:1D:34:63:D2:71:C6:B1:3C:53:B9:45:F6:5F:A1:5F:89:E8:E2:A1:F2`，官方 3.0.6 APK 为 `497a8ded1cfb818b12226cffee3012e92d86801f5f2129ef0a32a8f2c59f9634`，已确认不同。补充 `android/key.properties.example` 模板。
- 修复改包名后启动图标切换的 `ComponentName`（`MainActivity.applyLauncherIcon` 改用 manifest namespace 包名）。
- 禁用应用内更新：新增 `lib/fork/fork_config.dart`（`ForkConfig.appUpdateCheckEnabled = false`）；启动检查、关于页入口/开关、设置搜索条目、`checkUpdateUi` 均为空操作/隐藏。
- 验证：`flutter analyze` 仍为 0 error / 0 warning / 216 既有 info；`flutter test --no-pub test/settings_navigation_test.dart` 47 项全部通过。
- 环境检查（2026-12-26）：按 `BUILD_ENV.md` 逐项核对，工具齐全（Git 2.55、Flutter 3.44.3/Dart 3.12.2、JDK 21 与 JDK 17、Android SDK platform-36/build-tools 36.0.0/platform-tools/NDK 28.0.13004108、Python 3.13.1、Rust 1.95.0 + 5 targets、Gradle 8.13 已缓存、ONNX Runtime 依赖已缓存、Node v24 可选可用、`local.properties` 与 keystore/key.properties 正常且指纹一致）。完整 APK 构建尚未执行。
- GitHub 同步：本地仓库已关联 `origin = https://github.com/aogua318/VeneraX-Auto.git`，已推送 `master`、`custom` 与基线 tag `upstream-3.0.6`；未推送任何发布 tag，未包含 keystore/key.properties。
- 文档重写：`README.md` / `README_EN.md` 改为 VeneraX Auto 说明（身份、下载与架构、新增功能清单、使用入口、构建、反馈、GPLv3 与上游声明，保留上游免责声明原文）；`.github/ISSUE_TEMPLATE/config.yml` 与 `bug/enhancement/question` 模板的链接、品牌、占位版本和标签更新为 `aogua318/VeneraX-Auto` / `VeneraX Auto`。
- fork 仓库引用：`lib/pages/settings/about.dart` 的 `kUpdateRepoOwner/kUpdateRepoName` 改为 `aogua318` / `VeneraX-Auto`，关于页仓库链接、Changelog 发布页链接及诊断页新建 Issue 链接均指向 fork（应用内更新检查仍保持禁用）。
- 清理上游残留：删除根目录 `altstore-source.json` / `altstore-source-beta.json`、`.github/actions`、`.github/scripts`、`.github/workflows`（含 main/analyze/issue 自动化/Apple/OCR/增量更新等上游工作流）、`ISSUE_AUTOMATION.md`、`issue-flow-preview.html`、`issue-triage-prompt.md`、`actionlint.yaml`；`.github` 仅保留 `ISSUE_TEMPLATE/*`。同步更新 README / BUILD_ENV / UPSTREAM_SYNC / AGENTS 说明。
- 关闭 Dependabot：删除 `.github/dependabot.yml`（commit `2be72b7`）并删除远端两个 Dependabot 分支（`dependabot/pub/archive-4.8.0`、`dependabot/pub/flutter_staggered_grid_view-0.9.0`）。
- 重新构建 APK（17:54，包含 about 仓库链接修复），并通过 ADB 覆盖安装到小米平板（arm64-v8a，lastUpdateTime 17:58:38）。
- 文档：新增 `doc/fork/BUILD_ENV.md`（完整构建工具清单、PowerShell 安装/验证命令、产物与校验方式、常见问题），`AGENTS.md` 环境章节同步引用并补充必需工具总览（Flutter 3.44.3、JDK 17/21、Android SDK platform 36/build-tools 36.0.0/NDK 28.0.13004108/platform-tools、Python 3、Rust 1.95+5 targets、Gradle 8.13）。

### 功能清单（3.1.0+273）
- [x] 平滑自动滚动（毫秒/屏、触摸暂停恢复、章末停止/续滚、屏幕常亮）
- [x] 外设按键映射（Android 手柄/DPAD/键盘/媒体键，自定义绑定）
- [x] 组合翻章（首页/上一章、尾页/下一章；底部首/尾页按钮同逻辑）
- [x] 下一页行为设置（整页跳转 / 固定距离 10%–100%）
- [x] 按键调速（±100ms 即时生效）
- [x] 章末自动切本（收藏夹相邻本；无上/下一章时）
- [x] 当前页设置成封面（阅读器更多菜单新增）
- [x] 收藏页独立列表/网格视图切换（兼容现有排序/筛选/搜索；设置键 `favoritesViewMode`）
- [x] 应用内常驻焦点与手柄确认键（非阅读器 DPAD 移焦点、A 确认、B 返回；阅读器保持原默认；映射新增 `confirm` 动作）
- [x] 按键映射一次性跳 x 页（向前/向后共用可设 `inputJumpPageCount`，默认 10，范围 1–999，章内夹取）
- 修复：方向焦点跨嵌套 FocusScope 进入侧边栏按钮（`GamepadFocusTraversalPolicy`）
- 构建修复：`MainActivity` 不再依赖 `file_selector_android` 内部 `FileUtils`（改为本地 `resolveDocumentPath`，主存储路径解析行为与缓存复制回退保持一致）
- [ ] fork 身份配置（`3.1.0+273`、`io.github.kyosee.venera.auto`、`VeneraX Auto`、新 keystore、禁用更新检查、图标 alias 修复）

---

## 记录模板

```md
## 版本号（基于上游 x.y.z）
### 新增
- ...
### 修复
- ...
### 变更 / 已知问题
- ...
```
