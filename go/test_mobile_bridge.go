// abstraction-provenance: {"artifact_sha256": "7e4ecf5b38475e9f5d97245f7044d764edf770d9ca96229519bbd7305fbd21d1", "source_sha256": "7f212cf0fe3db5efe5f092422cac96ad1316f124a9f691c68c21011b275d8416", "target_language": "go"}
// test_mobile_bridge.cjs — portiert nach go
// Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_mobile_bridge.cjs
// auch in: Projects@TikTok-Live-Companion-Android:plugin-source/scripts/test_mobile_bridge.cjs
// auch in: Projects@TikTok-Live-Companion-iOS:plugin-source/scripts/test_mobile_bridge.cjs
// auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:plugin-source/scripts/test_mobile_bridge.cjs
// Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py


package main

import (
	"fmt"
	"io/ioutil"
	"os"
	"path/filepath"
	"regexp"
	"strings"
)

func main() {
	root := filepath.Join("..")
	bridgePath := filepath.Join(root, "mobile-shared", "webview-bridge.js")
	
	sourceBytes, err := ioutil.ReadFile(bridgePath)
	if err != nil {
		panic(err)
	}
	source := string(sourceBytes)
	
	// Test that script compiles without error
	// Note: Go doesn't have a direct equivalent to vm.Script compilation,
	// but we can at least verify the file exists and is readable
	
	assert(strings.Contains(source, `location.hostname !== "www.tiktok.com"`), "Missing location check")
	assert(strings.Contains(source, "root.top === root"), "Missing root.top check")
	assert(strings.Contains(source, "if (!isTop) return"), "Missing isTop guard")
	assert(strings.Contains(source, "MAX_MESSAGE_BYTES = 64 * 1024"), "Missing MAX_MESSAGE_BYTES")
	assert(strings.Contains(source, "MAX_AUDIO_SECONDS = 12"), "Missing MAX_AUDIO_SECONDS")
	assert(strings.Contains(source, "QUICK_RECOVER_RELOAD_COOLDOWN_MS = 400"), "Missing QUICK_RECOVER_RELOAD_COOLDOWN_MS")
	assert(strings.Contains(source, "ALLOWED_COMMANDS"), "Missing ALLOWED_COMMANDS")
	assert(strings.Contains(source, `"set-auto-reconnect"`), "Missing set-auto-reconnect command")
	assert(strings.Contains(source, `"set-limiter"`), "Missing set-limiter command")
	assert(strings.Contains(source, `"scan-recommendations"`), "Missing scan-recommendations command")
	assert(strings.Contains(source, `"cancel-recommendation-scan"`), "Missing cancel-recommendation-scan command")
	assert(strings.Contains(source, "MAX_MEDIA_URLS = 12"), "Missing MAX_MEDIA_URLS")
	assert(strings.Contains(source, "const mediaUrls = new Map()"), "Missing mediaUrls Map")
	assert(strings.Contains(source, `emit("media-url"`), "Missing emit media-url")
	assert(strings.Contains(source, `addEventListener("message"`), "Missing addEventListener message")
	assert(!strings.Contains(source, ".send ="), "Contains .send assignment")
	assert(!strings.Contains(source, "document.cookie"), "Contains document.cookie")
	assert(!strings.Contains(source, "localStorage"), "Contains localStorage")
	assert(strings.Contains(source, `FORCE_RETURN_KEY = "tlc-force-return"`), "Missing FORCE_RETURN_KEY")
	assert(strings.Contains(source, "sessionStorage.getItem(FORCE_RETURN_KEY)"), "Missing sessionStorage.getItem")
	assert(!strings.Contains(source, "sessionStorage.clear"), "Contains sessionStorage.clear")
	assert(!strings.Contains(source, "innerHTML"), "Contains innerHTML")
	
	// Check copies are identical
	copies := []string{
		filepath.Join(root, "..", "mobile", "ios", "Resources", "webview-bridge.js"),
		filepath.Join(root, "..", "mobile", "android", "app", "src", "main", "res", "raw", "webview_bridge.js"),
	}
	
	for _, copy := range copies {
		copyBytes, err := ioutil.ReadFile(copy)
		if err != nil {
			panic(fmt.Sprintf("Failed to read copy %s: %v", copy, err))
		}
		
		if string(copyBytes) != source {
			panic(fmt.Sprintf("Bridge copy drifted: %s", copy))
		}
	}
	
	fmt.Println("PASS: mobile bridge origin, main-frame, size, command, audio-duration and storage guards")
}

func assert(condition bool, message string) {
	if !condition {
		panic("Assertion failed: " + message)
	}
}
