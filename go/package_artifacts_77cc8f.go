// abstraction-provenance: {"artifact_sha256": "fd5fe1abab1db89ce3ba86b304f3fe0f5a01bc03414a5c644eac01e51b442fc8", "source_sha256": "77cc8fde29a4ad93f3c7c8d4466355db433ebed63eb31238663e5f9318d6debd", "target_language": "go"}
// package_artifacts.py — portiert nach go
// Quelle: python, Projects@TikTok-Live-Companion:plugin-source/scripts/package_artifacts.py
// auch in: Projects@TikTok-Live-Companion-Android:plugin-source/scripts/package_artifacts.py
// auch in: Projects@TikTok-Live-Companion-iOS:plugin-source/scripts/package_artifacts.py
// auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:plugin-source/scripts/package_artifacts.py
// Erzeugt: 2026-12-17 durch ABSTRACTIONS_MANAGER.py

package main

import (
	"archive/zip"
	"crypto/sha256"
	"encoding/hex"
	"encoding/json"
	"flag"
	"fmt"
	"io"
	"os"
	"path/filepath"
	"sort"
	"strings"
)

var (
	root            string
	projectRoot     string
	excludedParts   = map[string]bool{
		"__pycache__":    true,
		".gradle":        true,
		".kotlin":        true,
		".cxx":           true,
		"build":          true,
		"DerivedData":    true,
		"xcuserdata":     true,
		"Pods":           true,
	}
)

func init() {
	exePath, err := os.Executable()
	if err != nil {
		panic(err)
	}
	root = filepath.Dir(filepath.Dir(exePath))
	projectRoot = filepath.Dir(root)
}

func addTree(archive *zip.Writer, source, prefix string) error {
	var files []string
	err := filepath.Walk(source, func(path string, info os.FileInfo, err error) error {
		if err != nil {
			return err
		}
		if !info.IsDir() {
			files = append(files, path)
		}
		return nil
	})
	if err != nil {
		return err
	}

	sort.Strings(files)

	for _, path := range files {
		rel, err := filepath.Rel(source, path)
		if err != nil {
			return err
		}

		// Check excluded parts
		parts := strings.Split(rel, string(filepath.Separator))
		excluded := false
		for _, part := range parts {
			if excludedParts[part] {
				excluded = true
				break
			}
		}
		if excluded {
			continue
		}

		// Skip .pyc and .aar files
		ext := strings.ToLower(filepath.Ext(path))
		if ext == ".pyc" || ext == ".aar" {
			continue
		}

		archivePath := filepath.Join(prefix, rel)
		// Normalize path separators to forward slashes
		archivePath = filepath.ToSlash(archivePath)

		info, err := os.Stat(path)
		if err != nil {
			return err
		}

		file, err := os.Open(path)
		if err != nil {
			return err
		}
		defer file.Close()

		// Create zip file header
		header := &zip.FileHeader{
			Name:               archivePath,
			Method:             zip.Deflate,
			CompressedSize64:   uint64(info.Size()),
			UncompressedSize64: uint64(info.Size()),
		}
		header.SetMode(0o644)
		if filepath.Base(path) == "gradlew" {
			header.SetMode(0o755)
		}
		header.SetModTime(os.UnixEpoch)

		writer, err := archive.CreateHeader(header)
		if err != nil {
			return err
		}

		_, err = io.Copy(writer, file)
		if err != nil {
			return err
		}
	}

	return nil
}

func sha256File(path string) (string, error) {
	file, err := os.Open(path)
	if err != nil {
		return "", err
	}
	defer file.Close()

	hash := sha256.New()
	if _, err := io.Copy(hash, file); err != nil {
		return "", err
	}

	return hex.EncodeToString(hash.Sum(nil)), nil
}

