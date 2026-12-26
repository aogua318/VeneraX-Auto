# VeneraX Auto 需求与验收

本文件是 fork 需求的唯一权威记录（来源：`../_archive/新功能.md` + 已确认决策）。上游同步或新会话开始时先读本文件。

## 已确认决策

| 决策点 | 结论 |
|---|---|
| 第 6 项“书架” | 使用现有本地收藏夹 `LocalFavoritesManager`（不使用独立 Bookshelf，也不使用网络收藏夹） |
| 第 7 项“当前页设封面” | 阅读器顶部更多菜单新增入口；使用当前页原始图；多图同页取页内第一张；保留现有长按图片“Set as cover” |
| 自动滚动整合 | 复用连续模式现有“自动翻页 → 滚屏”模式（`autoPageTurningMode = scroll`），不新增独立互斥的滚动开关 |
| 自动滚动默认值 | 每屏 `5000ms`；章末默认停止（`stop`）；触摸暂停后默认不自动恢复（`autoScrollResumeAfterTouch = false`） |
| 版本与共存 | `3.1.0+273`；`applicationId = io.github.kyosee.venera.auto`；应用名 `VeneraX Auto`；独立 release keystore；禁用应用内更新检查 |

## 功能状态表

| # | 功能 | 状态 |
|---|---|---|
| 1 | 平滑自动滚动 | 已完成 |
| 2 | 外设按键映射（Android） | 已完成 |
| 3 | 组合翻章 | 已完成 |
| 4 | 下一页行为设置 | 已完成 |
| 5 | 按键调速 | 已完成 |
| 6 | 章末自动切本 | 已完成 |
| 7 | 当前页设置成封面 | 已完成 |
| 8 | 收藏页列表/网格视图切换 | 已完成 |
| 9 | 应用内常驻焦点与手柄确认键 | 已完成 |
| 10 | 按键映射一次性跳 x 页 | 已完成 |
| - | 基础设施（Git 基线/文档/fork 身份/签名/禁用更新检查） | 已完成 |

---

## 1. 平滑自动滚动

**需求**：连续阅读模式下恒速滚动，速度按“每屏毫秒数”设定，支持触摸暂停/恢复、章末停止或续滚、屏幕常亮。

**规则**
- 复用 `autoPageTurningMode = scroll` 与现有 `autoPageTurning` 激活状态；`page` 模式仍为定时翻页。
- 新增设置：
  - `autoScrollMsPerScreen`：int，默认 `5000`；滑块 `1000–60000ms`，数值输入 `100–600000ms`，步进 100ms。
  - `autoScrollOnChapterEnd`：`stop`（默认）/ `nextChapter`。
  - `autoScrollResumeAfterTouch`：bool，默认 `false`。
- 速度：`沿滚动轴视口长度 / 每屏毫秒数`（像素/毫秒），使用现有 `AutoScrollActivity` 逐帧推进与设备像素累积；每帧读取设置，调速即时生效。
- 触摸：`onPointerDown` 立即暂停并取消章末计时；松手后若 `autoScrollResumeAfterTouch` 为 true 则恢复滚动，否则停止自动滚动（取消激活状态，需手动重新开启）。菜单打开/切后台/路由被覆盖仍按现有逻辑暂停。
- 章末：
  - `stop`：滚到当前章最后一页底部即停止，不进入下一章（即使无缝模式已预载下一章）。
  - `nextChapter`：进入下一章继续滚动；若无下一章则按第 6 项切到收藏夹下一本；章节仍在加载或加载失败时不得误切书。
- 屏幕常亮：自动滚动/自动翻页激活期间保持常亮，停止后恢复（复用 `_syncScreenOn`）。
- 底部自动翻页调速条、设置页、设置搜索索引同步改为毫秒/屏语义。

**验收**
- 帧率波动下速度保持恒定（像素/秒 = 视口长度 / 秒每屏）。
- 慢速滚动无明显亚像素抖动。
- 调速后无需重启滚动即可生效。
- 触摸暂停/恢复与三项默认值符合上表。
- 章末 stop 不越章；nextChapter 正常续滚并遵守切本/加载保护。

---

## 2. 外设按键映射（Android）

**需求**：手柄 / DPAD / 键盘 / 媒体键（耳机线控）映射为翻页、翻章、开关自动滚动等阅读动作，支持自定义绑定。

