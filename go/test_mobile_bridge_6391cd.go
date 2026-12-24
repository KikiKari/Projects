// abstraction-provenance: {"artifact_sha256": "c5c7232f0b90d902fdc5f36969b2460042e4954bdafc80316c8bd0add65a82d8", "source_sha256": "6391cdc2962b097d9208e2eef66b237304295896cafd28cf842ae9aba661ce2f", "target_language": "go"}
// test_mobile_bridge.cjs — portiert nach go
// Quelle: javascript, Projects@TikTok-Live-Companion-Android:plugin-source/scripts/test_mobile_bridge.cjs
// Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py

package main

import (
	"fmt"
	"os"
	"path/filepath"
	"runtime"
	"strings"
)

func fail(message string) {
	fmt.Fprintln(os.Stderr, message)
	os.Exit(1)
}

func readFile(filename string) string {
	data, err := os.ReadFile(filename)
	if err != nil {
		fail(fmt.Sprintf("read %s: %v", filename, err))
	}
	return string(data)
}

func main() {
	_, currentFile, _, ok := runtime.Caller(0)
	if !ok {
		fail("could not determine source file path")
	}

	sourceDir, err := filepath.Abs(filepath.Dir(currentFile))
	if err != nil {
		fail(fmt.Sprintf("resolve source directory: %v", err))
	}
	root := filepath.Dir(sourceDir)
	bridgePath := filepath.Join(root, "mobile-shared", "webview-bridge.js")
	source := readFile(bridgePath)

	required := []string{
		`location.hostname !== "www.tiktok.com"`,
		"root.top === root",
		"if (!isTop) return",
		"MAX_MESSAGE_BYTES = 64 * 1024",
		"MAX_AUDIO_SECONDS = 12",
		"QUICK_RECOVER_RELOAD_COOLDOWN_MS = 400",
		"ALLOWED_COMMANDS",
		`"set-auto-reconnect"`,
		`"set-limiter"`,
		`"scan-recommendations"`,
		`"cancel-recommendation-scan"`,
		"MAX_MEDIA_URLS = 12",
		"const mediaUrls = new Map()",
		`emit("media-url"`,
		`addEventListener("message"`,
		`FORCE_RETURN_KEY = "tlc-force-return"`,
		"sessionStorage.getItem(FORCE_RETURN_KEY)",
	}
	for _, text := range required {
		if !strings.Contains(source, text) {
			fail(fmt.Sprintf("expected source to contain %q", text))
		}
	}

	for _, text := range []string{".send =", "document.cookie", "localStorage", "sessionStorage.clear", "innerHTML"} {
		if strings.Contains(source, text) {
			fail(fmt.Sprintf("expected source not to contain %q", text))
		}
	}

	var copies []string
	if iosRoot := os.Getenv("TLC_IOS_ROOT"); iosRoot != "" {
		copies = append(copies, filepath.Join(iosRoot, "mobile", "ios", "Resources", "webview-bridge.js"))
	}
	copies = append(copies, filepath.Join(root, "..", "mobile", "android", "app", "src", "main", "res", "raw", "webview_bridge.js"))

	for _, copyPath := range copies {
		if copy := readFile(copyPath); copy != source {
			fail(fmt.Sprintf("Bridge copy drifted: %s", copyPath))
		}
	}

	fmt.Println("PASS: mobile bridge origin, main-frame, size, command, audio-duration and storage guards")
}
