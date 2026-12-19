// abstraction-provenance: {"artifact_sha256": "1cbba57e5d44679f835ba4613e36a13ceb7d4ebd4ea4b88ee3f30068316e37a9", "source_sha256": "6c23ff00768ce1330418c830e49267b41cc1b3cf0c85a0af4b35a0130c6bcc4f", "target_language": "go"}
// test_mobile_bridge.cjs — portiert nach go
// Quelle: javascript, Projects@TikTok-Live-Companion-iOS:plugin-source/scripts/test_mobile_bridge.cjs
// Erzeugt: 2026-12-19 durch ABSTRACTIONS_MANAGER.py

package main

import (
	"fmt"
	"os"
	"os/exec"
	"path/filepath"
	"runtime"
	"strings"
)

func fail(format string, args ...interface{}) {
	fmt.Fprintf(os.Stderr, format+"\n", args...)
	os.Exit(1)
}

func assertContains(source, substr string) {
	if !strings.Contains(source, substr) {
		fail("Assertion failed: source does not contain %q", substr)
	}
}

func assertNotContains(source, substr string) {
	if strings.Contains(source, substr) {
		fail("Assertion failed: source contains %q", substr)
	}
}

func main() {
	_, file, _, ok := runtime.Caller(0)
	if !ok {
		fail("cannot determine source file path")
	}
	dir := filepath.Dir(file)
	root := filepath.Dir(dir)
	bridgePath := filepath.Join(root, "mobile-shared", "webview-bridge.js")
	data, err := os.ReadFile(bridgePath)
	if err != nil {
		fail("cannot read %s: %v", bridgePath, err)
	}
	source := string(data)

	cmd := exec.Command("node", "--check", bridgePath)
	if out, err := cmd.CombinedOutput(); err != nil {
		fail("Syntax check failed for %s: %v\n%s", bridgePath, err, out)
	}

	assertContains(source, `location.hostname !== "www.tiktok.com"`)
	assertContains(source, "root.top === root")
	assertContains(source, "if (!isTop) return")
	assertContains(source, "MAX_MESSAGE_BYTES = 64 * 1024")
	assertContains(source, "MAX_AUDIO_SECONDS = 12")
	assertContains(source, "QUICK_RECOVER_RELOAD_COOLDOWN_MS = 400")
	assertContains(source, "ALLOWED_COMMANDS")
	assertContains(source, `"set-auto-reconnect"`)
	assertContains(source, `"set-limiter"`)
	assertContains(source, `"scan-recommendations"`)
	assertContains(source, `"cancel-recommendation-scan"`)
	assertContains(source, "MAX_MEDIA_URLS = 12")
	assertContains(source, "const mediaUrls = new Map()")
	assertContains(source, `emit("media-url"`)
	assertContains(source, `addEventListener("message"`)
	assertNotContains(source, ".send =")
	assertNotContains(source, "document.cookie")
	assertNotContains(source, "localStorage")
	assertContains(source, `FORCE_RETURN_KEY = "tlc-force-return"`)
	assertContains(source, "sessionStorage.getItem(FORCE_RETURN_KEY)")
	assertNotContains(source, "sessionStorage.clear")
	assertNotContains(source, "innerHTML")

	copies := []string{
		filepath.Join(root, "..", "mobile", "ios", "Resources", "webview-bridge.js"),
	}
	if androidRoot := os.Getenv("TLC_ANDROID_ROOT"); androidRoot != "" {
		copies = append(copies, filepath.Join(androidRoot, "mobile", "android", "app", "src", "main", "res", "raw", "webview_bridge.js"))
	}
	for _, copy := range copies {
		copyData, err := os.ReadFile(copy)
		if err != nil {
			fail("cannot read %s: %v", copy, err)
		}
		if string(copyData) != source {
			fail("Bridge copy drifted: %s", copy)
		}
	}

	fmt.Println("PASS: mobile bridge origin, main-frame, size, command, audio-duration and storage guards")
}
