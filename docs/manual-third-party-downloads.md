# 手动获取第三方资源 / Manually Obtained Third-Party Resources

OpenRemote 的仓库脚本和运行时代码不会自动下载第三方驱动、安装包、更新包、FFmpeg/编解码器源码或其他远程内容。需要这些内容时，由用户或构建者从官方渠道手动获取，按下面的固定路径放置，并在使用前核对固定 SHA-256 或 git commit。

仓库自检脚本 `scripts/security-check.sh` 会离线检查构建脚本、运行期更新/安装路径、随仓库二进制白名单、本文件中的固定校验值和放置路径。它不访问网络。

标准依赖管理器是例外：开发者或 CI 主动运行 `go mod download`、`dart pub get`、`flutter pub get` 时仍会从语言包仓库拉取依赖；Linux 开发包（如 `libva-dev`、`libdrm-dev`）和运行库（如 `libopus0`）由系统包管理器提供。它们不由本仓库的驱动/FFmpeg 构建脚本或应用运行时自动下载。若需要完全离线构建，请预先准备对应的模块缓存、pub 缓存和系统包。构建工具链（Go、Flutter/Dart SDK、Android NDK、C/C++ 编译器和 Windows 交叉工具链）由开发环境或 CI 的固定版本工具步骤提供，不属于本文件列出的驱动/源码资源。

`.github/workflows/release.yml` 只能由维护者手动触发：输入标签和需要下载的三方 HTTPS 资源网址并勾选确认后，工作流才下载这些资源、记录 SHA-256 清单并开始构建，构建全部成功后才发布 Releases 草稿。该工作流不允许写死远程网址。

## 必须手动获取的资源

