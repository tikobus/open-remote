#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-only
# OpenRemote original portions only. Copyright (c) 2026 pepedd864.
# See LICENSE and NOTICE (GPLv3 section 7(b) attribution). No warranty.
# Third-party materials retain their own licenses. See THIRD_PARTY.md.

"""Refresh checked-in notices from verified local SDK/module files, or check them."""
import argparse
from collections import defaultdict
import json
import os
from pathlib import Path
import subprocess
import sys

os.chdir(Path(__file__).resolve().parents[1])
windows = Path("packages/openremote_native/windows")


def read(path):
    return "\n".join(line.rstrip() for line in Path(path).read_text(encoding="utf-8").strip().splitlines())


def section(title, text):
    return f"{title}\n{'=' * len(title)}\n\n{text}"


def go_notices():
    # Deliberately include platform-specific dependencies and indirect requirements.
    env = json.loads(subprocess.check_output(["go", "env", "-json", "GOROOT", "GOMODCACHE"]))
    modules = json.loads(subprocess.check_output(["go", "mod", "edit", "-json"]))
    replacements = {r["Old"]["Path"]: r["New"] for r in modules.get("Replace") or []}
    groups = defaultdict(list)
    goroot = Path(env["GOROOT"])
    go_license = next(p for p in (goroot / "LICENSE", goroot.parent / "LICENSE") if p.is_file())
    groups[read(go_license)].append("Go runtime and standard library")
    for mod in modules["Require"]:
        name, version = mod["Path"], mod["Version"]
        path = Path(env["GOMODCACHE"]) / f"{name}@{version}"
        label = f"{name} {version}"
        replacement = replacements.get(name)
        if replacement is not None:
            if replacement.get("Version"):
                path = Path(env["GOMODCACHE"]) / f"{replacement['Path']}@{replacement['Version']}"
            else:
                path = Path(replacement["Path"])
                label = f"{label} (local replacement: {replacement['Path']})"
        license_path = next((path / n for n in ("LICENSE", "LICENSE.txt") if (path / n).is_file()), None)
        if not license_path:
            sys.exit(f"Missing license for {name}@{version}. Run go mod download and review.")
        labels = groups[read(license_path)]
        labels.append(label)
        if name.startswith("github.com/pion/"):
            for file in path.rglob("*.go"):
                for line in file.read_bytes()[:512].decode(errors="ignore").splitlines():
                    if line.startswith("// SPDX-FileCopyrightText: ") and "Pion" in line:
                        credit = line.removeprefix("// ")
                        if credit not in labels:
                            labels.append(credit)
        for extra in ("NOTICE", "NOTICE.txt", "PATENTS"):
            if (path / extra).is_file():
                groups[read(path / extra)].append(f"{name} {extra}")
    groups[read("internal/agent/gcc/LICENSE")].append("Pion interceptor adaptations (internal/agent/gcc)")
    groups[read(windows / "vdd/LICENSE.txt")].append("Virtual Display Driver 25.7.23 (MttVDD)")
    groups[read(windows / "vigem/LICENSE-ViGEmBus.txt")].append("ViGEmBus 1.22.0")
    groups[read(windows / "vigem/LICENSE.txt")].append("ViGEmClient (interface headers)")
    # BSD-licensed Go code in Pion STUN and transport has per-file notices.
    groups[read(go_license)].extend([
        "Pion STUN / transport, BSD portions",
        "Copyright (c) 2009, 2013 The Go Authors. All rights reserved.",
    ])
    return "\n\n".join(section("\n".join(sorted(names)), text)
                        for text, names in sorted(groups.items()))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--write", action="store_true", help="refresh generated texts after review")
    args = parser.parse_args()
    gpl = Path("LICENSE").read_text(encoding="utf-8").rstrip("\n")
    notices = read("NOTICE") + "\n\n" + gpl
    go = go_notices()
    outputs = {
        Path("packages/openremote_native/LICENSE"): gpl,
        Path("cmd/open-remote/licenses.txt"): notices + "\n\n" + go,
    }
    stale = []
    for path, body in outputs.items():
        data = (body + "\n").encode()
        if not path.exists() or path.read_bytes().replace(b"\r\n", b"\n") != data:
            if args.write:
                path.write_bytes(data)
            else:
                stale.append(str(path))
    if stale:
        sys.exit("Stale license files: " + ", ".join(stale))
    print(f"Verified {len(outputs)} license bundles")


if __name__ == "__main__":
    main()
