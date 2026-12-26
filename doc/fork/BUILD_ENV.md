# 构建环境与必需工具（Windows / PowerShell）

本文件记录构建 **VeneraX Auto**（Android APK，后续也适用于桌面端）所需的全部工具、版本与安装/验证命令。`AGENTS.md` 中的环境规则以本文件为准。**遇到需要下载额外工具时先停下告知用户，由用户自行下载**。

## 工具清单

| 工具 | 版本 / 要求 | 用途 | 备注 |
|---|---|---|---|
| Git | 2.x | 版本管理、上游同步 | 每台设备配置用户身份；勿提交密钥 |
| Flutter | **3.44.3**（stable，Dart 3.12.2） | Flutter 构建、测试、分析 | 由 `pubspec.yaml` 与 `local.properties` 约束；不要用 3.47.x |
| JDK | 17（CI）或 21（本机已验证） | Gradle / Kotlin 编译 | `android/app/build.gradle` 使用 Java 17 源码兼容级别 |
| Android SDK Platform | `platforms;android-36` | `compileSdk`（Flutter 3.44.3 默认） | 至少安装 android-36 |
| Android SDK Build-Tools | `build-tools;36.0.0` | apksigner / aapt2 验证 | 其他版本存在即可，但验证命令以 36.0.0 为例 |
| Android SDK Platform-Tools | `platform-tools` | `adb` 安装/日志 | 实机验证需要 |
| Android NDK | **28.0.13004108** | OCR 库、rhttp 原生库编译 | `android/app/build.gradle` 的 `ndkVersion` 固定 |
| Python | 3.x（本机验证 3.13.1） | `native/ocr/build.py` 编译 OCR 库 | Windows 上 Gradle 调用 `python`，需在 PATH 中 |
| Rust | **1.95**（`rust-toolchain.toml` 固定） | OCR（`rustc` 直接调用）与 rhttp（CargoKit/cargo） | **必须安装对应 targets，见下** |
| Gradle | 8.13（wrapper 分发） | Android Gradle 构建 | `android/gradle/wrapper/gradle-wrapper.properties`；首次构建自动下载到 `GRADLE_USER_HOME` |
| Node.js | 20+（可选） | 未来 Android-only CI 或辅助脚本 | 本地构建 APK 不需要；本机已验证 v24 |

### Rust targets（`rust-toolchain.toml` 要求）

- Android 构建必需：`aarch64-linux-android`、`armv7-linux-androideabi`、`x86_64-linux-android`
- macOS（CI/Apple 用，Windows 上安装只为完全匹配配置）：`aarch64-apple-darwin`、`x86_64-apple-darwin`

> 本机最近检查（2026-12-26）：已安装 `1.95-x86_64-pc-windows-msvc`（`rustc 1.95.0`），且 `aarch64-apple-darwin`、`x86_64-apple-darwin`、`aarch64-linux-android`、`armv7-linux-androideabi`、`x86_64-linux-android` 均已安装（本机 `RUSTUP_HOME=E:\huancun\rustup`）。在项目目录内调用 `rustc`/`cargo` 时，`rust-toolchain.toml` 会切换到 1.95；其他设备请先按下方命令显式安装。

## 环境安装（PowerShell / pwsh）

### 1. Flutter 3.44.3

- 下载 **Flutter 3.44.3 stable** 并解压到纯 ASCII、无空格目录（例如 `D:\demoapp\flutter-3.44.3`），把其 `bin` 加入 `PATH`。
- `android/local.properties` 需指向本机路径（不入库，各设备自行生成）：
  ```properties
  sdk.dir=D:\\demoapp\\AndroidSDK\\SDK
  flutter.sdk=D:\\demoapp\\flutter-3.44.3
  ```
- 验证：
  ```powershell
  flutter --version   # 必须显示 Flutter 3.44.3 / Dart 3.12.x
  flutter doctor -v
  ```

### 2. JDK 与 Android SDK

- 安装 JDK 17 或 21，设置 `JAVA_HOME` 并把 `%JAVA_HOME%\bin` 加入 `PATH`。
- 安装 Android SDK（Android Studio 或 cmdline-tools 均可），设置 `ANDROID_HOME`（本机示例 `D:\demoapp\AndroidSDK\SDK`），然后安装组件：
  ```powershell
  sdkmanager "platforms;android-36" "build-tools;36.0.0" "platform-tools" "ndk;28.0.13004108"
  sdkmanager --licenses
  ```
- 验证：
  ```powershell
  java -version
  adb version
  & "$env:ANDROID_HOME\build-tools\36.0.0\apksigner.bat" version
  ```

### 3. Python

- 安装 Python 3.x，并确保 `python` 命令在 PATH 中（Gradle 的 `buildOcr` 任务在 Windows 上执行 `python`）。
- 验证：
  ```powershell
  python --version
  ```

### 4. Rust 1.95 与 targets

