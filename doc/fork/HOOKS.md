# Fork Hooks 与设置键清单

上游更新后按本文件逐项核对。实施功能时同步把“计划”改为实际状态，并登记新增 Hook / 设置键。

## Hook 标记规范

上游文件中每一处 fork 修改使用：

```dart
// FORK-HOOK: <ID> — <说明>
```

ID 唯一、稳定，不改名（上游同步时靠它定位）。尽量把逻辑放在 `lib/fork/`，上游只留调用点。

## 上游 Hook 登记表

| ID | 位置（上游文件 / 符号） | 用途 | 状态 |
|---|---|---|---|
| H-FORK-VERSION | `pubspec.yaml` `version` | fork 版本号 `3.1.0+273`（按 AGENTS.md 规则递增） | 已实现 |
| H-APP-SETTINGS | `lib/foundation/appdata.dart` `Settings._data` | 新增设置项默认值 | 已实现 |
| H-READER-INIT | `lib/pages/reader/reader.dart` `_ReaderState.initState/dispose` | 注册 Android 硬件按键监听、释放 | 已实现 |
| H-READER-KEY | `lib/pages/reader/reader.dart` `onKeyEvent` | 自定义 `inputKeyMap` 优先匹配（含 KeyRepeat） | 已实现 |
| H-READER-ACTIONS | `lib/pages/reader/reader.dart` `_ReaderState` | `handleInputAction`、切章/切本、组合翻章、调速、开关自动滚动 | 已实现 |
| H-READER-VOLUME | `lib/pages/reader/reader.dart` `_VolumeListener` | 音量键接到 `toNextChapterOrComic` / `toPrevChapterOrComic` | 已实现 |
| H-READER-AUTOTURN | `lib/pages/reader/reader.dart` `_AutoPageTurner` | 自动滚动/自动翻页章末与屏幕常亮联动、映射开关自动滚动 | 已实现 |
| H-CONT-TURN | `lib/pages/reader/continuous_mode.dart` `turnPage` | 固定距离滚动分支 | 已实现 |
| H-CONT-AUTOSCROLL | `lib/pages/reader/continuous_mode.dart` 自动滚动区 | 毫秒/屏速度、触摸暂停/恢复、章末停止/续滚、无下章切本 | 已实现 |
| H-CONT-KEY | `lib/pages/reader/continuous_mode.dart` `handleKeyEvent` | 方向键复用统一翻页逻辑 | 已实现 |
| H-CONT-EDGE | `lib/pages/reader/continuous_mode.dart` 边缘翻章/悬浮按钮 | 接入切本回退 | 已实现 |
| H-SCAFFOLD-BOTTOM | `lib/pages/reader/scaffold.dart` 底部首/尾页按钮 | 改为 `toFirstPageOrPrevChapter` / `toLastPageOrNextChapter` | 已实现 |
| H-SCAFFOLD-FLOAT | `lib/pages/reader/scaffold.dart` 悬浮章节箭头 | 切章/切本统一入口 | 已实现 |
| H-SCAFFOLD-MORE | `lib/pages/reader/scaffold.dart` `buildMoreMenuEntries` | “当前页设为封面”菜单项 | 已实现 |
| H-SCAFFOLD-AUTOBAR | `lib/pages/reader/scaffold.dart` `buildAutoTurnBar` | 滚屏速度显示/调速改为毫秒/屏 | 已实现 |
| H-SETTINGS-READER | `lib/pages/settings/reader.dart` | 插入 fork 设置区（自动滚动/下一页/外设按键映射） | 已实现 |
| H-SETTINGS-SEARCH | `lib/pages/settings/settings_search.dart` | 新设置项搜索索引 | 已实现 |
| H-GESTURE-NAV | `lib/pages/reader/gesture.dart` 点按边缘翻章 | 接入切本回退 | 已实现 |
| H-COVER-ACTION | `lib/pages/reader/gesture.dart` / `scaffold.dart` / `reader_image.dart` | 当前页图片 provider 解析与设封面复用；修复 `file://` 原始图路径读取 | 已实现 |
| H-ANDROID-KEYS | `android/app/src/main/kotlin/.../MainActivity.kt` | `dispatchKeyEvent` 转发 + `venera/keys` 通道；独立 `HardwareKeys.kt` | 已实现 |
| H-GAMEPAD-FOCUS | `lib/fork/gamepad_focus.dart`、`lib/main.dart` MaterialApp `builder`、`lib/pages/reader/reader.dart` 路由归属、`lib/fork/input_key_map.dart` `confirm`/跳页动作 | 应用级常驻焦点、DPAD 移焦点、A/确认键激活、B/返回键返回；`GamepadFocusTraversalPolicy` 支持跨 FocusScope 方向聚焦到侧边栏；上下文区分阅读器 | 已实现 |
| H-FAVORITES-GRID | `lib/components/comic.dart` `ComicTile`、`comic_grid.dart` `SliverGridComics`、`layout.dart` `SliverGridDelegateWithComics`、`comic_list.dart` `ComicList`、`pages/favorites/*` | 收藏页独立列表/网格视图切换（仅覆盖收藏页显示模式） | 已实现 |
| H-ANDROID-UTILS | `android/app/src/main/kotlin/.../MainActivity.kt` `resolveDocumentPath` | 替代已变为 internal 的 `file_selector_android.FileUtils.getPathFromUri`，保持主存储 URI 路径解析与缓存复制回退 | 已实现 |
| H-ANDROID-IDENTITY | `android/app/build.gradle` `defaultConfig.applicationId`；`AndroidManifest.xml` `application.android:label`；`res/values/strings.xml` `app_name` | `io.github.kyosee.venera.auto` / `VeneraX Auto` | 已实现 |
| H-ANDROID-ICON | `MainActivity.kt` `applyLauncherIcon` | 改包名后 alias `ComponentName` 改用 manifest namespace 包名 | 已实现 |
| H-UPDATE-DISABLE | `lib/fork/fork_config.dart`；`lib/init.dart` `_checkAppUpdates`；`lib/pages/settings/about.dart` `kUpdateRepoOwner/kUpdateRepoName`（`aogua318` / `VeneraX-Auto`）+ `build` + `checkUpdateUi`；`settings_page.dart` import；`settings_search.dart` 两条目 `visible` | 禁用应用内更新检查与入口；关于页标题使用 `ForkConfig.appName`；关于页仓库/Changelog/诊断 Issue 链接指向 fork 仓库 | 已实现 |

