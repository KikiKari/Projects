// abstraction-provenance: {"artifact_sha256": "2154fd08db1f49f87fb6b061df04098dc78ab2a98bbd7b422eae27dc83caf314", "source_sha256": "d7205cd67bbc5d61a633ae0c6e82b69c67d9d380febf4ce47f8890daf93c15ba", "target_language": "go"}
// test_mobile_projects.py — portiert nach go
// Quelle: python, Projects@TikTok-Live-Companion:plugin-source/scripts/test_mobile_projects.py
// auch in: Projects@TikTok-Live-Companion-Android:plugin-source/scripts/test_mobile_projects.py
// auch in: Projects@TikTok-Live-Companion-iOS:plugin-source/scripts/test_mobile_projects.py
// auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:plugin-source/scripts/test_mobile_projects.py
// Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py


package main

import (
	"encoding/json"
	"fmt"
	"io/ioutil"
	"os"
	"path/filepath"
	"strings"
)

var (
	ROOT    = filepath.Join("..", "..")
	IOS     = filepath.Join(ROOT, "mobile", "ios")
	ANDROID = filepath.Join(ROOT, "mobile", "android")
	SHARED  = filepath.Join(ROOT, "plugin-source", "mobile-shared", "webview-bridge.js")
)

func require(condition bool, message string) {
	if !condition {
		panic(fmt.Sprintf("AssertionError: %s", message))
	}
}

func fileExists(path string) bool {
	_, err := os.Stat(path)
	return err == nil
}

func readFile(path string) string {
	content, err := ioutil.ReadFile(path)
	if err != nil {
		panic(err)
	}
	return string(content)
}

func readBinaryFile(path string) []byte {
	content, err := ioutil.ReadFile(path)
	if err != nil {
		panic(err)
	}
	return content
}

func glob(dir, pattern string) []string {
	var matches []string
	filepath.Walk(dir, func(path string, info os.FileInfo, err error) error {
		if err != nil {
			return err
		}
		if matched, _ := filepath.Match(pattern, filepath.Base(path)); matched {
			matches = append(matches, path)
		}
		return nil
	})
	return matches
}

func main() {
	if fileExists(ANDROID) {
		manifest := readFile(filepath.Join(ANDROID, "app", "src", "main", "AndroidManifest.xml"))
		gradle := readFile(filepath.Join(ANDROID, "app", "build.gradle.kts"))
		androidWebview := readFile(filepath.Join(ANDROID, "app", "src", "main", "java", "app", "tiktoklivecompanion", "CompanionWebView.kt"))

		require(strings.Contains(gradle, "minSdk = 21") && strings.Contains(gradle, `versionName = "0.8.2"`), "Android version contract")
		require(strings.Contains(manifest, `usesCleartextTraffic="false"`), "Android cleartext must be disabled")
		require(!strings.Contains(androidWebview, "addJavascriptInterface"), "insecure Android JavaScript interface")
		require(strings.Contains(androidWebview, "addWebMessageListener") && strings.Contains(androidWebview, "ALLOWED_ORIGIN"), "origin-restricted Android bridge")

		aarFiles := glob(filepath.Join(ANDROID, "app", "libs"), "*.aar")
		require(len(aarFiles) == 0, "ShazamKit AAR must not be committed")

		sharedContent := readBinaryFile(SHARED)
		androidBridgeContent := readBinaryFile(filepath.Join(ANDROID, "app", "src", "main", "res", "raw", "webview_bridge.js"))
		require(string(sharedContent) == string(androidBridgeContent), "Android bridge copy drift")
	}

	if fileExists(IOS) {
		iosWebview := readFile(filepath.Join(IOS, "TikTokLiveCompanion", "CompanionWebView.swift"))
		pbx := readFile(filepath.Join(IOS, "TikTokLiveCompanion.xcodeproj", "project.pbxproj"))

		require(strings.Contains(iosWebview, "forMainFrameOnly: false") && strings.Contains(iosWebview, `securityOrigin.host == "www.tiktok.com"`), "origin-restricted iOS subframe bridge")
		require(strings.Contains(pbx, "MARKETING_VERSION = 0.8.2") && strings.Contains(pbx, "IPHONEOS_DEPLOYMENT_TARGET = 15.0"), "iOS version contract")

		requiredNames := []string{
			"StreamNameNormalizer.swift in Sources",
			"StreamNameNormalizerTests.swift in Sources",
			"MobileUIStructureTests.swift in Sources",
		}
		for _, name := range requiredNames {
			require(strings.Contains(pbx, name), "iOS source and XCTest membership")
		}

		sharedContent := readBinaryFile(SHARED)
		iosBridgeContent := readBinaryFile(filepath.Join(IOS, "Resources", "webview-bridge.js"))
		require(string(sharedContent) == string(iosBridgeContent), "iOS bridge copy drift")

		infoPlistPath := filepath.Join(IOS, "TikTokLiveCompanion", "Info.plist")
		infoPlistData, err := ioutil.ReadFile(infoPlistPath)
		if err != nil {
			panic(err)
		}

		var info map[string]interface{}
		if _, err := fmt.Sscanf(string(infoPlistData), "%v", &info); err != nil {
			panic(err)
		}

		require(info["CFBundleShortVersionString"] == "0.8.2", "iOS plist version")
	}

	privateKeys := glob(ROOT, "*.p8")
	require(len(privateKeys) == 0, "Apple private key must not be committed")

	schemaPath := filepath.Join(ROOT, "plugin-source", "mobile-shared", "recognition-result.schema.json")
	schemaData := readFile(schemaPath)
	var schema map[string]interface{}
	if err := json.Unmarshal([]byte(schemaData), &schema); err != nil {
		panic(err)
	}

	properties := schema["properties"].(map[string]interface{})
	source := properties["source"].(map[string]interface{})
	enum := source["enum"].([]interface{})
	expected := []string{"microphone", "webview"}
	actual := make([]string, len(enum))
	for i, v := range enum {
		actual[i] = v.(string)
	}
	require(strings.Join(expected, ",") == strings.Join(actual, ","), "recognition source schema")

	fmt.Println("PASS: available mobile platform versions, bridge boundaries, policies, schema, source sync and secret exclusions")
}
