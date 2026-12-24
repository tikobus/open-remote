#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-only
# OpenRemote original portions only. Copyright (c) 2026 pepedd864.
# See LICENSE and NOTICE (GPLv3 section 7(b) attribution). No warranty.
# Third-party materials retain their own licenses. See THIRD_PARTY.md.

# Fast, offline safety check: OpenRemote must not download third-party
# drivers, installers, source archives or other content at build time or
# runtime. The only exception is the manual Release workflow, which may fetch
# HTTPS URLs explicitly supplied and confirmed by the maintainer; that workflow
# is checked separately below. It reads local files only and never uses the
# network.
set -euo pipefail

root=$(cd "$(dirname "$0")/.." && pwd)
cd "$root"

failures=0
fail() {
  printf 'security-check: FAIL: %s\n' "$*" >&2
  failures=$((failures + 1))
}
ok() {
  printf 'security-check: ok: %s\n' "$*"
}

hash_file() {
  if command -v sha256sum >/dev/null 2>&1; then
    sha256sum "$1" | awk '{print $1}'
  else
    shasum -a 256 "$1" | awk '{print $1}'
  fi
}

check_sha256() {
  local file=$1 expected=$2 actual
  if [ ! -f "$file" ]; then
    fail "missing expected file: $file"
    return
  fi
  actual=$(hash_file "$file")
  if [ "$actual" != "$expected" ]; then
    fail "SHA-256 mismatch for $file"
  fi
}

# Commands and APIs that fetch remote content in build/config scripts.
build_pattern='(^|[^[:alnum:]_])(curl|wget)([[:space:]]|$)|git[^#]*[[:space:]](clone|fetch|pull)([[:space:]]|$)|git[[:space:]]+submodule[[:space:]]+update|Invoke-WebRequest|Start-BitsTransfer|URLDownloadToFile|URLDownloadToCacheFile|URLSession|downloadTask|DownloadFile|DownloadString|DownloadData|(urlopen|urlretrieve|urllib\.request|requests\.(get|post)|httpx\.|aiohttp|socket\.socket)|^[[:space:]]*(import|from)[[:space:]]+(urllib|requests|httpx|aiohttp|http\.client)|FetchContent_Populate|FetchContent_Declare\([^)]*(URL|GIT_REPOSITORY|SVN_REPOSITORY|HG_REPOSITORY)|file\([[:space:]]*DOWNLOAD|ExternalProject_Add|CPMAddPackage|\.package\([[:space:]]*url:|:git[[:space:]]*=>|:http[[:space:]]*=>|^[[:space:]]*(git|url):|go[[:space:]]+get|pip3?[[:space:]]+install|npm[[:space:]]+(install|ci)|yarn[[:space:]]+add|pnpm[[:space:]]+add|cargo[[:space:]]+(install|fetch)|gem[[:space:]]+install'

scan_build_files() {
  find scripts packages/openremote_native -type f \
    ! -path 'scripts/security-check.sh' ! -path './scripts/security-check.sh' \
    \( -name '*.sh' -o -name '*.py' -o -name 'CMakeLists.txt' -o -name '*.cmake' -o -name '*.podspec' -o -name 'Package.swift' -o -name 'pubspec.yaml' -o -name '*.ps1' -o -name '*.rb' \) \
    -exec grep -HnE -- "$build_pattern" {} + 2>/dev/null || true
}

hits=$(scan_build_files)
if [ -n "$hits" ]; then
  fail "automatic download command or remote dependency in build/config files"
  printf '%s\n' "$hits" >&2
else
  ok "build scripts and native build config use local inputs only"
fi