func main() {
	outputDir := flag.String("output-dir", "", "Output directory for artifacts")
	androidAPK := flag.String("android-apk", "", "Optional verified mockDebug or shazamDebug APK")
	androidSource := flag.String("android-source", filepath.Join(projectRoot, "mobile", "android"), "Verified Android source root")
	iosSource := flag.String("ios-source", filepath.Join(projectRoot, "mobile", "ios"), "Verified iOS source root")
	nativeSharedSource := flag.String("native-shared-source", filepath.Join(projectRoot, "mobile", "shared"), "Shared native audio source root")
	flag.Parse()

	if *outputDir == "" {
		fmt.Fprintln(os.Stderr, "Error: --output-dir is required")
		flag.Usage()
		os.Exit(1)
	}

	// Resolve paths
	outputDirAbs, err := filepath.Abs(*outputDir)
	if err != nil {
		fmt.Fprintf(os.Stderr, "Error resolving output-dir: %v\n", err)
		os.Exit(1)
	}

	if err := os.MkdirAll(outputDirAbs, 0o755); err != nil {
		fmt.Fprintf(os.Stderr, "Error creating output directory: %v\n", err)
		os.Exit(1)
	}

	// Load manifest
	manifestPath := filepath.Join(root, "browser-extension", "manifest.json")
	manifestData, err := os.ReadFile(manifestPath)
	if err != nil {
		fmt.Fprintf(os.Stderr, "Error reading manifest: %v\n", err)
		os.Exit(1)
	}

	var manifest map[string]interface{}
	if err := json.Unmarshal(manifestData, &manifest); err != nil {
		fmt.Fprintf(os.Stderr, "Error parsing manifest: %v\n", err)
		os.Exit(1)
	}

	version, ok := manifest["version"].(string)
	if !ok || version == "" {
		fmt.Fprintln(os.Stderr, "Error: version not found in manifest")
		os.Exit(1)
	}

	// Define output paths
	extensionZip := filepath.Join(outputDirAbs, fmt.Sprintf("tiktok-live-companion-extension-%s.zip", version))
	pluginZip := filepath.Join(outputDirAbs, fmt.Sprintf("tiktok-live-companion-plugin-%s.zip", version))
	serviceZip := filepath.Join(outputDirAbs, fmt.Sprintf("tiktok-live-companion-service-%s.zip", version))
	iosSourceZip := filepath.Join(outputDirAbs, fmt.Sprintf("tiktok-live-companion-ios-%s-source.zip", version))
	androidSourceZip := filepath.Join(outputDirAbs, fmt.Sprintf("tiktok-live-companion-android-%s-source.zip", version))
	androidAPKOut := filepath.Join(outputDirAbs, fmt.Sprintf("tiktok-live-companion-android-%s.apk", version))
	extensionDir := filepath.Join(outputDirAbs, fmt.Sprintf("tiktok-live-companion-extension-%s", version))
	checksumFile := filepath.Join(outputDirAbs, fmt.Sprintf("tiktok-live-companion-%s-SHA256.txt", version))

	// Validate extension directory path
	extensionDirAbs, err := filepath.Abs(extensionDir)
	if err != nil {
		fmt.Fprintf(os.Stderr, "Error resolving extension-dir: %v\n", err)
		os.Exit(1)
	}
	if !strings.HasPrefix(extensionDirAbs, outputDirAbs+string(filepath.Separator)) && extensionDirAbs != outputDirAbs {
		fmt.Fprintln(os.Stderr, "Refusing to package outside the requested output directory")
		os.Exit(1)
	}

	// Clean and copy extension directory
	if err := os.RemoveAll(extensionDir); err != nil {
		fmt.Fprintf(os.Stderr, "Error removing existing extension dir: %v\n", err)
		os.Exit(1)
	}

	if err := copyDir(filepath.Join(root, "browser-extension"), extensionDir); err != nil {
		fmt.Fprintf(os.Stderr, "Error copying browser-extension: %v\n", err)
		os.Exit(1)
	}

	if err := copyDir(filepath.Join(root, "companion-service"), filepath.Join(extensionDir, "companion-service")); err != nil {
		fmt.Fprintf(os.Stderr, "Error copying companion-service: %v\n", err)
		os.Exit(1)
	}

	// Write repair script
	repairScriptPath := filepath.Join(extensionDir, "Sprachdienst-reparieren.cmd")
	repairScript := "@echo off\r\ncall \"%~dp0companion-service\\Sprachdienst-reparieren.cmd\"\r\n"
	if err := os.WriteFile(repairScriptPath, []byte(repairScript), 0o644); err != nil {
		fmt.Fprintf(os.Stderr, "Error writing repair script: %v\n", err)
		os.Exit(1)
	}

	// Write package.json
	packageJSON := map[string]interface{}{
		"name":    "tiktok-live-companion-extension-package",
		"private": true,
		"version": version,
		"scripts": map[string]string{
			"setup":  "npm --prefix companion-service run setup --",
			"start":  "npm --prefix companion-service start",
			"test":   "npm --prefix companion-service test",
		},
	}
	packageJSONBytes, err := json.MarshalIndent(packageJSON, "", "  ")
	if err != nil {
		fmt.Fprintf(os.Stderr, "Error marshaling package.json: %v\n", err)
		os.Exit(1)
	}
	if err := os.WriteFile(filepath.Join(extensionDir, "package.json"), append(packageJSONBytes, '\n'), 0o644); err != nil {
		fmt.Fprintf(os.Stderr, "Error writing package.json: %v\n", err)
		os.Exit(1)
	}

	// Create extension zip
	extensionZipFile, err := os.Create(extensionZip)
	if err != nil {
		fmt.Fprintf(os.Stderr, "Error creating extension zip: %v\n", err)
		os.Exit(1)
	}
	defer extensionZipFile.Close()

	zipWriter := zip.NewWriter(extensionZipFile)
	if err := addTree(zipWriter, extensionDir, ""); err != nil {
		fmt.Fprintf(os.Stderr, "Error adding tree to extension zip: %v\n", err)
		os.Exit(1)
	}
	if err := zipWriter.Close(); err != nil {
		fmt.Fprintf(os.Stderr, "Error closing extension zip: %v\n", err)
		os.Exit(1)
	}

	// Create plugin zip
	pluginZipFile, err := os.Create(pluginZip)
	if err != nil {
		fmt.Fprintf(os.Stderr, "Error creating plugin zip: %v\n", err)
		os.Exit(1)
	}
	defer pluginZipFile.Close()

	zipWriter = zip.NewWriter(pluginZipFile)
	if err := addTree(zipWriter, root, "tiktok-live-companion"); err != nil {
		fmt.Fprintf(os.Stderr, "Error adding tree to plugin zip: %v\n", err)
		os.Exit(1)
	}
	if err := zipWriter.Close(); err != nil {
		fmt.Fprintf(os.Stderr, "Error closing plugin zip: %v\n", err)
		os.Exit(1)
	}

	// Create service zip
	serviceZipFile, err := os.Create(serviceZip)
	if err != nil {
		fmt.Fprintf(os.Stderr, "Error creating service zip: %v\n", err)
		os.Exit(1)
	}
	defer serviceZipFile.Close()

	zipWriter = zip.NewWriter(serviceZipFile)
	if err := addTree(zipWriter, filepath.Join(root, "companion-service"), ""); err != nil {
		fmt.Fprintf(os.Stderr, "Error adding tree to service zip: %v\n", err)
		os.Exit(1)
	}
	if err := zipWriter.Close(); err != nil {
		fmt.Fprintf(os.Stderr, "Error closing service zip: %v\n", err)
		os.Exit(1)
	}

	// Validate source directories
	iosSourceAbs, err := filepath.Abs(*iosSource)
	if err != nil {
		fmt.Fprintf(os.Stderr, "Error resolving ios-source: %v\n", err)
		os.Exit(1)
	}
	androidSourceAbs, err := filepath.Abs(*androidSource)
	if err != nil {
		fmt.Fprintf(os.Stderr, "Error resolving android-source: %v\n", err)
		os.Exit(1)
	}
	nativeSharedAbs, err := filepath.Abs(*nativeSharedSource)
	if err != nil {
		fmt.Fprintf(os.Stderr, "Error resolving native-shared-source: %v\n", err)
		os.Exit(1)
	}

	if _, err := os.Stat(iosSourceAbs); os.IsNotExist(err) {
		fmt.Fprintln(os.Stderr, "--ios-source must point to an existing directory")
		os.Exit(1)
	}
	if _, err := os.Stat(androidSourceAbs); os.IsNotExist(err) {
		fmt.Fprintln(os.Stderr, "--android-source must point to an existing directory")
		os.Exit(1)
	}

	// Check for required native header
	limiterHeader := filepath.Join(nativeSharedAbs, "native", "tlc_peak_limiter.h")
	if _, err := os.Stat(limiterHeader); os.IsNotExist(err) {
		fmt.Fprintln(os.Stderr, "Shared native limiter source is required for both mobile source packages")
		os.Exit(1)
	}

	// Create iOS source zip
	iosSourceZipFile, err := os.Create(iosSourceZip)
	if err != nil {
		fmt.Fprintf(os.Stderr, "Error creating iOS source zip: %v\n", err)
		os.Exit(1)
	}
	defer iosSourceZipFile.Close()

	zipWriter = zip.NewWriter(iosSourceZipFile)
	if err := addTree(zipWriter, iosSourceAbs, "TikTokLiveCompanion-iOS"); err != nil {
		fmt.Fprintf(os.Stderr, "Error adding tree to iOS source zip: %v\n", err)
		os.Exit(1)
	}
	if err := addTree(zipWriter, nativeSharedAbs, "shared"); err != nil {
		fmt.Fprintf(os.Stderr, "Error adding tree to iOS source zip (shared): %v\n", err)
		os.Exit(1)
	}
	if err := zipWriter.Close(); err != nil {
		fmt.Fprintf(os.Stderr, "Error closing iOS source zip: %v\n", err)
		os.Exit(1)
	}

	// Create Android source zip
	androidSourceZipFile, err := os.Create(androidSourceZip)
	if err != nil {
		fmt.Fprintf(os.Stderr, "Error creating Android source zip: %v\n", err)
		os.Exit(1)
	}
	defer androidSourceZipFile.Close()

	zipWriter = zip.NewWriter(androidSourceZipFile)
	if err := addTree(zipWriter, androidSourceAbs, "TikTokLiveCompanion-Android"); err != nil {
		fmt.Fprintf(os.Stderr, "Error adding tree to Android source zip: %v\n", err)
		os.Exit(1)
	}
	if err := addTree(zipWriter, nativeSharedAbs, "shared"); err != nil {
		fmt.Fprintf(os.Stderr, "Error adding tree to Android source zip (shared): %v\n", err)
		os.Exit(1)
	}
	if err := zipWriter.Close(); err != nil {
		fmt.Fprintf(os.Stderr, "Error closing Android source zip: %v\n", err)
		os.Exit(1)
	}

	// Copy Android APK if provided
	if *androidAPK != "" {
		sourceAPK, err := filepath.Abs(*androidAPK)
		if err != nil {
			fmt.Fprintf(os.Stderr, "Error resolving android-apk: %v\n", err)
			os.Exit(1)
		}

		if _, err := os.Stat(sourceAPK); os.IsNotExist(err) {
			fmt.Fprintln(os.Stderr, "--android-apk must point to an existing APK")
			os.Exit(1)
		}

		ext := strings.ToLower(filepath.Ext(sourceAPK))
		if ext != ".apk" {
			fmt.Fprintln(os.Stderr, "--android-apk must point to an existing APK")
			os.Exit(1)
		}

		if sourceAPK != androidAPKOut {
			if err := copyFile(sourceAPK, androidAPKOut); err != nil {
				fmt.Fprintf(os.Stderr, "Error copying APK: %v\n", err)
				os.Exit(1)
			}
		}
	}

	// Generate checksums
	artifacts := []string{extensionZip, pluginZip, serviceZip, iosSourceZip, androidSourceZip}
	if _, err := os.Stat(androidAPKOut); err == nil {
		artifacts = append(artifacts, androidAPKOut)
	}

	var checksums []string
	for _, artifact := range artifacts {
		hash, err := sha256File(artifact)
		if err != nil {
			fmt.Fprintf(os.Stderr, "Error computing checksum for %s: %v\n", artifact, err)
			os.Exit(1)
		}
		checksums = append(checksums, fmt.Sprintf("%s  %s", hash, filepath.Base(artifact)))
	}

	if err := os.WriteFile(checksumFile, []byte(strings.Join(checksums, "\n")+"\n"), 0o644); err != nil {
		fmt.Fprintf(os.Stderr, "Error writing checksum file: %v\n", err)
		os.Exit(1)
	}

	// Output JSON
	result := map[string]interface{}{
		"extension_dir":     extensionDirAbs,
		"extension_zip":     extensionZip,
		"plugin_zip":        pluginZip,
		"service_zip":       serviceZip,
		"ios_source_zip":    iosSourceZip,
		"android_source_zip": androidSourceZip,
		"android_apk":       androidAPKOut,
		"checksum_file":     checksumFile,
		"version":           version,
	}
	if _, err := os.Stat(androidAPKOut); os.IsNotExist(err) {
		result["android_apk"] = nil
	}

	resultJSON, err := json.MarshalIndent(result, "", "  ")
	if err != nil {
		fmt.Fprintf(os.Stderr, "Error marshaling result JSON: %v\n", err)
		os.Exit(1)
	}
	fmt.Println(string(resultJSON))
}

func copyDir(src, dst string) error {
	return filepath.Walk(src, func(path string, info os.FileInfo, err error) error {
		if err != nil {
			return err
		}

		rel, err := filepath.Rel(src, path)
		if err != nil {
			return err
		}

		if rel == "." {
			return nil
		}

		dstPath := filepath.Join(dst, rel)

		if info.IsDir() {
			return os.MkdirAll(dstPath, info.Mode())
		}

		return copyFile(path, dstPath)
	})
}

func copyFile(src, dst string) error {
	srcFile, err := os.Open(src)
	if err != nil {
		return err
	}
	defer srcFile.Close()

	dstFile, err := os.Create(dst)
	if err != nil {
		return err
	}
	defer dstFile.Close()

	if _, err := io.Copy(dstFile, srcFile); err != nil {
		return err
	}

	srcInfo, err := os.Stat(src)
	if err != nil {
		return err
	}

	return os.Chmod(dst, srcInfo.Mode())
}
