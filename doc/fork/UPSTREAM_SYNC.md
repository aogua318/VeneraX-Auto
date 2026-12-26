# 上游同步手册（Upstream Sync）

`VeneraX-master` 以后可能升级到新的上游版本。本 fork 的目标是：上游更新后能快速、可验证地把 7 项自定义功能迁移到新版本。

## 分支与基线约定

- `master`：上游基线镜像（当前为 `upstream-3.0.6` tag，对应上游 `3.0.6+272`）。
- `custom`：fork 开发分支，承载 `AGENTS.md`、`doc/fork/` 与全部自定义功能。
- 每次取新上游版本后，创建新基线（tag `upstream-<version>`），再把 `custom` 的提交 rebase/cherry-pick 到新基线。
- 每个功能独立 commit，禁止把签名文件、APK、本机配置提交进去。

## 获取新上游

1. 如可访问上游 Git 仓库：
   ```bash
   git remote add upstream https://github.com/Kyosee/VeneraX.git   # 只需一次
   git fetch upstream --tags
   ```
   从新 tag/分支创建本地基线提交并打 `upstream-<version>` tag（不修改 `master` 分支历史以外内容）。
2. 如只拿到压缩包/源码目录：
   - 新建临时分支/tag，把新源码提交为 `upstream-<version>`；
   - 保证 `.gitignore` 排除 `build/`、`.dart_tool/`、导入的 `_archive` 等。

## 迁移步骤

1. 建工作分支：`git switch -c sync/<version> upstream-<version>`。
2. 迁入 `custom` 的改动：
   - 推荐：`git rebase --onto upstream-<version> upstream-<old-version> custom` 或逐功能 `git cherry-pick <feature-commit>`；
   - 冲突时优先保留上游新结构，把 fork 逻辑迁回 `lib/fork/`，只保留最小 hook。
3. 对照 `doc/fork/HOOKS.md`：
   - 逐个确认 Hook 符号/调用点是否仍存在；
   - 若上游改名或重构，更新 Hook 并在表内登记新的位置/适配版本；
   - 检查 `Settings._data` 新键、`getReaderSetting` 作用域、搜索索引是否仍生效。
4. 适配 `doc/fork/REQUIREMENTS.md` 中行为的实现，不改用户已确认默认值（除非用户明确要求）。
5. 验证：
   ```bash
   flutter clean          # 如有缓存问题
   flutter pub get
   flutter analyze        # 基线允许既有 info，不允许 error/warning
   flutter test --no-pub test/fork test/...
   flutter build apk --release
   ```
   实机安装，确认与官方版共存、日志无异常、核心功能通过。
6. 更新文档与版本：
   - 更新 `CHANGELOG.md`、必要时更新 `REQUIREMENTS.md`/`HOOKS.md`；
   - 版本号按 `AGENTS.md` 规则（上游变更新基线后，fork 版本在本 fork 版本序列上按规则递增；如需跟随上游主版本需在讨论后决定）；
   - 若触发 GitHub Release，补充 `release-notes/v<versionName>.en.md` 与 `.zh-CN.md`。

## 上游同步时的常见坑

- **阅读器结构变动**：3.0.6 已将有旧版 monolithic `images.dart` 拆成了 `continuous_mode.dart` / `gallery_mode.dart`，以后还可能再变；`HOOKS.md` 中的符号可能失效，必须按新结构重新定位而不是照搬旧行号。
- **自动滚动双轨**：上游本身已有 `autoPageTurningMode = scroll` 与 `AutoScrollActivity`，fork 是在其上演进；若上游重构/新增类似功能，先评估能否收编，避免两套滚动状态冲突。
- **切本目录名**：改 `applicationId` 后要复查 `MainActivity.applyLauncherIcon` 的 alias 组件名（namespace 与 applicationId 可能不同）。
- **CI/发布**：上游 `main.yml` 等工作流/脚本及 `altstore-source*.json` 已从 fork 移除（`.github` 仅保留 Issue 模板）；不要直接恢复上游工作流，需新建 Android-only workflow 并配置签名 Secrets。应用内更新检查已禁用（`ForkConfig.appUpdateCheckEnabled = false`），仓库链接指向 fork（`about.dart` 中 `aogua318/VeneraX-Auto`）。
- **文档位置**：`docs/` 与 `CLAUDE.md` 被 `.gitignore` 忽略，fork 文档放 `AGENTS.md` + `doc/fork/`。