**规则**
- 动作 `InputAction`：`nextPage`、`prevPage`、`nextChapter`、`prevChapter`、`firstPageOrPrevChapter`、`lastPageOrNextChapter`、`toggleAutoScroll`、`increaseScrollSpeed`、`decreaseScrollSpeed`、`back`。
- 设置键 `inputKeyMap`（Map<String,String>，默认 `{}`）：`fl:<LogicalKeyboardKey.keyId>` → 动作名。
  - `null`/未设置 → 使用默认绑定；用户显式清空后的 `{}` 保持为空（不要回退默认，避免无法解绑）。
- 默认绑定：手柄 A→nextPage、B→prevPage、R1→nextPage、L1→prevPage、R2→nextChapter、L2→prevChapter、Y→toggleAutoScroll；媒体播放/暂停→toggleAutoScroll；DPAD 下/右→nextPage、上/左→prevPage。
- Android 原生：
  - 新增 `venera/keys` EventChannel（引用计数共享，多个监听者时不能中途断流）。
  - `MainActivity.dispatchKeyEvent` 拦截并转发 gamepad（`KEYCODE_BUTTON_A..MODE` 或 source 为 gamepad/joystick，含 DPAD、媒体键 `KEYCODE_MEDIA_PLAY_PAUSE..RECORD`）；不拦截 Back/Menu；普通键盘键继续走 Flutter 按键管线。
  - 音量键沿用现有 `enableTurnPageByVolumeKey` 与 `VolumeListener`（不在 `inputKeyMap` 中重复处理）。
- Flutter：
  - `Reader.onKeyEvent` 优先匹配 `inputKeyMap`，再走现有快捷键/方向键；
  - 翻页、调速支持按住连发（KeyRepeat 也要处理），翻章/开关/返回 300ms 节流；
  - 按键捕获弹窗打开时挂起阅读器按键处理，避免同一按键同时触发捕获与阅读器；
  - 映射动作兼容画廊与连续模式。
- `toggleAutoScroll`：连续模式下直接开关平滑滚动（若当前为 `page` 模式则切换为 `scroll` 模式后开启）；画廊模式回退为开关现有定时自动翻页。
- 设置页（仅 Android 显示）：“外设按键映射”页面，按动作列出已绑定按键，点击动作后按任意键捕获，点击标签删除，支持恢复默认。
- 风险：部分蓝牙媒体键可能需 MediaSession 才能收到；先实现 `dispatchKeyEvent`，实机不生效再补充。

**验收**
- 未配置时默认映射可用；自定义捕获/删除/恢复默认可持久化。
- 不触发 Android 焦点导航，不与 Flutter 按键重复触发。
- 普通键盘、DPAD、手柄、媒体键、音量键均有覆盖。

---

## 3. 组合翻章

**需求**：硬件按键新增“首页/上一章”“尾页/下一章”，底部首/尾页按钮采用同一逻辑——不在本章首页（尾页）先回首页（尾页），已在首页（尾页）才切换上一章（下一章）。

**规则**
- `toFirstPageOrPrevChapter()`：`page > 1` → `toPage(1)`；否则进入上一章（无上一章走第 6 项切本）。
- `toLastPageOrNextChapter()`：`page < maxPage` → `toPage(maxPage)`；否则进入下一章（无下一章走第 6 项切本）。
- 底部两个按钮（`Icons.first_page` / `Icons.last_page`）改用上述逻辑，保持 `isReversed` 方向语义：LTR 左=首页/上一章、右=尾页/下一章；RTL 左右互换（与参考实现一致）。
- 硬件映射新增同名动作。
- 兼容：隐藏重复章节、分组章节、无缝连续模式重定位、章节评论尾页、动画进行中防重入。

**验收**
- 非首页点“首页”回第 1 页；首页再点切上一章；无上一章按第 6 项切本。
- 尾页逻辑对称；RTL 方向按钮语义与参考一致。

---

## 4. 下一页行为设置

**需求**：整页跳转（页首对齐，点按/音量键/按键/定时翻页共用同一逻辑）或固定距离滚动（可设 10%–100% 屏高）。

**规则**
- 仅连续模式生效；画廊模式保持按页翻页。
- 新增设置：
  - `continuousNextPageMode`：`page`（默认）/ `distance`；
  - `continuousScrollDistance`：int 百分比，10–100，默认 50，步进 5。
