// SPDX-License-Identifier: GPL-3.0-only
// OpenRemote original portions only. Copyright (c) 2026 pepedd864.
// See LICENSE and NOTICE (GPLv3 section 7(b) attribution). No warranty.
// Third-party materials retain their own licenses. See THIRD_PARTY.md.

package appupdate

import (
	"crypto/ed25519"
	"encoding/base64"
	"encoding/json"
	"os"
	"path/filepath"
	"strings"
	"testing"
)

func TestSignedChecksum(t *testing.T) {
	public, private, err := ed25519.GenerateKey(nil)
	if err != nil {
		t.Fatal(err)
	}
	key, digest := base64.StdEncoding.EncodeToString(public), strings.Repeat("ab", 32)
	payload := `{"serial":1,"releases":[{"tag_name":"v0.4.0","assets":[{"name":"open-remote-windows-x64.zip","sha256":"` + digest + `"},{"name":"open-remote-android.apk","sha256":"` + strings.Repeat("cd", 32) + `"}]},{"tag_name":"v0.3.9","yanked":true,"assets":[{"name":"open-remote-windows-x64.zip","sha256":"` + digest + `"}]}]}`
	signed, err := json.Marshal(map[string]any{"payload": payload, "signature": ed25519.Sign(private, []byte(payload))})
	if err != nil {
		t.Fatal(err)
	}
	dir := t.TempDir()
	write := func(name, body string) string {
		path := filepath.Join(dir, name)
		if err := os.WriteFile(path, []byte(body), 0600); err != nil {
			t.Fatal(err)
		}
		return path
	}
	good := write("good.json", string(signed))
	changed := write("changed.json", strings.Replace(string(signed), "v0.4.0", "v0.5.0", 1))
	missing := filepath.Join(dir, "missing.json")
	for _, test := range []struct {
		name, version, digest string
		paths                 []string
		ok                    bool
	}{
		{"listed", "0.4.0", digest, []string{missing, good}, true},
		{"other version", "0.4.1", digest, []string{missing, good}, false},
		{"other package", "0.4.0", strings.Repeat("cd", 32), []string{missing, good}, false},
		{"withdrawn", "0.3.9", digest, []string{missing, good}, false},
		{"changed", "0.5.0", digest, []string{missing, changed}, false},
	} {
		err := signedChecksum(test.paths, key, test.version, test.digest)
		if (err == nil) != test.ok {
			t.Errorf("%s: %v", test.name, err)
		}
	}
	if feedLists(signed, feedKey, "0.4.0", digest) {
		t.Error("accepted a feed signed with another key")
	}
}
