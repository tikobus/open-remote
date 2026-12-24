// SPDX-License-Identifier: GPL-3.0-only
// OpenRemote original portions only. Copyright (c) 2026 pepedd864.
// See LICENSE and NOTICE (GPLv3 section 7(b) attribution). No warranty.
// Third-party materials retain their own licenses. See THIRD_PARTY.md.

package appupdate

import (
	"crypto/ed25519"
	"encoding/base64"
	"encoding/json"
	"errors"
)

const feedKey = "FtTtuAe3iF7a6MuVQ0gmmSSure4MQEf5+ib/I1haIEQ="

const feedFile = "update-feed.signed.json"

// feedLists reports whether a feed signed with key names this Windows package.
func feedLists(body []byte, key, version, digest string) bool {
	public, err := base64.StdEncoding.DecodeString(key)
	if err != nil || len(public) != ed25519.PublicKeySize {
		return false
	}
	var envelope struct {
		Payload   string `json:"payload"`
		Signature []byte `json:"signature"`
	}
	if json.Unmarshal(body, &envelope) != nil || !ed25519.Verify(public, []byte(envelope.Payload), envelope.Signature) {
		return false
	}
	var feed struct {
		Releases []struct {
			Tag    string `json:"tag_name"`
			Yanked bool   `json:"yanked"`
			Assets []struct {
				Name   string `json:"name"`
				SHA256 string `json:"sha256"`
			} `json:"assets"`
		} `json:"releases"`
	}
	if json.Unmarshal([]byte(envelope.Payload), &feed) != nil {
		return false
	}
	for _, release := range feed.Releases {
		if release.Tag != "v"+version || release.Yanked {
			continue
		}
		for _, asset := range release.Assets {
			if asset.Name == "open-remote-windows-x64.zip" && digest != "" && asset.SHA256 == digest {
				return true
			}
		}
	}
	return false
}

// signedChecksum verifies locally supplied signed feed files. It never downloads.
func signedChecksum(paths []string, key, version, digest string) error {
	for _, path := range paths {
		if path == "" {
			continue
		}
		body, err := readBoundedLocal(path, maxReleaseManifest)
		if err != nil {
			continue
		}
		if feedLists(body, key, version, digest) {
			return nil
		}
	}
	return errors.New("no signed feed lists this Windows release")
}