- 整页跳转：相邻页条目跳转，目标页页首对齐；现有 `readerCenterPageOnTurn` 保留为显式可选开关（默认关闭，即页首对齐）。
- 固定距离：按视口长度 × 百分比滚动，动画约 200ms，按滚动轴与 RTL 方向处理；到达滚动边界返回失败供上层章节/切本回退。
- 所有翻页入口统一经 `toNextPage()` / `toPrevPage()` → `turnPage()`：点按、音量键、硬件按键、定时翻页；连续模式方向键也改为走同一逻辑（不再写死 25% 屏高）。
- 无缝模式距离滚动可滚入已加载的下一章；下一章未加载时滚到边界后回退章节切换。

**验收**
- 两种模式在所有入口表现一致；达到边界后行为正确；设置项仅连续模式显示。

---

## 5. 按键调速

**需求**：映射“加快/减慢自动滚动”，每次 ±100ms 即时生效。

**规则**
- `increaseScrollSpeed`：`autoScrollMsPerScreen -= 100`；`decreaseScrollSpeed`：`+= 100`；范围 `[100, 600000]`。
- 写入当前阅读设置作用域并保存；滚动引擎每帧读取，下一帧生效。
- 提示：`Auto scroll: <ms> ms per screen`；若底部调速条打开则刷新显示。

**验收**
- 连续按键按 100ms 步进变化；到边界截断；正在滚动时立即变速且不卡顿；设置持久化。

---

## 6. 章末自动切本

**需求**：翻章、音量键、悬浮按钮、首/末页、自动滚动到章末时，若无上/下一章则自动切换到书架中的上/下一本。

**规则**
- 书架 = 本地收藏夹 `LocalFavoritesManager`：
  - 在 `folderNames`（收藏夹显示顺序）中取包含当前漫画的第一个收藏夹；
  - 在该收藏夹内按 `getFolderComics`（`display_order`）顺序找相邻本；
  - 当前漫画不在本地收藏夹、或已在收藏夹首/尾 → 不切本，提示用户；网络收藏夹不参与。
- 统一入口 `toNextChapterOrComic()` / `toPrevChapterOrComic({toLastPage})`：
  - 仅当 `visibleChapterFrom` 确认无上/下一章时才切本；
  - 章节存在但加载中/跳转失败时绝不切本；
  - 重入锁防止连按跳过多个章节/多本。
- 触发入口：硬件按键翻页/翻章/组合翻章、音量键、悬浮章节箭头、底部首/尾页按钮、点按/边缘滑动翻章、自动滚动到章末（仅 `nextChapter` 续滚模式且无下一章）。
- 定时自动翻页到全书末尾保持原“停止”行为，不触发切本。
- 目标漫画：
  - 本地漫画直接读取本地数据；网络漫画先用 `loadComicInfo` 加载详情，失败提示且留在当前阅读器；
  - 恢复目标漫画历史进度，无历史从第 1 章第 1 页开始；
  - 用路由替换（`toReplacement`）打开，返回时回到进入阅读器前的页面；
  - 加载期间有错误提示。

**验收**
- 各触发点在同一本末章时切到收藏夹相邻本；非末章绝不切本；加载失败不切本。
- 首/尾本边界提示；收藏夹顺序与界面一致；可返回之前页面。

---

## 7. 当前页设置成封面

**需求**：把当前阅读页设为漫画自定义封面。

**规则**
- 阅读器顶部更多菜单新增“当前页设为封面 / Set current page as cover”。
- 取当前页对应图片 provider，使用 `loadOriginal()` 原始图调用 `ComicCoverStore.setBytes(sourceKey, cid, bytes)`。
- 多图同页取当前页第一张；连续模式取当前阅读位置所在页（含无缝多章加载窗口）。
- 成功提示 `Cover updated` 并刷新封面监听；失败提示且不改动原封面。
- 保留现有长按/右键图片菜单 “Set as cover”。

**验收**
- 各阅读模式、本地/网络漫画均能更新封面；封面立即在详情/列表生效；失败路径安全。

---

## 8. 收藏页列表/网格视图切换（第二次修改）

**需求**：收藏页新增网格视图，可切换视图，并且兼容原有排序。

**规则**
- 收藏页顶部（本地收藏与网络收藏夹文件夹页）新增列表/网格切换按钮。
- 复用现有 `brief` 封面网格样式与 `detailed` 列表样式；仅覆盖收藏页，不改变全局 `comicDisplayMode`。
- 设置键 `favoritesViewMode`：`auto`（默认，沿用全局 `comicDisplayMode`）/ `list` / `grid`；切换后持久化。
- 排序、筛选、搜索、多选、菜单、滑动操作、排序页（Reorder）在两种视图下均保持兼容。

