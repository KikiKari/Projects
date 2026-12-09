// abstraction-provenance: {"artifact_sha256": "a22011092e5c52b2f1f62cbeb7a0fc3fcb4a8c9d910db363e8d008bcf09ba97f", "source_sha256": "b01e2f07edfb8ddf536da2b96f6dbfe6fbd2dc368e850cf39570a33b70b84102", "target_language": "go"}
// package_artifacts.py — portiert nach go
// Quelle: python, Projects@vercel/install-and-configure-vercel-w-98sxlo:plugin-source/scripts/package_artifacts.py
// Erzeugt: 2026-12-09 durch ABSTRACTIONS_MANAGER.py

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
	root           string
	projectRoot    string
	excludedParts  = map[string]bool{
		"__pycache__": true, ".gradle": true, ".kotlin": true, ".cxx": true,
		"build": true, "DerivedData": true, "xcuserdata": true, "Pods": true,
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

		// Skip excluded parts
		parts := strings.Split(rel, string(filepath.Separator))
		skip := false
		for _, part := range parts {
			if excludedParts[part] {
				skip = true
				break
			}
		}
		if skip {
			continue
		}

		ext := filepath.Ext(path)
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

		// Create zip entry
		f, err := os.Open(path)
		if err != nil {
			return err
		}
		defer f.Close()

		w, err := archive.CreateHeader(&zip.FileHeader{
			Name:               archivePath,
			Method:             zip.Deflate,
			CompressedSize64:   uint64(info.Size()),
			UncompressedSize64: uint64(info.Size()),
			ModifiedTime:       uint16((1980 << 9) | (1 << 5) | 1),
			ModifiedDate:       uint16(1),
		})
		if err != nil {
			return err
		}

		// Set permissions
		mode := info.Mode()
		if info.Name() == "gradlew" {
			mode |= 0o111
		}
		// Convert Unix permissions to zip external attributes
		externalAttr := uint32(mode) << 16
		w.SetExternalAttributes(externalAttr)

		_, err = io.Copy(w, f)
		if err != nil {
			return err
		}
	}

	return nil
}

func sha256File(path string) (string, error) {
	f, err := os.Open(path)
	if err != nil {
		return "", err
	}
	defer f.Close()

	h := sha256.New()
	if _, err := io.Copy(h, f); err != nil {
		return "", err
	}
	return hex.EncodeToString(h.Sum(nil)), nil
}

