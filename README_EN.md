<div align="center">
  <img src="assets/new_logo.png" width="180" alt="VeneraX Auto" />
  <h1>VeneraX Auto</h1>

[![Flutter](https://img.shields.io/badge/flutter-3.44.3-blue)](https://flutter.dev/)
[![License: GPLv3](https://img.shields.io/badge/license-GPLv3-blue.svg)](LICENSE)
[![Release](https://img.shields.io/github/v/release/aogua318/VeneraX-Auto)](https://github.com/aogua318/VeneraX-Auto/releases)

  <p><a href="README.md">中文</a> | English</p>
</div>

VeneraX Auto is an unofficial modified version of [Kyosee/VeneraX](https://github.com/Kyosee/VeneraX) (which is based on [venera-app/venera](https://github.com/venera-app/venera)). It adds a set of Android reading enhancements on top of VeneraX 3.0.6. **This repository is not the official VeneraX release** and is not affiliated with the upstream maintainers. It uses its own package ID and signing key, so it can be installed alongside official VeneraX.

> [!CAUTION]
> **Download source:** the only release channel for this fork is [Releases](https://github.com/aogua318/VeneraX-Auto/releases). Do not download from unknown sources. The app bundles no comic sources.

**Current version:** `3.1.0+273` (based on VeneraX `3.0.6+272`)

**[Download](#download--installation) · [Features added over upstream](#features-added-over-upstream-venerax-306) · [Usage](#usage) · [Building](#building) · [Feedback](#feedback--contributing) · [Changelog](doc/fork/CHANGELOG.md)**

> [!IMPORTANT]
> Read the User Agreement & Disclaimer inside the app and the [upstream disclaimer](#venerax-user-agreement-and-disclaimer) preserved at the end of this file before use. This project is licensed under GNU GPLv3; see [LICENSE](LICENSE).

## Download & Installation

**[Latest release](https://github.com/aogua318/VeneraX-Auto/releases/latest)** · [All releases](https://github.com/aogua318/VeneraX-Auto/releases)

This repository currently ships **Android APKs** (other platform sources remain, but are not built/verified as fork releases here):

| Package | Device |
|---|---|
| `VeneraX-3.1.0-arm64-v8a.apk` | Most modern Android phones/tablets (recommended) |
| `VeneraX-3.1.0-armeabi-v7a.apk` | Older 32-bit devices |
| `VeneraX-3.1.0-x86_64.apk` | Android emulators / x86_64 devices |
| `VeneraX-3.1.0.apk` | Universal APK (all ABIs, larger) |

- **App identity:** name `VeneraX Auto`, package `io.github.kyosee.venera.auto`, independent signing certificate.
- **Coexistence:** installs alongside official VeneraX (`io.github.kyosee.venera`) with separate app data.
- **Old Auto builds:** if a previous VeneraX Auto build with a different signing key is installed, uninstall it first (this clears app data; export a backup first).
- **In-app updates are disabled:** this fork does not check for or download upstream updates. Get new versions from this repository's Releases.
- No comic sources are bundled; online reading requires compatible source scripts configured by the user.

## Features added over upstream VeneraX 3.0.6

### Reading
- [x] **Smooth auto scroll**: constant-speed scrolling in continuous modes, configured as milliseconds per screen (default `5000ms`, range `100–600000ms`), with touch pause/resume option, stop-or-continue at chapter end, and keep-screen-on while reading.
- [x] **Next-page behavior**: in continuous modes, choose full-page jump (page-head aligned) or fixed-distance scroll (10%–100% of screen height); tap, volume keys, hardware keys and timed page turning share the same logic.
- [x] **Combined chapter navigation**: bottom first/last page buttons and hardware actions share one rule — return to the chapter's first/last page first, and switch to the previous/next chapter only when already there.
- [x] **Auto-switch book at book end**: when turning chapters, using volume keys, floating arrows, first/last buttons, or auto-scrolling at the last chapter, switch to the neighboring comic in local favorites if there is no previous/next chapter; loading/failed chapters never trigger a wrong switch.
- [x] **Key-based speed control**: map speed-up / slow-down auto-scroll actions to hardware keys, changing speed by ±100ms immediately.
- [x] **Set current page as cover**: new item in the reader's top overflow menu using the current page's original image (first image on multi-image pages); the long-press image menu entry is preserved.
- [x] **Unified arrow-key turning**: continuous-mode arrow keys now use the same page-turn logic as tap/volume keys.

### Input devices & gamepad (Android)
- [x] **Hardware key mapping**: map gamepad, DPAD, keyboard and media keys (headset inline controls) to page turn, chapter turn, combined navigation, toggle auto-scroll, speed up/down, back and more; custom bindings, removal and reset-to-default are supported, with default bindings for gamepad/DPAD/media keys.
- [x] **Jump N pages**: new forward/backward jump actions sharing `inputJumpPageCount` (default 10, range 1–999, clamped within the chapter).
- [x] **In-app persistent focus & gamepad confirm**: outside the reader, DPAD moves focus, A confirms and B goes back; inside the reader the original behavior is kept; mapping adds a `confirm` action.

### Interface
- [x] **Favorites view toggle**: independent list/grid view switch on the favorites page (`favoritesViewMode`), compatible with existing sorting, filtering and search.

### Fixes
- Fixed directional focus entering sidebar buttons across nested FocusScopes (`GamepadFocusTraversalPolicy`).
- Android `MainActivity` no longer depends on `file_selector_android`'s internal `FileUtils`; it uses a local document-path resolver, avoiding compile/R8 issues after plugin updates.

> All other upstream 3.0.6 features (seamless continuous chapters, adaptive reading, AI translation, WebDAV sync, follow updates, local comics/PDF, reading statistics, e-ink, desktop widgets, etc.) are retained; see the [upstream README](https://github.com/Kyosee/VeneraX/blob/master/README.md) and `CHANGELOG.md`.

## Usage

Detailed rules and defaults for the added features are in [`doc/fork/REQUIREMENTS.md`](doc/fork/REQUIREMENTS.md) (Chinese). Main entry points:

- **Auto scroll / next-page behavior**: Reader settings → "Auto turning & preload": set auto turning mode to "Scroll" to configure ms per screen, chapter-end behavior and resume-after-touch; continuous modes offer the "Next page behavior" choice.
- **Hardware key mapping (Android)**: Reader settings → "Hardware Key Mapping"; tap an action and press any key to bind, tap a chip to remove, use the top-right action to reset.
- **First/last page & combined navigation**: bottom first/last buttons (following reading direction) and mapped hardware actions; floating arrows/volume keys switch to the neighboring favorite comic when no chapter remains.
- **Set current page as cover**: Reader top overflow menu → "Set current page as cover".
- **Favorites view toggle**: view-switch button on the favorites page.
- **Gamepad/DPAD focus**: use directional keys to move focus and confirm/back keys outside the reader.

Upstream guides:

- [Upstream guide (Chinese)](doc/guide.zh.md) / [English](doc/guide.en.md)
- [Translation model sources & licenses](doc/model-notices.en.md)

## Building

Full build environment, tool versions (Flutter 3.44.3, JDK, Android SDK/NDK, Python, Rust 1.95 with targets, Gradle) and PowerShell setup commands are documented in **[`doc/fork/BUILD_ENV.md`](doc/fork/BUILD_ENV.md)**.

Quick steps (Android):

```bash
flutter pub get
flutter analyze
flutter build apk --release
```

- Required signing setup: copy `android/key.properties.example` to `android/key.properties` and provide your own release keystore (never commit it).
- Outputs are written to `build/app/outputs/apk/release/VeneraX-<version>-<abi>.apk`.
- Upstream multi-platform CI workflows/scripts and `altstore-source*.json` have been removed from this fork (only Issue templates remain under `.github`). GitHub Actions stays disabled; APKs are built locally and uploaded manually to GitHub Releases. If CI is needed later, add a new Android-only workflow with signing secrets (see `doc/fork/BUILD_ENV.md` / `doc/fork/UPSTREAM_SYNC.md`).

## Feedback & Contributing

- Report fork bugs and feature requests via this repository's [Issues](https://github.com/aogua318/VeneraX-Auto/issues) (use the provided templates; do not include accounts, cookies, tokens, keys or private site details).
- Code improvements are welcome via [Pull requests](https://github.com/aogua318/VeneraX-Auto/pulls).
- For upstream-only features, check the [upstream VeneraX issue tracker](https://github.com/Kyosee/VeneraX/issues); this repository maintains fork changes and Android release builds only.

## License

This project is a modified version of VeneraX / Venera and is licensed under the **GNU General Public License v3.0**; see [LICENSE](LICENSE) for copyright, license and warranty notices. When redistributing modified builds, keep the upstream attribution and disclaimer and follow GPLv3.

## User Agreement & Disclaimer

> The following is the upstream VeneraX User Agreement and Disclaimer, preserved verbatim (it matches the agreement shown in the app). This fork is an unofficial modified build that adds local features and disables in-app update checks.

### VeneraX User Agreement and Disclaimer

Agreement version: 1 · Updated: 2026-11-10

<details open>
<summary><b>Read the full agreement</b></summary>

**Important Information Before Reading**

In this Notice, “the Software” means VeneraX; “the Project” means the open-source project that releases the Software; “the Maintainers” means the individuals or organizations that actually maintain or release the relevant version of the Project; and “Users” means individuals or organizations that install or use the Software. Contributing code, documentation or other work does not, by itself, make a contributor responsible for the entire Project, the actions of other parties or third-party services.

This Notice provides information about the Software’s features, risks associated with third-party services and related data processing. It does not replace applicable law or the GNU GPLv3 in the repository’s LICENSE file. The rights to run, copy, modify and distribute the Software that Users have under applicable law and the license are not subject to additional restrictions under this Notice. Acknowledging this Notice does not replace any separate consent to personal information processing that is required by law, nor does it exclude or limit any rights or liabilities that the law prohibits from being excluded or limited.

**1. Nature and Purpose of the Software and the Project**

1. The Software is a content-reading tool that runs locally on Users’ devices and can be configured by Users. It provides technical features such as network access, content parsing, reading layouts and local data management. To the extent permitted by applicable law, the Software is provided as is; warranties and limitations of liability are governed by Section 6 of this Notice, the GNU GPLv3 and applicable law.
2. By default, the Software released by the Project does not include third-party comic content, comic source extensions, source repository URLs or content source lists. The Maintainers do not operate, host or distribute third-party comic content to the public through the Software. Technical compatibility with a third-party resource does not constitute a recommendation, certification or endorsement of that resource by the Project. For third-party services such as optional translation, update checks and model downloads, see Section 4.
3. The Project is currently maintained on a non-profit basis, and AI-assisted tools are used during development and maintenance. The Maintainers have not authorized any third party to act officially on behalf of the Project in paid distribution, sales, installation services, traffic promotion or paid communities; authorization or endorsement by the Project must not be fabricated. This description of the Project does not restrict lawful uses or paid distribution permitted by the GNU GPLv3. The Maintainers may adjust, suspend or discontinue further development, maintenance and releases according to actual circumstances, without committing to ongoing updates or a fixed support period. The exceptions for applicable law and valid written undertakings described in Section 6 of this Notice continue to apply.

**2. Extensions and User Conduct**

1. The Software’s online reading features are implemented through a compatible JavaScript extension API. Users may create, edit or import third-party extension scripts and decide whether to load extensions and which extensions to use. Users should verify the source, features and suitability of extensions and are responsible for their own configuration, authorization and use. Untrusted scripts may make unexpected network requests or access related data. The Project provides no warranty as to the security, legality, accuracy or continued availability of third-party extensions imported by Users. For limitations of liability and their exceptions, see Section 6.
2. When Users access third-party websites through extensions, the relevant network requests are sent from Users’ devices to the target services according to the extension and network configuration. The Software provides local parsing, layout and display capabilities; this does not mean that the Project hosts, publicly disseminates or redistributes third-party content. Search results, chapter loading and image availability depend on the relevant services and extension implementations. Access conditions and availability of third-party services are managed by their providers, while rights in content and the scope of authorization depend on lawful authorization from the actual rights holders. Statements made by third-party websites or extensions do not, by themselves, establish that they hold the relevant rights.
3. Users must comply with the laws and regulations of their jurisdiction, network security requirements, and the terms of service and copyright rules of the relevant websites. Users must not use the Software for unlawful or prohibited activities such as infringing intellectual property rights, obtaining data without authorization, distributing illegal content or malware, or interfering with or disrupting network services, and must not harm the lawful rights and interests of any company or individual.

**3. Third-Party Platforms and Communities**

1. Extension-sharing platforms, websites, forums and discussion groups established or maintained by independent third parties are operated by those third parties. The Project does not participate in their creation, publication, operation or maintenance. Technical compatibility or a reference to a name does not, by itself, create an agency, partnership, affiliation or endorsement relationship. The Project does not provide content review, certification or quality assurance services for those platforms, extensions or services. Their content, operating arrangements and service commitments are managed by their respective providers; responsibility for them is not transferred to the Maintainers merely because Users access them through the Software.
2. The Project does not currently establish or operate any official user community or discussion group. The Project’s identity and release information are determined by the repositories and release channels publicly identified by the Project. Third-party communities, accounts or paid services do not acquire authorization merely by using the Project’s name. Without actual authorization, no party may advertise, promote or publish in an official capacity on behalf of the Project or claim approval by the Maintainers.

**4. Privacy, Permissions and Data**

1. The Software runs as a client on Users’ devices, where local reading and management data is stored. Network features send requests to the corresponding target services for their stated purposes. The Project does not operate content or synchronization servers for collecting Users’ reading data, does not automatically upload reading content, installed comic source lists or browsing history to the Maintainers, and does not integrate analytics, crash analysis or telemetry components. Issues, logs and other feedback voluntarily submitted by Users are processed by the relevant platforms and actual recipients under applicable law and their respective rules. Passwords, tokens and unnecessary private information should be removed before submission. This section describes the behavior of versions released by the Project and provides no assurance about data processing by third-party modified versions or scripts imported by Users.
2. The Software’s own network and file access supports features such as online reading, backup import and export, WebDAV synchronization, update checks, translation and model downloads. Online content requests are sent to the configured comic sources or target services, while updates and model downloads access the corresponding release or download services. Recipients may receive the IP address needed to establish a connection, request contents, and account credentials or cookies required by the service. Request routing is also affected by system network and proxy settings. WebDAV transfers the selected data to the server configured by Users; providing this feature does not give the Maintainers administrative privileges or data access rights on that server. Other access performed by third-party extensions or scripts should be verified separately.
3. Translation is optional and is not automatically enabled in the initial configuration. Users may choose a translation service or custom script and decide whether to enable it. Once enabled, recognized text is sent to the selected translation service. Model-based translation may also send prompts and necessary context, while the destinations and scope of data sent by custom scripts depend on their implementation. These requests originate from Users’ devices according to the selected service and network configuration; the Project does not provide a relay service for translation requests. Users should check the recipient, the content sent, billing and data processing rules, and may stop further use. Stopping use does not automatically delete data already sent to third parties. Rights such as deletion should be exercised under applicable law and through the relevant service’s procedures.
4. Notifications provide alerts for completed downloads, background tasks and similar events; availability and authorization methods vary by operating system. File access is used as needed for imports, exports and local content operations. Users may decline optional permissions, which may limit the related features while leaving basic features unrelated to those permissions unaffected. WebDAV synchronization and translation are configured and enabled separately by Users. Acknowledging this Notice does not replace system authorization or a choice to use a particular feature. Where the law requires separate notice, consent or other data processing obligations, the responsible processing party must fulfill those requirements under applicable law.
5. Importing, restoring or synchronizing data may overwrite or change data on the local device or the selected server. Users should check the destination, transfer direction and on-screen instructions, and keep necessary backups. An application data backup is not a backup of downloaded images. Depending on the backup method and selected scope, files may contain favorites, history, comic sources, application settings, cookies, login information and service configurations. Some service keys may be stored or synchronized in plain text as part of the configuration. Comic images should be handled separately through the relevant export or synchronization features. Users should safeguard backups and server credentials and avoid publicly sharing files containing private information.
6. Disabling synchronization or removing a server configuration does not automatically delete copies previously uploaded to a third-party server. Users who need to delete remote data should use the management methods provided by the relevant service. Uninstalling the Software or clearing local data may cause unbacked-up content to be lost. Before doing so, Users should confirm that data to be retained has been properly backed up.

**5. Intellectual Property and Feedback**

1. The Project respects intellectual property rights. Rights holders who believe that code or files directly contained in this repository infringe their lawful rights and interests may use the feedback channels publicly identified by the Project to provide the location of the relevant files, a specific explanation of the issue and reasonably necessary evidence of their rights. The handling of a notice depends on the materials provided, the Project’s actual scope of control and applicable law. It does not constitute a determination of ownership or a guarantee of a particular outcome. Before submitting sensitive materials such as proof of identity, an appropriate non-public submission method should be confirmed; such materials should not be posted directly in public issues or comments.
2. The Project has no authority to directly delete, modify or manage content, extensions or services controlled by independent third parties that the Project does not host or manage. Requests for action concerning them should be directed to the actual host, publisher or other relevant party. The Software’s ability to access, parse or display third-party resources does not, by itself, make the Maintainers responsible for their content, operation or services. Specific responsibilities are determined by the actual conduct of the relevant parties and applicable law.
3. Third-party website content, account issues, extension configuration and the availability of particular works are outside the Project’s routine technical support scope. The Maintainers do not determine copyright ownership of third-party content. Software defects and rights notices concerning code or files in this repository may be reported through the channels publicly identified by the Project. Providing feedback channels does not constitute a commitment to offer free support for every issue, guarantee a resolution or provide a fix within a fixed period. The exceptions for applicable law and valid written undertakings described in Section 6 continue to apply.

**6. Quality Information and Limitations of Liability**

1. To the extent permitted by applicable law, unless the relevant responsible party has made a valid written undertaking or agreement to the contrary, the Software is provided “as is” under Section 15 of the GNU GPLv3, without express or implied warranties, including warranties of merchantability or fitness for a particular purpose. To the extent permitted by Section 16 of the GNU GPLv3 and applicable law, except as required by law or otherwise agreed in a valid written agreement by the relevant parties, copyright holders and parties that modify or distribute the Software under the license are not liable to Users for damages arising from the use of or inability to use the Software. These include general, special, incidental or consequential damages, as well as losses caused by loss of data, inaccurate data or failure to operate with other software. Neither this provision nor any other limitation of liability in this Notice excludes or limits liabilities or statutory rights of Users that the law prohibits from being excluded or limited. Where Chinese law applies, these include liability for personal injury to the other party and liability for property damage to the other party caused intentionally or through gross negligence.
2. Subject to the limitations of liability and exceptions in the preceding paragraph, the Maintainers do not guarantee that the Software will always be accurate, secure, complete or free of defects, that it will operate without interruption or data loss, or that it will meet any particular purpose. Nor do they guarantee continued compatibility with third-party websites, extensions, models or services. The Project makes no warranty concerning the continued availability, charging rules or performance of commitments of third-party services. Users should assess the risks of use in light of their own needs and keep necessary backups in accordance with the instructions for the relevant features.

**7. Open-Source License, Modified Versions and Distribution**

1. The Project is a modified version of Venera, independently developed and released by the Project’s Maintainers. Derivation does not, by itself, create an agency, partnership or endorsement relationship between VeneraX and the upstream project or its maintainers, nor does it automatically make either party responsible for the other’s modifications, releases or operations. The same principle applies to versions derived from VeneraX. Actual authorization is determined by the applicable license and any other valid authorization.
2. Modifications, builds or distribution carried out by third parties using the Project’s source code, including forks, private builds and independently signed installation packages, are not automatically releases or maintenance activities of the Project. The Project’s Maintainers do not provide routine review, technical support or quality warranties for third-party versions. Responsibility for modifications, bundled content and service commitments added by third parties does not automatically transfer to the Project’s Maintainers because the Project’s source code is used. The relevant limitations of liability and their exceptions are governed by Section 6.
3. When releasing modified versions, the applicable copyright, license and no-warranty notices must be retained in accordance with the GNU GPLv3, prominent notices of modifications and relevant dates must be provided, and the corresponding source code provision obligations must be fulfilled. External branding and promotion must not mislead Users into believing that the version is an official release of the Project. Approval or endorsement by the Project must not be claimed without actual authorization. Use of the name and Project identifiers must comply with applicable law and lawful requirements permitted by the license. This Notice does not thereby add distribution restrictions beyond those permitted by the license.
4. This repository’s Release page is the channel through which the Project publishes its own builds. Official default installation packages do not include comic source extensions, source repository URLs or content source lists. Third-party modified builds that include such configurations do not become official releases merely by using the same name or icon. When obtaining installation packages through other channels, the actual publisher and any modifications should be checked. Redistributing an original package does not confer official agency, partnership or endorsement status or create an additional quality warranty. Distribution permissions and limitations of liability are governed by the GNU GPLv3 and Section 6 of this Notice, respectively.
5. The Software is licensed under the GNU GPLv3 contained in the LICENSE file at the repository root. The rights to run, copy, modify and distribute the Software that Users have under applicable law and the license, including paid distribution permitted by the license, are not subject to additional restrictions under this Notice. Modification or distribution of the Software requires compliance with the corresponding license obligations and applicable law. Running the Software is not conditional on accepting additional restrictions on use or waiving statutory rights.

**8. Public Information About the Project and Changes to This Notice**

1. The Project is developed with limited maintenance resources and discourages large-scale publicity, marketing or traffic promotion on public platforms. Posting promotional material on unrelated platforms, in comment sections or in communities should be avoided. This communication preference is not an additional license condition for running, copying, modifying or distributing the Software and does not restrict lawful, truthful descriptions, reasonable commentary or distribution permitted by the GNU GPLv3. No party may fabricate Project authorization, a commercial partnership or endorsement by the Maintainers, impersonate an official representative to provide paid services, or mislead Users.
2. This Notice does not modify or restrict the rights granted by the GNU GPLv3. If it conflicts with the license, the applicable license prevails. Where statutory rights, liabilities or obligations cannot be excluded or limited by agreement, the mandatory provisions of applicable law prevail.
3. Selecting “Agree and continue” indicates that Users have read and agree to the legally valid and applicable terms of this Notice and acknowledge awareness of its risk notices and limitations of liability. This acknowledgment does not replace any separate consent to personal information processing that is required by law, nor does it exclude or limit any rights or liabilities that the law prohibits from being excluded or limited. The Maintainers may revise this Notice according to the version and actual circumstances and publish the changes. Where changes to data processing actually carried out by the Maintainers legally require separate notice or consent, the relevant procedures must be followed under applicable law. Merely publishing a new version of this Notice does not automatically make new authorizations or additional restrictions effective for Users, nor does it retroactively change rights already acquired under the GNU GPLv3. The Maintainers do not guarantee advance notice of changes to third-party services, extensions or user configurations.

</details>


## Acknowledgements

- [VeneraX](https://github.com/Kyosee/VeneraX): the upstream project this fork is based on. Thanks to its maintainers and contributors.
- [Venera](https://github.com/venera-app/venera): the upstream project of VeneraX. Thanks to its developers and contributors.
- [EhTagTranslation](https://github.com/EhTagTranslation/Database): Chinese translations of comic tags.
- Thanks to everyone who reports issues, tests, or contributes to upstream and this fork.