**验收**
- 默认行为与旧版一致；点击按钮可在列表与网格间切换并持久化；排序结果与顺序在切换前后一致。

---

## 9. 应用内常驻焦点与手柄确认键（第二次修改）

**需求**：APP 内常驻焦点，方便手柄操作；手柄映射增加确认键。例如手柄控制焦点，A 确认、B 返回。

**已确认决策（上下文区分）**
- 应用界面（非阅读器）：DPAD 移动焦点、手柄 A 确认、B 返回。
- 阅读器保持原有默认映射（A 下一页、B 上一页、DPAD 翻页）；映射页新增 `confirm`（确认）动作供自定义绑定；非阅读器也识别已绑定的确认/返回键。
- 阅读器被弹窗/设置侧栏等路由覆盖时，原生手柄键交给应用焦点处理；按键捕获弹窗期间全局与阅读器均暂停。

**规则**
- `GamepadFocusHost` 挂载于 MaterialApp 根部，监听 `venera/keys` 与 Flutter 键盘管线，仅在非阅读器/非捕获状态处理。
- 焦点为空时首次方向/确认会先聚焦当前路由首个可聚焦控件（常驻焦点，不自动激活）；随后方向移动焦点、确认触发 `ActivateIntent`、返回走 `App.pop`（弹窗/页面逐级返回）。
- 手柄输入时启用传统焦点高亮，触摸按下恢复自动高亮策略。
- 映射页提示应用页面默认操作；`confirm` 可被任意 `fl:<keyId>` 绑定（原生与普通键盘均生效）。
- 方向键重复事件按 80ms 节流；确认/返回忽略重复。

**验收**
- 页面无焦点时按方向/确认可获得可见焦点；A 确认触发聚焦控件；B 返回上一级/关闭弹窗。
- 阅读器内 A/B/DPAD 行为不变；弹窗覆盖阅读器时可由手柄操作；映射页可绑定确认键并持久化。

---

## 10. 按键映射一次性跳 x 页（第三次修改）

**需求**：新增按键映射，一次性跳 x 页，x 可自己设定。

**已确认决策**
- 新增“向前跳页 / 向后跳页”两个映射动作，共享同一个可配置的 x。
- x 默认 `10`，范围 `1–999`；在“外设按键映射”页面输入设置，设置键 `inputJumpPageCount`。
- 目标超出本章时夹到本章首页/尾页，不自动切章。

**规则与验收**
- 映射页动作列表自动包含“Jump forward by pages / Jump backward by pages”，可自由绑定任意 `fl:<keyId>`；按住/连按按 300ms 节流。
- 画廊模式与连续模式均通过 `toPage` 跳转（连续模式按当前章页条目标定）；章节评论尾页视为尾页之后，向前跳不越界，向后跳正常回退。
- 在章节首/尾页继续跳跃保持夹取，不会越章；x 修改后立即生效并持久化。
- 焦点修复（第 9 项 BUG）：新增 `GamepadFocusTraversalPolicy`，方向焦点移动在当前 FocusScope 无候选时可跨嵌套 Navigator/FocusScope 查找同屏可见候选，解决焦点无法进入主界面侧边栏等按钮的问题。

---

## 版本、签名与共存（非功能需求）

- `pubspec.yaml`：`3.1.0+273`；`applicationId = io.github.kyosee.venera.auto`；Manifest 标签 `VeneraX Auto`。
- 独立 release keystore + 本地 `android/key.properties`（不提交），证书指纹必须与官方 APK 不同。
- 修复改包名后启动图标 alias 的 `ComponentName`：manifest alias 实际位于 `io.github.kyosee.venera`（namespace），不能用运行时 `packageName`（applicationId）拼接。
- 禁用应用内更新检查（`about.dart` / 启动检查），避免提示/下载官方包；保留来源归属说明。
- 与官方版同时安装验证：包名不同、签名不同、数据目录独立。

## 明确不做 / 边界

- 不移植旧版 Auto 的“独立书架页 / 漫画合并 / 导入增强”。
- 不改变画廊模式翻页语义（固定距离仅连续模式）。
- 不新增第三方依赖（除非需求必要并说明）。
- 不将 `_archive` 参考文件或任何 APK/keystore 提交进仓库。