# Workflows and container setup may only use the known local health check and
# dependency-manager steps; anything else that fetches content is rejected.
# The manual Release workflow is checked separately below.
workflow_pattern="${build_pattern}|https?://"
release_workflow=.github/workflows/release.yml
extra_hits=''
for file in .github/workflows/*.yml Dockerfile; do
  [ -f "$file" ] || continue
  [ "$file" = "$release_workflow" ] && continue
  file_hits=$(grep -HnE -- "$workflow_pattern" "$file" 2>/dev/null | grep -vE '127\.0\.0\.1:18080/healthz|curl -fsS --retry 6 --retry-connrefused --retry-delay 1 --max-time 3 \\$|go mod download|apk add --no-cache ca-certificates' || true)
  if [ -n "$file_hits" ]; then
    extra_hits="${extra_hits}${file_hits}
"
  fi
done
if [ -n "$extra_hits" ]; then
  fail "unexpected download command in workflow or Dockerfile"
  printf '%s\n' "$extra_hits" >&2
else
  ok "workflows and Dockerfile only fetch standard build dependencies or check localhost"
fi

# The manual Release workflow is the only permitted download path. It must be
# dispatch-only, require explicit confirmation, accept URLs from the dispatcher,
# fetch only HTTPS, and publish only after builds succeed.
if [ ! -f "$release_workflow" ]; then
  fail "missing $release_workflow"
else
  release_failed=0
  for needle in \
    'workflow_dispatch:' \
    'confirm:' \
    'third_party_urls:' \
    'if: ${{ inputs.confirm != true }}' \
    "--proto '=https'" \
    "--proto-redir '=https'" \
    'actions/checkout@d23441a48e516b6c34aea4fa41551a30e30af803' \
    'actions/setup-go@924ae3a1cded613372ab5595356fb5720e22ba16' \
    'persist-credentials: false' \
    'cache: false'; do
    if ! grep -Fq -- "$needle" "$release_workflow"; then
      fail "$release_workflow is missing manual-release guard: $needle"
      release_failed=1
    fi
  done
  if grep -Eq -- '^[[:space:]]*(push|pull_request|schedule):' "$release_workflow"; then
    fail "$release_workflow must only be triggered manually"
    release_failed=1
  fi
  if grep -nE -- 'https?://' "$release_workflow"; then
    fail "$release_workflow must not contain hardcoded remote URLs"
    release_failed=1
  fi
  if ! grep -Fq -- 'gh release edit "$TAG" --draft=false' "$release_workflow"; then
    fail "$release_workflow must publish the draft only after all builds pass"
    release_failed=1
  fi
  if [ "$release_failed" -eq 0 ]; then
    ok "manual release workflow downloads only confirmed HTTPS URLs and publishes after builds"
  fi
fi

# Runtime download/install paths must not contain outbound download APIs or
# old third-party feed/installer URLs.
runtime_pattern='(^|[^[:alnum:]_])(curl|wget)([[:space:]]|$)|URLDownloadToFile|URLDownloadToCacheFile|URLOpenStream|URLSession|NSURLSession|downloadTask|WinHttp|InternetOpen|InternetReadFile|Invoke-WebRequest|Start-BitsTransfer|DownloadFile|DownloadString|DownloadData|net/http|http\.(Get|Post|PostForm|NewRequest|Client|DefaultClient)|http\.Request|urllib|requests\.(get|post)|urlopen'

runtime_roots=(
  internal/winsvc
  internal/appupdate
  packages/openremote_native/windows
)
runtime_hits=$(find "${runtime_roots[@]}" -type f \
  \( -name '*.go' -o -name '*.cpp' -o -name '*.h' -o -name '*.c' -o -name '*.mm' \) \
  -exec grep -HnE -- "$runtime_pattern" {} + 2>/dev/null || true)
if [ -n "$runtime_hits" ]; then
  fail "download API or shell download command in runtime update/install path"
  printf '%s\n' "$runtime_hits" >&2
else
  ok "runtime update/install code has no download API or shell download command"
fi

swift_hits=$(find packages/openremote_native -type f -name '*.swift' ! -name 'Package.swift' \
  -exec grep -HnE -- 'URLSession|NSURLSession|downloadTask|dataTask\(|URLRequest\(|https?://' {} + 2>/dev/null \
  | grep -vE 'apple\.com/DTDs/PropertyList' || true)
if [ -n "$swift_hits" ]; then
  fail "Swift runtime contains download API or URL"
  printf '%s\n' "$swift_hits" >&2
else
  ok "Swift runtime files contain no download API or URL"
fi

old_update_hits=$(grep -HnE -- 'https?://|feedURLs|errChecksumNetwork' internal/appupdate/*.go 2>/dev/null || true)
if [ -n "$old_update_hits" ]; then
  fail "update code still references a remote feed/checksum URL"
  printf '%s\n' "$old_update_hits" >&2
else
  ok "update verification uses local files only"
fi

# Guard the local-only mechanisms themselves so a refactor cannot silently
# replace them with a download.
for file in scripts/build-linux-ffmpeg.sh scripts/build-windows-ffmpeg.sh; do
  for marker in 'require_archive()' 'downloads/$2' 'checkout()' 'downloads/$3/.git' 'status --porcelain'; do
    if ! grep -Fq -- "$marker" "$file"; then
      fail "$file is missing local-only build guard: $marker"
    fi
  done
done
if ! grep -Fq -- 'local_archive' scripts/ffmpeg-source.py; then
  fail "scripts/ffmpeg-source.py is missing local_archive"
fi
if ! grep -Fq -- 'OPENREMOTE_OPUS_SOURCE_DIR' packages/openremote_native/windows/CMakeLists.txt; then
  fail "Windows CMake is missing OPENREMOTE_OPUS_SOURCE_DIR"
fi
if ! grep -Fq -- 'readVBCablePackage' internal/winsvc/vb_cable_windows.go; then
  fail "VB-CABLE must be read from the local package"
fi
if ! grep -Fq -- 'signedChecksum' internal/appupdate/feed.go || ! grep -Fq -- 'verifyChecksum' internal/appupdate/checksum.go; then
  fail "update verification must use local signed feed/checksum files"
fi
mac_mic=packages/openremote_native/macos/openremote_native/Sources/openremote_native/RemoteMicrophone.swift
if ! grep -Fq -- 'verifiedPackage()' "$mac_mic"; then
  fail "macOS microphone setup must use a local verified package"
fi
ok "local-only build and runtime guards are present"

# Pinned versions and digests in build/runtime code must match the manual
# download document and this check.
while IFS='|' read -r file needle; do
  if ! grep -Fq -- "$needle" "$file"; then
    fail "$file is missing expected pin: $needle"
  fi
done <<'PINS'
scripts/build-windows-ffmpeg.sh|ffmpeg=8.1.4
scripts/build-windows-ffmpeg.sh|ffmpeg_sha256=8155bdaf6640bfcec206d543a152832d1737a225eb64edf7d9e4f912f0f04bac
scripts/build-windows-ffmpeg.sh|amf=1.4.36
scripts/build-windows-ffmpeg.sh|amf_sha256=ec07ee21b820a73f5bae224e92fd3c492f52732d4885f0637f48189afdd87564
scripts/build-windows-ffmpeg.sh|nvenc=n11.1.5.3
scripts/build-windows-ffmpeg.sh|nvenc_commit=43d91706e097565f57b311e567f0219838bcc2f6
scripts/build-windows-ffmpeg.sh|vpl=v2.17.0
scripts/build-windows-ffmpeg.sh|vpl_commit=d77f9195cf495b937631607333288fd917ae8939
scripts/build-linux-ffmpeg.sh|ffmpeg=8.1.4
scripts/build-linux-ffmpeg.sh|ffmpeg_sha256=8155bdaf6640bfcec206d543a152832d1737a225eb64edf7d9e4f912f0f04bac
scripts/build-linux-ffmpeg.sh|nvenc=n11.1.5.3
scripts/build-linux-ffmpeg.sh|nvenc_commit=43d91706e097565f57b311e567f0219838bcc2f6
scripts/build-linux-ffmpeg.sh|openh264=v2.6.0
scripts/build-linux-ffmpeg.sh|openh264_commit=652bdb7719f30b52b08e506645a7322ff1b2cc6f
internal/winsvc/vb_cable_windows.go|vbCablePackageName = "VBCABLE_Driver_Pack46.zip"
internal/winsvc/vb_cable_windows.go|vbCableSHA256 = "bc44e8974191a5a2427d6c979e2dab08dbb09925f3f435dfa2f0ba3e45b6eb90"
internal/winsvc/vigembus_windows.go|viGEmBusInstaller = "ViGEmBus_1.22.0_x64_x86_arm64.exe"
internal/winsvc/vigembus_windows.go|viGEmBusSHA256    = "89220a7865076b342892f98865f3499fb7c4cfd673159e89d352c360fd014c6a"
packages/openremote_native/macos/openremote_native/Sources/openremote_native/RemoteMicrophone.swift|packageName = "BlackHole2ch-0.7.1.pkg"
packages/openremote_native/macos/openremote_native/Sources/openremote_native/RemoteMicrophone.swift|packageHash = "57b540f27a3e29c37e310e01bee0fdfab76733087e47f997ef9dccf851400dcf"
PINS
if [ "$failures" -eq 0 ]; then
  ok "build and runtime pins match the documented values"
fi

# Only the bundled MttVDD driver binaries may be tracked in the repository.
tracked_binaries=$(git ls-files | grep -E '\.(exe|msi|msix|msp|pkg|dmg|zip|tgz|tar\.gz|tar\.xz|tar\.bz2|deb|rpm|dll|dylib|so|a|lib|jar|apk|ipa|nupkg|whl|7z)$' || true)
expected_binary='packages/openremote_native/windows/vdd/MttVDD.dll'
if [ "$tracked_binaries" != "$expected_binary" ]; then
  fail "unexpected tracked installer/archive/binary; only $expected_binary is allowed"
  printf '%s\n' "$tracked_binaries" >&2
else
  ok "repository contains no unexpected installer/archive/binary"
fi

check_sha256 packages/openremote_native/windows/vdd/MttVDD.inf 550d211fe481e74dfe3f9d724ed78be48b3a9113405965d683d9373e8d672f5d
check_sha256 packages/openremote_native/windows/vdd/mttvdd.cat 08a0093fc9b2e32b287a6f8a77ca4de0a31830d29fc33d2b13a918dc859468f6
check_sha256 packages/openremote_native/windows/vdd/MttVDD.dll c9ca837f57a98fbd43bc416a7f535a95843626e7759eaf85cf0cd7ce334dbb05
if [ "$failures" -eq 0 ]; then
  ok "bundled MttVDD files match their pinned SHA-256 values"
fi

# The manual-download document is the single source of truth for pinned
# hashes, paths and trust notes.
doc=docs/manual-third-party-downloads.md
if [ ! -f "$doc" ]; then
  fail "missing $doc"
else
  for needle in \
    bc44e8974191a5a2427d6c979e2dab08dbb09925f3f435dfa2f0ba3e45b6eb90 \
    57b540f27a3e29c37e310e01bee0fdfab76733087e47f997ef9dccf851400dcf \
    89220a7865076b342892f98865f3499fb7c4cfd673159e89d352c360fd014c6a \
    8155bdaf6640bfcec206d543a152832d1737a225eb64edf7d9e4f912f0f04bac \
    ec07ee21b820a73f5bae224e92fd3c492f52732d4885f0637f48189afdd87564 \
    43d91706e097565f57b311e567f0219838bcc2f6 \
    d77f9195cf495b937631607333288fd917ae8939 \
    652bdb7719f30b52b08e506645a7322ff1b2cc6f \
    65c1d2f78b9f2fb20082c38cbe47c951ad5839345876e46941612ee87f9a7ce1 \
    vb-cable/VBCABLE_Driver_Pack46.zip \
    vigembus/ViGEmBus_1.22.0_x64_x86_arm64.exe \
    BlackHole2ch-0.7.1.pkg \
    downloads/ffmpeg-8.1.4.tar.xz \
    downloads/AMF-headers-v1.4.36.tar.gz \
    downloads/nvenc/ \
    downloads/vpl/ \
    downloads/openh264/ \
    OPENREMOTE_OPUS_SOURCE_DIR \
    行业可信度 \
    'Industry trust ratings'; do
    if ! grep -Fq -- "$needle" "$doc"; then
      fail "$doc is missing required entry: $needle"
    fi
  done
fi
if [ "$failures" -eq 0 ]; then
  ok "manual third-party download list, paths and trust notes are present"
fi

if [ "$failures" -ne 0 ]; then
  printf 'security-check: %d failure(s)\n' "$failures" >&2
  exit 1
fi
printf 'security-check: passed\n'
