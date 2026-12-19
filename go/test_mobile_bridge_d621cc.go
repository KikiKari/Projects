// abstraction-provenance: {"artifact_sha256": "e9054d2c266837962d07f34104c5404eaeb795f1c150ddbcbb0d1151263d3f78", "source_sha256": "d621cc235822749be89b878ff4aa2281b7b365bec6ae097309a7992a2c988600", "target_language": "go"}
// test_mobile_bridge.cjs — portiert nach go
// Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_mobile_bridge.cjs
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

func check(err error) {
	if err != nil {
		fmt.Fprintln(os.Stderr, err)
		os.Exit(1)
	}
}

func assertContains(source, substr string) {
	if !strings.Contains(source, substr) {
		fmt.Fprintf(os.Stderr, "Assertion failed: source does not contain %q\n", substr)
		os.Exit(1)
	}
}

func assertNotContains(source, substr string) {
	if strings.Contains(source, substr) {
		fmt.Fprintf(os.Stderr, "Assertion failed: source contains %q\n", substr)
		os.Exit(1)
	}
}

func main() {
	_, filename, _, ok := runtime.Caller(0)
	if !ok {
		fmt.Fprintln(os.Stderr, "Failed to get current file path")
		os.Exit(1)
	}
	dir := filepath.Dir(filename)
	root := filepath.Dir(dir)

	bridgePath := filepath.Join(root, "mobile-shared", "webview-bridge.js")
	sourceBytes, err := os.ReadFile(bridgePath)
	check(err)
	source := string(sourceBytes)

	// Syntax check using Node's vm.Script, equivalent to the original
	cmd := exec.Command("node", "-e", `const fs = require("fs"); const vm = require("vm"); const source = fs.readFileSync(process.argv[1], "utf8"); new vm.Script(source, { filename: process.argv[1] });`, bridgePath)
	cmd.Stdout = os.Stdout
	cmd.Stderr = os.Stderr
	err = cmd.Run()
	check(err)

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

	iosBase := os.Getenv("TLC_IOS_ROOT")
	if iosBase == "" {
		iosBase = filepath.Join(root, "..")
	}
	iosCopy := filepath.Join(iosBase, "mobile", "ios", "Resources", "webview-bridge.js")

	androidBase := os.Getenv("TLC_ANDROID_ROOT")
	if androidBase == "" {
		androidBase = filepath.Join(root, "..")
	}
	androidCopy := filepath.Join(androidBase, "mobile", "android", "app", "src", "main", "res", "raw", "webview_bridge.js")

	for _, copyPath := range []string{iosCopy, androidCopy} {
		copyBytes, err := os.ReadFile(copyPath)
		check(err)
		if string(copyBytes) != source {
			fmt.Fprintf(os.Stderr, "Bridge copy drifted: %s\n", copyPath)
			os.Exit(1)
		}
	}

	fmt.Println("PASS: mobile bridge origin, main-frame, size, command, audio-duration and storage guards")
}
