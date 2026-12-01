// abstraction-provenance: {"artifact_sha256": "2634472b2bb4a4fead8184287b2f2f3da1b25ced38aedf97578baa24d3e38e79", "source_sha256": "e190771731206d75eebd1a9213900e407b752909dabcfb13d38b115d7710d8e1", "target_language": "go"}
// test_mobile_projects.py — portiert nach go
// Quelle: python, Projects@vercel/install-and-configure-vercel-w-98sxlo:plugin-source/scripts/test_mobile_projects.py
// Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py


package main

import (
	"encoding/json"
	"fmt"
	"io"
	"os"
	"path/filepath"
	"strings"
)

func main() {
	root := filepath.Join("..", "..")
	iosPath := filepath.Join(root, "mobile", "ios")
	androidPath := filepath.Join(root, "mobile", "android")
	sharedPath := filepath.Join(root, "plugin-source", "mobile-shared", "webview-bridge.js")

	require := func(condition bool, message string) {
		if !condition {
			panic(message)
		}
	}

	if _, err := os.Stat(androidPath); err == nil {
		manifestPath := filepath.Join(androidPath, "app", "src", "main", "AndroidManifest.xml")
		gradlePath := filepath.Join(androidPath, "app", "build.gradle.kts")
		androidWebviewPath := filepath.Join(androidPath, "app", "src", "main", "java", "app", "tiktoklivecompanion", "CompanionWebView.kt")
		manifestContent := readFile(manifestPath)
		gradleContent := readFile(gradlePath)
		androidWebviewContent := readFile(androidWebviewPath)

		require(strings.Contains(gradleContent, "minSdk = 21") && strings.Contains(gradleContent, `versionName = "0.8.2"`), "Android version contract")
		require(strings.Contains(manifestContent, `usesCleartextTraffic="false"`), "Android cleartext must be disabled")
		require(!strings.Contains(androidWebviewContent, "addJavascriptInterface"), "insecure Android JavaScript interface")
		require(strings.Contains(androidWebviewContent, "addWebMessageListener") && strings.Contains(androidWebviewContent, "ALLOWED_ORIGIN"), "origin-restricted Android bridge")

		aarFiles, _ := filepath.Glob(filepath.Join(androidPath, "app", "libs", "*.aar"))
		require(len(aarFiles) == 0, "ShazamKit AAR must not be committed")

		androidBridgePath := filepath.Join(androidPath, "app", "src", "main", "res", "raw", "webview_bridge.js")
		require(equalFiles(sharedPath, androidBridgePath), "Android bridge copy drift")
	}

	if _, err := os.Stat(iosPath); err == nil {
		iosWebviewPath := filepath.Join(iosPath, "TikTokLiveCompanion", "CompanionWebView.swift")
		pbxPath := filepath.Join(iosPath, "TikTokLiveCompanion.xcodeproj", "project.pbxproj")
		iosWebviewContent := readFile(iosWebviewPath)
		pbxContent := readFile(pbxPath)

		require(strings.Contains(iosWebviewContent, "forMainFrameOnly: false") && strings.Contains(iosWebviewContent, `securityOrigin.host == "www.tiktok.com"`), "origin-restricted iOS subframe bridge")
		require(strings.Contains(pbxContent, "MARKETING_VERSION = 0.8.2") && strings.Contains(pbxContent, "IPHONEOS_DEPLOYMENT_TARGET = 15.0"), "iOS version contract")

		requiredNames := []string{"StreamNameNormalizer.swift in Sources", "StreamNameNormalizerTests.swift in Sources", "MobileUIStructureTests.swift in Sources"}
		for _, name := range requiredNames {
			require(strings.Contains(pbxContent, name), "iOS source and XCTest membership")
		}

		iosBridgePath := filepath.Join(iosPath, "Resources", "webview-bridge.js")
		require(equalFiles(sharedPath, iosBridgePath), "iOS bridge copy drift")

		infoPlistPath := filepath.Join(iosPath, "TikTokLiveCompanion", "Info.plist")
		infoPlistData := readBinaryFile(infoPlistPath)
		var info map[string]interface{}
		_, err := fmt.Sscanf(string(infoPlistData), "%s", &info)
		if err != nil {
			panic(err)
		}
		require(info["CFBundleShortVersionString"] == "0.8.2", "iOS plist version")
	}

	p8Files := findFiles(root, ".p8")
	require(len(p8Files) == 0, "Apple private key must not be committed")

	schemaPath := filepath.Join(root, "plugin-source", "mobile-shared", "recognition-result.schema.json")
	schemaData := readFile(schemaPath)
	var schema map[string]interface{}
	json.Unmarshal([]byte(schemaData), &schema)
	properties := schema["properties"].(map[string]interface{})
	source := properties["source"].(map[string]interface{})
	require(fmt.Sprintf("%v", source["enum"]) == "[microphone webview]", "recognition source schema")

	fmt.Println("PASS: available mobile platform versions, bridge boundaries, policies, schema, source sync and secret exclusions")
}

func readFile(path string) string {
	content, err := os.ReadFile(path)
	if err != nil {
		panic(err)
	}
	return string(content)
}

func readBinaryFile(path string) []byte {
	file, err := os.Open(path)
	if err != nil {
		panic(err)
	}
	defer file.Close()

	data, err := io.ReadAll(file)
	if err != nil {
		panic(err)
	}
	return data
}

func equalFiles(path1, path2 string) bool {
	data1 := readBinaryFile(path1)
	data2 := readBinaryFile(path2)
	return string(data1) == string(data2)
}

func findFiles(root, extension string) []string {
	var matches []string
	filepath.Walk(root, func(path string, info os.FileInfo, err error) error {
		if err != nil {
			return err
		}
		if strings.HasSuffix(info.Name(), extension) {
			matches = append(matches, path)
		}
		return nil
	})
	return matches
}
