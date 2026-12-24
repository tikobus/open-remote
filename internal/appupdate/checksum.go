// SPDX-License-Identifier: GPL-3.0-only
// OpenRemote original portions only. Copyright (c) 2026 pepedd864.
// See LICENSE and NOTICE (GPLv3 section 7(b) attribution). No warranty.
// Third-party materials retain their own licenses. See THIRD_PARTY.md.

package appupdate

import (
	"errors"
	"io"
	"os"
)

const maxReleaseManifest = 1 << 20

var errChecksumUnavailable = errors.New("release checksum file unavailable")

// verifyChecksum checks a local SHA256SUMS.txt file. It never downloads.
func verifyChecksum(paths []string, digest string) error {
	if len(digest) != 64 {
		return errors.New("unverified Windows release")
	}
	for _, path := range paths {
		if path == "" {
			continue
		}
		info, err := os.Stat(path)
		if err != nil || !info.Mode().IsRegular() || info.Size() < 1 || info.Size() > maxReleaseManifest {
			continue
		}
		sums, err := readBoundedLocal(path, maxReleaseManifest)
		if err != nil {
			continue
		}
		if !matchRelease(string(sums), digest) {
			return errors.New("unverified Windows release")
		}
		return nil
	}
	return errChecksumUnavailable
}

func readBoundedLocal(path string, limit int64) ([]byte, error) {
	file, err := os.Open(path)
	if err != nil {
		return nil, err
	}
	defer file.Close()
	info, err := file.Stat()
	if err != nil {
		return nil, err
	}
	if !info.Mode().IsRegular() || info.Size() < 1 || info.Size() > limit {
		return nil, errors.New("invalid local manifest")
	}
	data, err := io.ReadAll(io.LimitReader(file, limit+1))
	if err != nil {
		return nil, err
	}
	if len(data) == 0 || int64(len(data)) > limit {
		return nil, errors.New("invalid local manifest")
	}
	return data, nil
}