| 资源 | 固定版本 / 校验值 | 官方来源 | 放置位置 | 许可 | 行业可信度 |
| --- | --- | --- | --- | --- | --- |
| **VB-CABLE**（Windows 虚拟麦克风） | Pack46；SHA-256 `bc44e8974191a5a2427d6c979e2dab08dbb09925f3f435dfa2f0ba3e45b6eb90` | [VB-Audio](https://vb-audio.com/Cable/)；安装包 `https://download.vb-audio.com/Download_CABLE/VBCABLE_Driver_Pack46.zip` | Windows 应用/服务可执行文件旁：`vb-cable/VBCABLE_Driver_Pack46.zip` | VB-Audio 专有许可（免费使用，再分发受限，以厂商条款为准） | **中高**：Windows 虚拟声卡的常用事实标准之一，直播、播客和远程测试工具广泛采用；闭源，无法独立审计；只从 VB-Audio 官方获取并核对 SHA-256。 |
| **BlackHole 2ch**（macOS 虚拟麦克风） | 0.7.1；SHA-256 `57b540f27a3e29c37e310e01bee0fdfab76733087e47f997ef9dccf851400dcf` | [Existential Audio](https://existential.audio/blackhole/) / [ExistentialAudio/BlackHole](https://github.com/ExistentialAudio/BlackHole) 的 `v0.7.1` 发布 | macOS 应用包资源中的 `BlackHole2ch-0.7.1.pkg`，或 `~/Library/Caches/OpenRemote/VirtualMicrophone/BlackHole2ch-0.7.1.pkg` | GPL-3.0（上游仓库） | **中高**：macOS 上常用的开源虚拟音频驱动，社区和直播/测试场景使用较多；上游项目规模较小，没有独立安全审计，HAL 驱动能访问音频流；只使用官方发布包并核对 SHA-256。 |
| **ViGEmBus**（Windows 虚拟手柄驱动） | 1.22.0 `ViGEmBus_1.22.0_x64_x86_arm64.exe`；SHA-256 `89220a7865076b342892f98865f3499fb7c4cfd673159e89d352c360fd014c6a` | [Nefarius/ViGEmBus v1.22.0](https://github.com/nefarius/ViGEmBus/releases/tag/v1.22.0) | Windows 应用/服务可执行文件旁：`vigembus/ViGEmBus_1.22.0_x64_x86_arm64.exe` | BSD-3-Clause | **高**：Nefarius 官方签名驱动，DS4Windows 等虚拟手柄工具长期广泛使用；该安装包 SHA-256 与 Microsoft winget 收录一致；上游自 2023-11 起归档，缺少后续维护。 |
| **FFmpeg**（Windows/Linux 构建源码） | 8.1.4；SHA-256 `8155bdaf6640bfcec206d543a152832d1737a225eb64edf7d9e4f912f0f04bac` | https://ffmpeg.org/releases/ffmpeg-8.1.4.tar.xz | 构建目录 `<work>/downloads/ffmpeg-8.1.4.tar.xz`；`scripts/ffmpeg-source.py` 也读取 `.build/downloads/ffmpeg-8.1.4.tar.xz` 或命令行传入的路径 | LGPL-2.1-or-later（构建脚本禁用 GPL 和非自由组件；本地补丁见 `scripts/windows-ffmpeg.patch`） | **很高**：行业标准多媒体框架，长期维护、部署范围极大；只从 ffmpeg.org 官方发布获取并核对 SHA-256。 |
| **AMD AMF SDK 头文件**（Windows FFmpeg SDK 构建） | 1.4.36；SHA-256 `ec07ee21b820a73f5bae224e92fd3c492f52732d4885f0637f48189afdd87564` | https://github.com/GPUOpen-LibrariesAndSDKs/AMF/releases/download/v1.4.36/AMF-headers-v1.4.36.tar.gz | 构建目录 `<work>/downloads/AMF-headers-v1.4.36.tar.gz` | MIT | **高**：AMD 官方 GPUOpen SDK 头文件，由厂商维护；压缩包只含接口头文件，不含运行库或二进制。 |
| **FFmpeg nv-codec-headers**（Windows/Linux FFmpeg SDK 构建） | `n11.1.5.3`（`n11.1.5.3` 标签）；commit `43d91706e097565f57b311e567f0219838bcc2f6` | https://github.com/FFmpeg/nv-codec-headers | 构建目录 `<work>/downloads/nvenc/`，必须是该 commit 的干净 git 检出（无改动、无未跟踪/被忽略文件） | MIT | **中高**：FFmpeg 社区维护的 NVENC 接口头文件，是 FFmpeg 构建的常用事实来源；并非 NVIDIA 官方仓库，但只包含接口头文件，不包含 NVIDIA 二进制；固定 commit。 |
| **Intel libvpl**（Windows FFmpeg SDK 构建） | `v2.17.0`；commit `d77f9195cf495b937631607333288fd917ae8939` | https://github.com/intel/libvpl | 构建目录 `<work>/downloads/vpl/`，必须是该 commit 的干净 git 检出（无改动、无未跟踪/被忽略文件） | MIT | **高**：Intel 官方开源的 oneVPL dispatcher，用于把 Quick Sync 调用分发到用户已安装的 Intel 驱动；构建只静态链接 dispatcher，不包含 Intel 驱动二进制。 |
| **Cisco OpenH264**（Linux FFmpeg SDK 构建） | `v2.6.0`；commit `652bdb7719f30b52b08e506645a7322ff1b2cc6f` | https://github.com/cisco/openh264 | 构建目录 `<work>/downloads/openh264/`，必须是该 commit 的干净 git 检出（无改动、无未跟踪/被忽略文件） | BSD-2-Clause | **高**：Cisco 官方开源 H.264 实现，WebRTC 生态采用广泛；只从 Cisco 官方仓库获取。H.264 专利授权和 Cisco 二进制分发条款需自行核实。 |
| **libopus**（Windows 构建静态链接源码） | 1.5.2；官方源码包 SHA-256 `65c1d2f78b9f2fb20082c38cbe47c951ad5839345876e46941612ee87f9a7ce1` | https://opus-codec.org/downloads/ / https://github.com/xiph/opus 的 `v1.5.2` 发布 | 本地源码目录，通过 CMake 变量 `OPENREMOTE_OPUS_SOURCE_DIR` 传入；请先手动核对官方源码包 SHA-256 | BSD-3-Clause | **很高**：Xiph.Org 的 Opus 参考实现（RFC 6716），WebRTC 和实时通信的标准编解码器，长期广泛使用和审计；固定 1.5.2 版本。 |

### 放置与校验说明

- Windows 构建脚本 `scripts/build-linux-ffmpeg.sh` / `scripts/build-windows-ffmpeg.sh` 只读取 `<work>/downloads/` 中的归档和本地 git 检出；归档 SHA-256 不匹配或 git 检出位于错误 commit、存在改动/未跟踪/被忽略文件时会直接失败。
- Linux 的 FFmpeg 源码分发辅助脚本 `scripts/ffmpeg-source.py` 只读取本地归档并校验固定 SHA-256。
- Windows 虚拟麦克风（VB-CABLE）、macOS 虚拟麦克风（BlackHole）和 Windows 虚拟手柄（ViGEmBus）在运行安装程序前会再次核对固定 SHA-256；校验失败不会执行安装程序。
- ViGEmBus、VB-CABLE 和 BlackHole 的安装包不包含在本仓库中，也不由构建脚本或应用自动下载。打包者如果希望随应用包分发，请自行核实对应厂商的再分发条款。

### 已随仓库提供，无需手动下载

以下第三方内容随仓库提交，不走下载流程：

- **MttVDD 25.7.23**：`packages/openremote_native/windows/vdd/` 中的 `MttVDD.inf`、`mttvdd.cat`、`MttVDD.dll`，与上游 `VirtualDisplayDriver-x86.Driver.Only.zip` 逐字节一致，由 SignPath Foundation 签名；各文件 SHA-256 见 `packages/openremote_native/windows/vdd/README.md`。Windows 11 ARM64 无法加载该驱动。
- **ViGEmClient 头文件**：`packages/openremote_native/windows/vigem/ViGEm/`，固定在上游 commit `b66d02d57e32cc8595369c53418b843e958649b4`。
- **NVENC / AMF 接口头文件子集**：`packages/openremote_native/windows/nvenc/`、`packages/openremote_native/windows/amf/`，版本分别为 `n11.1.5.3` 和 `v1.4.36`。
- 其它 Go/Pion 代码和许可证文本见 [`THIRD_PARTY.md`](../THIRD_PARTY.md)。

## 可信度说明

“行业可信度”是维护角度的使用广度和来源透明度评估，不是安全审计结论，也不构成法律意见：

- **很高 / 高**：官方来源、长期维护或广泛部署、有公开源码/可核验发布；仍应核对固定 SHA-256 或 commit。
- **中高**：行业使用广泛，但存在闭源、上游归档停止维护或依赖特定生态等限制；更需要只从官方渠道获取并核对校验值。
- 任何情况下都不要使用第三方网盘、群文件或来源不明的镜像；校验失败时不要绕过检查。

## English summary

OpenRemote does not automatically download the drivers, installers, source archives or source checkouts listed above. Obtain them manually from the official sources, place them at the listed paths and verify the pinned SHA-256 or git commit. `scripts/security-check.sh` verifies this offline. The manual Release workflow accepts an explicit tag and maintainer-supplied HTTPS resource URLs only after confirmation, records their SHA-256 values, and publishes a draft release only after all builds succeed.

Industry trust ratings are an adoption and provenance assessment, not an independent security audit. VB-CABLE is widely used on Windows but proprietary/closed source (medium-high). BlackHole is a widely used open-source macOS audio driver with a small upstream (medium-high). ViGEmBus is an official signed driver adopted by many controller tools and its installer hash matches Microsoft winget, but upstream is archived since November 2023 (high). FFmpeg and Opus are long-standing, widely deployed standards (very high). AMF, libvpl and OpenH264 come from their respective vendors (high). nv-codec-headers is maintained by the FFmpeg community rather than NVIDIA (medium-high).