func main() {
	outputDir := flag.String("output-dir", "", "Output directory for artifacts")
	androidAPK := flag.String("android-apk", "", "Optional verified mockDebug or shazamDebug APK")
	androidSource := flag.String("android-source", filepath.Join(projectRoot, "mobile", "android"), "Verified Android source root")
	iosSource := flag.String("ios-source", filepath.Join(projectRoot, "mobile", "ios"), "Verified iOS source root")
	nativeSharedSource := flag.String("native-shared-source", filepath.Join(projectRoot, "mobile", "shared"), "Shared native audio source root")
	flag.Parse()

	if *outputDir == "" {
		fmt.Fprintln(os.Stderr, "error: --output-dir is required")
		flag.Usage()
		os.Exit(1)
	}

	// Resolve paths
	outputDirAbs, err := filepath.Abs(*outputDir)
	if err != nil {
		fmt.Fprintf(os.Stderr, "error resolving output-dir: %v\n", err)
		os.Exit(1)
	}
	if err := os.MkdirAll(outputDirAbs, 0o755); err != nil {
		fmt.Fprintf(os.Stderr, "error creating output directory: %v\n", err)
		os.Exit(1)
	}

	// Load manifest
	manifestPath := filepath.Join(root, "browser-extension", "manifest.json")
	manifestData, err := os.ReadFile(manifestPath)
	if err != nil {
		fmt.Fprintf(os.Stderr, "error reading manifest: %v\n", err)
		os.Exit(1)
	}

	var manifest map[string]interface{}
	if err := json.Unmarshal(manifestData, &manifest); err != nil {
		fmt.Fprintf(os.Stderr, "error parsing manifest: %v\n", err)
		os.Exit(1)
	}

	version, ok := manifest["version"].(string)
	if !ok {
		fmt.Fprintln(os.Stderr, "error: version not found in manifest")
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
		fmt.Fprintf(os.Stderr, "error resolving extension-dir: %v\n", err)
		os.Exit(1)
	}
	if !strings.HasPrefix(extensionDirAbs, outputDirAbs) {
		fmt.Fprintln(os.Stderr, "error: refusing to package outside the requested output directory")
		os.Exit(1)
	}

	// Clean and copy extension directory
	if err := os.RemoveAll(extensionDir); err != nil {
		fmt.Fprintf(os.Stderr, "error removing existing extension dir: %v\n", err)
		os.Exit(1)
	}

	if err := copyDir(filepath.Join(root, "browser-extension"), extensionDir); err != nil {
		fmt.Fprintf(os.Stderr, "error copying browser-extension: %v\n", err)
		os.Exit(1)
	}

	if err := copyDir(filepath.Join(root, "companion-service"), filepath.Join(extensionDir, "companion-service")); err != nil {
		fmt.Fprintf(os.Stderr, "error copying companion-service: %v\n", err)
		os.Exit(1)
	}

	// Write repair script
	repairScriptPath := filepath.Join(extensionDir, "Sprachdienst-reparieren.cmd")
	repairScript := "@echo off\r\ncall \"%~dp0companion-service\\Sprachdienst-reparieren.cmd\"\r\n"
	if err := os.WriteFile(repairScriptPath, []byte(repairScript), 0o644); err != nil {
		fmt.Fprintf(os.Stderr, "error writing repair script: %v\n", err)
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
		fmt.Fprintf(os.Stderr, "error marshaling package.json: %v\n", err)
		os.Exit(1)
	}
	if err := os.WriteFile(filepath.Join(extensionDir, "package.json"), append(packageJSONBytes, '\n'), 0o644); err != nil {
		fmt.Fprintf(os.Stderr, "error writing package.json: %v\n", err)
		os.Exit(1)
	}

	// Create extension zip
	{
		f, err := os.Create(extensionZip)
		if err != nil {
			fmt.Fprintf(os.Stderr, "error creating extension zip: %v\n", err)
			os.Exit(1)
		}
		defer f.Close()
		w := zip.NewWriter(f)
		defer w.Close()
		if err := addTree(w, extensionDir, ""); err != nil {
			fmt.Fprintf(os.Stderr, "error adding extension tree: %v\n", err)
			os.Exit(1)
		}
	}

	// Create plugin zip
	{
		f, err := os.Create(pluginZip)
		if err != nil {
			fmt.Fprintf(os.Stderr, "error creating plugin zip: %v\n", err)
			os.Exit(1)
		}
		defer f.Close()
		w := zip.NewWriter(f)
		defer w.Close()
		if err := addTree(w, root, "tiktok-live-companion"); err != nil {
			fmt.Fprintf(os.Stderr, "error adding plugin tree: %v\n", err)
			os.Exit(1)
		}
	}

	// Create service zip
	{
		f, err := os.Create(serviceZip)
		if err != nil {
			fmt.Fprintf(os.Stderr, "error creating service zip: %v\n", err)
			os.Exit(1)
		}
		defer f.Close()
		w := zip.NewWriter(f)
		defer w.Close()
		if err := addTree(w, filepath.Join(root, "companion-service"), ""); err != nil {
			fmt.Fprintf(os.Stderr, "error adding service tree: %v\n", err)
			os.Exit(1)
		}
	}

	// Validate source directories
	iosSourceAbs, err := filepath.Abs(*iosSource)
	if err != nil {
		fmt.Fprintf(os.Stderr, "error resolving ios-source: %v\n", err)
		os.Exit(1)
	}
	androidSourceAbs, err := filepath.Abs(*androidSource)
	if err != nil {
		fmt.Fprintf(os.Stderr, "error resolving android-source: %v\n", err)
		os.Exit(1)
	}
	nativeSharedAbs, err := filepath.Abs(*nativeSharedSource)
	if err != nil {
		fmt.Fprintf(os.Stderr, "error resolving native-shared-source: %v\n", err)
		os.Exit(1)
	}

	if _, err := os.Stat(iosSourceAbs); os.IsNotExist(err) {
		fmt.Fprintln(os.Stderr, "error: --ios-source must point to an existing directory")
		os.Exit(1)
	}
	if _, err := os.Stat(androidSourceAbs); os.IsNotExist(err) {
		fmt.Fprintln(os.Stderr, "error: --android-source must point to an existing directory")
		os.Exit(1)
	}

	// Check for required native header
	limiterHeader := filepath.Join(nativeSharedAbs, "native", "tlc_peak_limiter.h")
	if _, err := os.Stat(limiterHeader); os.IsNotExist(err) {
		fmt.Fprintln(os.Stderr, "error: Shared native limiter source is required for both mobile source packages")
		os.Exit(1)
	}

	// Create iOS source zip
	{
		f, err := os.Create(iosSourceZip)
		if err != nil {
			fmt.Fprintf(os.Stderr, "error creating iOS source zip: %v\n", err)
			os.Exit(1)
		}
		defer f.Close()
		w := zip.NewWriter(f)
		defer w.Close()
		if err := addTree(w, iosSourceAbs, "TikTokLiveCompanion-iOS"); err != nil {
			fmt.Fprintf(os.Stderr, "error adding iOS source tree: %v\n", err)
			os.Exit(1)
		}
		if err := addTree(w, nativeSharedAbs, "shared"); err != nil {
			fmt.Fprintf(os.Stderr, "error adding shared source tree: %v\n", err)
			os.Exit(1)
		}
	}

	// Create Android source zip
	{
		f, err := os.Create(androidSourceZip)
		if err != nil {
			fmt.Fprintf(os.Stderr, "error creating Android source zip: %v\n", err)
			os.Exit(1)
		}
		defer f.Close()
		w := zip.NewWriter(f)
		defer w.Close()
		if err := addTree(w, androidSourceAbs, "TikTokLiveCompanion-Android"); err != nil {
			fmt.Fprintf(os.Stderr, "error adding Android source tree: %v\n", err)
			os.Exit(1)
		}
		if err := addTree(w, nativeSharedAbs, "shared"); err != nil {
			fmt.Fprintf(os.Stderr, "error adding shared source tree: %v\n", err)
			os.Exit(1)
		}
	}

	// Copy Android APK if provided
	if *androidAPK != "" {
		sourceAPK, err := filepath.Abs(*androidAPK)
		if err != nil {
			fmt.Fprintf(os.Stderr, "error resolving android-apk: %v\n", err)
			os.Exit(1)
		}
		if _, err := os.Stat(sourceAPK); os.IsNotExist(err) {
			fmt.Fprintln(os.Stderr, "error: --android-apk must point to an existing APK")
			os.Exit(1)
		}
		if filepath.Ext(sourceAPK) != ".apk" {
			fmt.Fprintln(os.Stderr, "error: --android-apk must point to an existing APK")
			os.Exit(1)
		}
		if sourceAPK != androidAPKOut {
			if err := copyFile(sourceAPK, androidAPKOut); err != nil {
				fmt.Fprintf(os.Stderr, "error copying APK: %v\n", err)
				os.Exit(1)
			}
		}
	}

	// Collect artifacts and compute checksums
	artifacts := []string{extensionZip, pluginZip, serviceZip, iosSourceZip, androidSourceZip}
	if _, err := os.Stat(androidAPKOut); err == nil {
		artifacts = append(artifacts, androidAPKOut)
	}

	var checksums []string
	for _, artifact := range artifacts {
		hash, err := sha256File(artifact)
		if err != nil {
			fmt.Fprintf(os.Stderr, "error computing checksum for %s: %v\n", artifact, err)
			os.Exit(1)
		}
		checksums = append(checksums, fmt.Sprintf("%s  %s", hash, filepath.Base(artifact)))
	}

	if err := os.WriteFile(checksumFile, []byte(strings.Join(checksums, "\n")+"\n"), 0o644); err != nil {
		fmt.Fprintf(os.Stderr, "error writing checksum file: %v\n", err)
		os.Exit(1)
	}

	// Output JSON result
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
		fmt.Fprintf(os.Stderr, "error marshaling result JSON: %v\n", err)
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
	in, err := os.Open(src)
	if err != nil {
		return err
	}
	defer in.Close()

	if err := os.MkdirAll(filepath.Dir(dst), 0o755); err != nil {
		return err
	}

	out, err := os.Create(dst)
	if err != nil {
		return err
	}
	defer out.Close()

	_, err = io.Copy(out, in)
	if err != nil {
		return err
	}

	info, err := os.Stat(src)
	if err != nil {
		return err
	}
	return os.Chmod(dst, info.Mode())
}
