// abstraction-provenance: {"artifact_sha256": "87d5456ef0a2308b1ed60a5f8a365fb32d49969d87599807a939bcc2ff381843", "source_sha256": "6fedbe9fcdd0c383b535033e5e8a47eb3a6b6d0853c53fa4762561031e4b2aa4", "target_language": "go"}
// test_mobile_bridge.cjs — portiert nach go
// Quelle: javascript, Projects@vercel/install-and-configure-vercel-w-98sxlo:plugin-source/scripts/test_mobile_bridge.cjs
// Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py


package main

import (
	"fmt"
	"io/ioutil"
	"os"
	"path/filepath"
	"strings"
)

func check(err error) {
	if err != nil {
		panic(err)
	}
}

func assertEqual(a, b string, msg string) {
	if a != b {
		panic(fmt.Sprintf("%s: expected %q, got %q", msg, a, b))
	}
}

func assertContains(s, substr string, msg string) {
	if !strings.Contains(s, substr) {
		panic(fmt.Sprintf("%s: expected to contain %q", msg, substr))
	}
}

func assertNotContains(s, substr string, msg string) {
	if strings.Contains(s, substr) {
		panic(fmt.Sprintf("%s: expected not to contain %q", msg, substr))
	}
}

func main() {
	root, err := filepath.Abs(filepath.Join(".."))
	check(err)

	bridgePath := filepath.Join(root, "mobile-shared", "webview-bridge.js")
	sourceBytes, err := ioutil.ReadFile(bridgePath)
	check(err)
	source := string(sourceBytes)

	assertContains(source, `location.hostname !== "www.tiktok.com"`, "Missing TikTok hostname check")
	assertContains(source, "root.top === root", "Missing top frame check")
	assertContains(source, "if (!isTop) return", "Missing early return for non-top frames")
	assertContains(source, "MAX_MESSAGE_BYTES = 64 * 1024", "Missing message size limit")
	assertContains(source, "MAX_AUDIO_SECONDS = 12", "Missing audio duration limit")
	assertContains(source, "QUICK_RECOVER_RELOAD_COOLDOWN_MS = 400", "Missing quick recover cooldown")
	assertContains(source, "ALLOWED_COMMANDS", "Missing allowed commands list")
	assertContains(source, `"set-auto-reconnect"`, "Missing set-auto-reconnect command")
	assertContains(source, `"set-limiter"`, "Missing set-limiter command")
	assertContains(source, `"scan-recommendations"`, "Missing scan-recommendations command")
	assertContains(source, `"cancel-recommendation-scan"`, "Missing cancel-recommendation-scan command")
	assertContains(source, "MAX_MEDIA_URLS = 12", "Missing media URLs limit")
	assertContains(source, "const mediaUrls = new Map()", "Missing media URLs map")
	assertContains(source, `emit("media-url"`, "Missing media-url emit")
	assertContains(source, `addEventListener("message"`, "Missing message event listener")
	assertNotContains(source, ".send =", "Found forbidden .send assignment")
	assertNotContains(source, "document.cookie", "Found forbidden document.cookie")
	assertNotContains(source, "localStorage", "Found forbidden localStorage")
	assertContains(source, `FORCE_RETURN_KEY = "tlc-force-return"`, "Missing force return key")
	assertContains(source, "sessionStorage.getItem(FORCE_RETURN_KEY)", "Missing sessionStorage getItem")
	assertNotContains(source, "sessionStorage.clear", "Found forbidden sessionStorage.clear")
	assertNotContains(source, "innerHTML", "Found forbidden innerHTML")

	copies := []string{
		filepath.Join(root, "..", "mobile", "ios", "Resources", "webview-bridge.js"),
		filepath.Join(root, "..", "mobile", "android", "app", "src", "main", "res", "raw", "webview_bridge.js"),
	}

	for _, copy := range copies {
		copyBytes, err := ioutil.ReadFile(copy)
		check(err)
		assertEqual(string(copyBytes), source, fmt.Sprintf("Bridge copy drifted: %s", copy))
	}

	fmt.Println("PASS: mobile bridge origin, main-frame, size, command, audio-duration and storage guards")
}
