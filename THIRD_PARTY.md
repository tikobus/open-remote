# Third-Party Notices

OpenRemote's original portions use [GPL-3.0-only](LICENSE). The notices below
apply independently to the indicated upstream components, including portions
of mixed files. The command `open-remote licenses` prints the Go and driver
notices without network access.

## Source adaptations, binaries and icons

| Project and credit | Use | License text |
| --- | --- | --- |
| [Pion interceptor](https://github.com/pion/interceptor), The Pion community | Adapted feedback and NTP code in internal/agent/gcc and upstream interfaces | [MIT](internal/agent/gcc/LICENSE) |
| [Virtual Display Driver](https://github.com/VirtualDrivers/Virtual-Display-Driver), Virtual Display (2024) | MttVDD 25.7.23, unmodified Windows driver, catalog and INF. [Provenance](packages/openremote_native/windows/vdd/README.md) | [MIT](packages/openremote_native/windows/vdd/LICENSE.txt) |
| [ViGEmBus](https://github.com/nefarius/ViGEmBus), Nefarius Software Solutions e.U. (2016-2020) | 1.22.0, unmodified signed Windows installer for the virtual controller. [Provenance](packages/openremote_native/windows/vigem/README.md) | [BSD-3-Clause](packages/openremote_native/windows/vigem/LICENSE-ViGEmBus.txt) |
| [ViGEmClient](https://github.com/nefarius/ViGEmClient), Nefarius Software Solutions e.U. and contributors | Unmodified driver interface headers in packages/openremote_native/windows/vigem | [MIT](packages/openremote_native/windows/vigem/LICENSE.txt) |
| [Simple Icons](https://github.com/simple-icons/simple-icons/blob/develop/icons/linux.svg) | Linux path in packages/openremote_ui/lib/src/components/linux_icon.dart | [CC0-1.0](https://creativecommons.org/publicdomain/zero/1.0/). Marks may have separate owners. |

## Frameworks and libraries

- [Go and pinned modules](cmd/open-remote/licenses.txt) include the Go authors,
  Pion WebRTC, interceptor, ICE, TURN, RTP, Coder WebSocket, creack/pty, Google
  UUID and golang.org/x. The list includes indirect and OS-specific requirements.
  Local Pion transport copies under `third_party/` replace the upstream
  `stdnet` interface enumeration with Go's standard `net` package.
- Linux uses the system's X.Org libraries, zlib, libva, libdrm and, in the GUI,
  libpulse. See the platform notices linked above.

## [NVIDIA NVENC API Headers (`FFmpeg/nv-codec-headers`)](https://github.com/FFmpeg/nv-codec-headers)

- **Version**: `n11.1.5.3` (NVENC API 11.1, commit `43d91706e097565f57b311e567f0219838bcc2f6`)
- **License**: MIT License (`packages/openremote_native/windows/nvenc/LICENSE.txt`)
- **Copyright**: `Copyright (c) 2010-2021 NVIDIA Corporation`
- **Source**: https://github.com/FFmpeg/nv-codec-headers (`include/ffnvcodec/nvEncodeAPI.h`)
- **Usage**: Vendored unmodified in `packages/openremote_native/windows/nvenc/nvEncodeAPI.h` for direct runtime calls into the system-installed `nvEncodeAPI64.dll` via `LoadLibraryW` (`packages/openremote_native/windows/remote_nvenc.cpp`).

## AMD Advanced Media Framework (AMF) SDK Headers

- **Version**: `v1.4.36`
- **License**: MIT License (`packages/openremote_native/windows/amf/LICENSE.txt`)
- **Copyright**: `Copyright (c) 2018 Advanced Micro Devices, Inc.`
- **Source**: https://github.com/GPUOpen-LibrariesAndSDKs/AMF (`amf/public/include`)
- **Usage**: Vendored unmodified in `packages/openremote_native/windows/amf/` for direct runtime calls into the driver-installed `amfrt64.dll` (`packages/openremote_native/windows/remote_amd_amf.cpp`, `packages/openremote_native/windows/amf_session.h`).

## FFmpeg (Windows and Linux shared libraries)

- [LGPL-2.1-or-later](deploy/linux/THIRD_PARTY_LICENSES.txt), including the
  FFmpeg-derived patch in scripts/windows-ffmpeg.patch. The Windows and Linux
  build scripts disable GPL and nonfree components. Linux also ships libswscale.
  Source archive generation and distribution steps are in the release checks.

- **Version**: `8.1.4` (built by `scripts/build-windows-ffmpeg.sh` with `scripts/windows-ffmpeg.patch`)
- **License**: GNU Lesser General Public License v2.1 or later (LGPL-2.1-or-later)
- **Source**: https://ffmpeg.org/releases/ffmpeg-8.1.4.tar.xz
- **Usage**: Dynamically linked at runtime via `LoadLibraryExW` (`ffmpeg/avcodec-62.dll` and `ffmpeg/avutil-60.dll`, local changes supplied as a patch) for Intel Quick Sync (`h264_qsv`/`hevc_qsv`) and hardware-encoder fallback (`h264_amf`/`hevc_amf`, `h264_nvenc`/`hevc_nvenc`) on Windows (`packages/openremote_native/windows/remote_ffmpeg.cpp`). Release packages include `ffmpeg/licenses/COPYING.LGPLv2.1`, `ffmpeg/licenses/LICENSE.md`, `ffmpeg/licenses/ffmpeg-changes.patch`, and `ffmpeg/licenses/README.txt` alongside the DLLs so users can replace the LGPL DLLs.

## Intel Video Processing Library (`libvpl`)

- **Version**: `v2.17.0` (commit `d77f9195cf495b937631607333288fd917ae8939`)
- **License**: MIT License
- **Source**: https://github.com/intel/libvpl
- **Usage**: Static dispatcher linked into the Windows LGPL FFmpeg build (`scripts/build-windows-ffmpeg.sh`) to dispatch Intel Quick Sync (`h264_qsv`/`hevc_qsv`) to the user's Intel graphics driver; its license is bundled in `ffmpeg/licenses/libvpl-MIT.txt`.
