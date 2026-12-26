# Fork 变更记录

只记录里程碑与版本摘要；逐次代码细节以 Git 提交历史为准。每次版本变更同步更新本文件。

## 待发布 — 3.1.0+273（基于上游 3.0.6+272）

### 基础设施（进行中）
- 从 `E:/Demo/github/VeneraX new/VeneraX-master` 迁移到纯 ASCII 路径 `E:/Demo/github/venerax-auto/VeneraX-master`。
- 初始化本地 Git 仓库：`master` 基线提交并打 tag `upstream-3.0.6`，开发在 `custom` 分支。
- 基线验证：Flutter 3.44.3 `flutter pub get` 成功；`flutter analyze` 0 error / 0 warning / 216 条既有 info（仅 lint）。
- 新增 `AGENTS.md`、`doc/fork/{REQUIREMENTS,HOOKS,CHANGELOG,UPSTREAM_SYNC}.md`。
- `.gitignore` 增加 fork 防误提交规则（APK/AAB/JKS/keystore/env/本机文件）。

### 待实现功能
- [ ] 平滑自动滚动（毫秒/屏、触摸暂停恢复、章末停止/续滚、屏幕常亮）
- [ ] 外设按键映射（Android 手柄/DPAD/键盘/媒体键，自定义绑定）
- [ ] 组合翻章（首页/上一章、尾页/下一章；底部首/尾页按钮同逻辑）
- [ ] 下一页行为设置（整页跳转 / 固定距离 10%–100%）
- [ ] 按键调速（±100ms 即时生效）
- [ ] 章末自动切本（收藏夹相邻本；无上/下一章时）
- [ ] 当前页设置成封面（阅读器更多菜单新增）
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