## 新增设置键登记

| 键 | 类型 / 默认值 | 作用域 | 说明 |
|---|---|---|---|
| `autoScrollMsPerScreen` | int / `5000` | 全局 + 设备 + 每漫画 | 平滑滚动速度（毫秒/整屏） |
| `autoScrollOnChapterEnd` | String / `'stop'` | 同上 | `stop` / `nextChapter` |
| `autoScrollResumeAfterTouch` | bool / `false` | 同上 | 触摸暂停后是否自动恢复 |
| `continuousNextPageMode` | String / `'page'` | 同上 | `page` 整页跳转 / `distance` 固定距离 |
| `continuousScrollDistance` | int / `50` | 同上 | 10–100，固定距离百分比 |
| `inputJumpPageCount` | int / `10` | 全局（阅读器有效设置） | 跳页映射每次跳过的页数，1–999 |
| `favoritesViewMode` | String / `auto` | 全局 | `auto` 跟随 `comicDisplayMode`；`list`/`grid` 仅覆盖收藏页视图 |
| `inputKeyMap` | null（未设置=默认绑定）/ Map<String,String> | 全局（Android） | `fl:<keyId>` → `InputAction`（含 `confirm`、`jumpForwardPages`、`jumpBackwardPages`）；显式 `{}` 为空不回退默认；恢复默认写回 null |

> 备注：上游既有 `autoScrollSpeed` 不再作为速度来源（键默认值与旧辅助函数保留以兼容旧配置与既有测试）；平滑滚动速度以 `autoScrollMsPerScreen` 为准。
> 上游既有 `autoPageTurningMode` / `autoPageTurningInterval` / `readerKeepScreenOn` 继续使用，语义有扩展。

## Android 原生新增/修改点

- 新增文件：`android/app/src/main/kotlin/com/github/kyosee/venera/HardwareKeys.kt`（已实现，通道名 `venera/keys`，事件格式 `source:androidKeyCode`，重复事件追加 `:repeat`；Dart 侧 `lib/fork/hardware_keys.dart` 以单订阅+引用计数共享，静态映射 android keyCode → Flutter LogicalKeyboardKey）。
- `MainActivity.kt`：EventChannel 注册与 `dispatchKeyEvent` 转发 gamepad（KEYCODE_BUTTON_A..MODE 或 gamepad/joystick 源）/DPAD/媒体键（含耳机线控 HEADSETHOOK）；不拦截 Back/Menu/普通键盘；音量键仍走现有 `VolumeListener`。
- `AndroidManifest.xml`：应用 label。
- `android/app/build.gradle`：`applicationId`、签名配置（保持 `key.properties` 必填或按需调整）。

## 上游更新核对清单

1. 确认 `upstream-*` 新基线 tag 与当前 `custom` 分支。
2. 对照本表逐个确认 Hook 仍在（符号/调用点存在、行为未被上游新实现覆盖）。
3. 核对设置键在 `Settings._data` 与 `getReaderSetting` 作用域下仍生效。
4. 检查 `lib/fork/` 对新版上游 API 的编译错误并适配。
5. 跑 `flutter analyze`、`test/fork`、相关上游测试、构建 APK、共存签名验证。
