// SPDX-License-Identifier: GPL-3.0-only
// OpenRemote original portions only. Copyright (c) 2026 pepedd864.
// See LICENSE and NOTICE (GPLv3 section 7(b) attribution). No warranty.
// Third-party materials retain their own licenses. See THIRD_PARTY.md.

package appupdate

import (
	"errors"
	"os"
	"path/filepath"
	"strings"
	"testing"
)

func TestChecksumFile(t *testing.T) {
	digest := strings.Repeat("1", 64)
	dir := t.TempDir()
	write := func(name, body string) string {
		path := filepath.Join(dir, name)
		if err := os.WriteFile(path, []byte(body), 0600); err != nil {
			t.Fatal(err)
		}
		return path
	}
	good := write("SHA256SUMS.txt", digest+"  open-remote-windows-x64.zip\n")
	mismatch := write("mismatch.txt", strings.Repeat("2", 64)+"  open-remote-windows-x64.zip\n")
	missing := filepath.Join(dir, "missing.txt")
	for _, tc := range []struct {
		name  string
		paths []string
		ok    bool
		want  error
	}{
		{"found", []string{missing, good}, true, nil},
		{"mismatch", []string{mismatch}, false, nil},
		{"missing", []string{missing}, false, errChecksumUnavailable},
	} {
		err := verifyChecksum(tc.paths, digest)
		if (err == nil) != tc.ok || (tc.want != nil && !errors.Is(err, tc.want)) {
			t.Errorf("%s: %v", tc.name, err)
		}
	}
}