```powershell
# 若 rustup 不在 PATH：
$env:Path = "$env:USERPROFILE\.cargo\bin;$env:Path"
rustup --version

# 安装 1.95（minimal 已包含 rustc、cargo、rust-std）
rustup toolchain install 1.95 --profile minimal

# Android 必需 targets
rustup target add --toolchain 1.95 aarch64-linux-android armv7-linux-androideabi x86_64-linux-android

# 完全匹配 rust-toolchain.toml（Windows 上仅安装 std，不参与 Android 链接）
rustup target add --toolchain 1.95 aarch64-apple-darwin x86_64-apple-darwin

# 验证（在项目目录内应读到 1.95）
rustc --version
rustup toolchain list
rustup target list --toolchain 1.95 --installed
```

- 下载慢时可在当前 PowerShell 会话临时切换镜像：
  ```powershell
  $env:RUSTUP_DIST_SERVER = "https://rsproxy.cn"
  $env:RUSTUP_UPDATE_ROOT = "https://rsproxy.cn/rustup"
  ```
- 注意：`rust-toolchain.toml` 会让项目目录内的 `rustc`/`cargo` 使用 1.95；不要靠构建过程自动触发 rustup 下载。

### 5. Gradle 与依赖缓存

- 无需单独安装 Gradle；Flutter/Android 构建会按 `gradle-wrapper.properties` 下载 Gradle **8.13** 分发及 Maven/Android 依赖到 `GRADLE_USER_HOME`（首次需要网络）。
- 国内网络可设置 `PUB_HOSTED_URL` / `FLUTTER_STORAGE_BASE_URL` 镜像（本机已有）；首次 `flutter pub get` 偶发下载失败时重试即可。

### 6. 签名文件（每台设备一致）

- 复制 `android/key.properties.example` 为 `android/key.properties`，并将同一份 release keystore 放到 `android/keystore.jks`（两者均被 `.gitignore` 忽略）。
- 同一把 keystore 要在所有设备和 CI 共用；丢失或更换会导致无法覆盖升级。备份 keystore 与密码到密码管理器。
- 本机已生成一份 keystore 与 `key.properties`（证书 SHA-256 见 `AGENTS.md`），其他设备请从安全备份恢复，不要重新生成不同证书。

## 构建与验证命令

在项目根目录（纯 ASCII 路径，如 `E:\Demo\github\venerax-auto\VeneraX-master`）执行：

```powershell
flutter pub get
flutter analyze
flutter test --no-pub test/settings_navigation_test.dart   # 按需替换/追加测试
flutter build apk --release
```

产物（`android/app/build.gradle` 输出命名）：

- `build/app/outputs/apk/release/VeneraX-3.1.0.apk`（universal）
- `build/app/outputs/apk/release/VeneraX-3.1.0-arm64-v8a.apk`
- `build/app/outputs/apk/release/VeneraX-3.1.0-armeabi-v7a.apk`
- `build/app/outputs/apk/release/VeneraX-3.1.0-x86_64.apk`

安装与校验：

```powershell
# 安装到设备（按设备架构选包；与官方 io.github.kyosee.venera 可共存）
adb install -r build\app\outputs\apk\release\VeneraX-3.1.0-arm64-v8a.apk

# 校验包名/版本
& "$env:ANDROID_HOME\build-tools\36.0.0\aapt.exe" dump badging build\app\outputs\apk\release\VeneraX-3.1.0-arm64-v8a.apk | Select-Object -First 3

# 校验签名证书（应与官方 APK 不同）
& "$env:ANDROID_HOME\build-tools\36.0.0\apksigner.bat" verify --print-certs build\app\outputs\apk\release\VeneraX-3.1.0-arm64-v8a.apk
```

## 常见问题

- **构建卡在 rustup 下载**：说明 Rust 1.95/targets 尚未安装，按第 4 节先安装。
- **移动/重命名项目目录后构建异常**：清理 `.dart_tool/`、`build/`、`android/.gradle/`、`android/app/.cxx/`，重新 `flutter pub get`。
- **路径含中文/空格**：Flutter AOT 可能报 `app.dill` 读取失败；使用纯 ASCII、无空格路径。
- **不要自动下载工具链**：缺少 Rust/NDK/SDK 等工具时，停下并让用户自行下载安装。
- **CI**：本 fork 已清理上游 GitHub Actions 工作流/脚本及 `altstore-source*.json`，当前 Actions 保持禁用、发布采用本地构建 + GitHub Releases 手动上传。如以后新增 Android-only CI：使用 Flutter 3.44.3、Java 17，并通过 Secrets 注入 `ANDROID_KEYSTORE_BASE64`、`ANDROID_KEYSTORE_PASSWORD`、`ANDROID_KEY_ALIAS`、`ANDROID_KEY_PASSWORD`；不要直接照搬上游的签名连续性校验与全平台资产要求（详见 `UPSTREAM_SYNC.md`）。
