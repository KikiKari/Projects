<?php
// abstraction-provenance: {"artifact_sha256": "e05caffadbc10679881dc57e8d9df21d5c55eb0ae25ef9040fe17f39aecdaba6", "source_sha256": "77cc8fde29a4ad93f3c7c8d4466355db433ebed63eb31238663e5f9318d6debd", "target_language": "php"}
// package_artifacts.py — portiert nach php
// Quelle: python, Projects@TikTok-Live-Companion:plugin-source/scripts/package_artifacts.py
// auch in: Projects@TikTok-Live-Companion-Android:plugin-source/scripts/package_artifacts.py
// auch in: Projects@TikTok-Live-Companion-iOS:plugin-source/scripts/package_artifacts.py
// auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:plugin-source/scripts/package_artifacts.py
// Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py
class PackageArtifacts {
    private $root;
    private $projectRoot;
    private $excludedParts = ["__pycache__", ".gradle", ".kotlin", ".cxx", "build", "DerivedData", "xcuserdata", "Pods"];
    
    public function __construct() {
        $this->root = realpath(dirname(__FILE__) . "/../..");
        $this->projectRoot = dirname($this->root);
    }
    
    private function addTree($archive, $source, $prefix = "") {
        $iterator = new RecursiveIteratorIterator(
            new RecursiveDirectoryIterator($source, RecursiveDirectoryIterator::SKIP_DOTS),
            RecursiveIteratorIterator::SELF_FIRST
        );
        
        $files = [];
        foreach ($iterator as $file) {
            if ($file->isFile()) {
                $files[] = $file->getPathname();
            }
        }
        sort($files);
        
        foreach ($files as $filePath) {
            $file = new SplFileInfo($filePath);
            
            // Check excluded parts
            $relativePath = str_replace($source . DIRECTORY_SEPARATOR, "", $filePath);
            $pathParts = explode(DIRECTORY_SEPARATOR, $relativePath);
            
            $excluded = false;
            foreach ($pathParts as $part) {
                if (in_array($part, $this->excludedParts)) {
                    $excluded = true;
                    break;
                }
            }
            
            if ($excluded || in_array($file->getExtension(), ["pyc", "aar"])) {
                continue;
            }
            
            $archivePath = $prefix ? $prefix . "/" . $relativePath : $relativePath;
            $archivePath = str_replace("\\", "/", $archivePath); // Normalize to forward slashes
            
            $stat = stat($filePath);
            $entry = [
                "name" => $archivePath,
                "time" => mktime(0, 0, 0, 1, 1, 1980), // Fixed date
                "data" => file_get_contents($filePath)
            ];
            
            // Set permissions
            if (basename($filePath) === "gradlew") {
                $entry["perms"] = 0100755;
            } else {
                $entry["perms"] = 0100644;
            }
            
            $archive->addFromString($archivePath, $entry["data"]);
        }
    }
    
    public function run($argv) {
        // Parse arguments
        $args = [];
        for ($i = 1; $i < count($argv); $i++) {
            if (substr($argv[$i], 0, 2) === "--") {
                $key = substr($argv[$i], 2);
                if (isset($argv[$i+1]) && substr($argv[$i+1], 0, 1) !== "-") {
                    $args[$key] = $argv[$i+1];
                    $i++;
                } else {
                    $args[$key] = true;
                }
            }
        }
        
        if (!isset($args["output-dir"])) {
            die("Error: --output-dir is required\n");
        }
        
        $outputDir = realpath($args["output-dir"]) ?: $args["output-dir"];
        if (!is_dir($outputDir)) {
            mkdir($outputDir, 0755, true);
        }
        
        $manifest = json_decode(file_get_contents($this->root . "/browser-extension/manifest.json"), true);
        $version = $manifest["version"];
        
        $extensionZip = $outputDir . "/tiktok-live-companion-extension-" . $version . ".zip";
        $pluginZip = $outputDir . "/tiktok-live-companion-plugin-" . $version . ".zip";
        $serviceZip = $outputDir . "/tiktok-live-companion-service-" . $version . ".zip";
        $iosSourceZip = $outputDir . "/tiktok-live-companion-ios-" . $version . "-source.zip";
        $androidSourceZip = $outputDir . "/tiktok-live-companion-android-" . $version . "-source.zip";
        $androidApk = $outputDir . "/tiktok-live-companion-android-" . $version . ".apk";
        $extensionDir = $outputDir . "/tiktok-live-companion-extension-" . $version;
        $checksumFile = $outputDir . "/tiktok-live-companion-" . $version . "-SHA256.txt";
        
        $resolvedExtensionDir = realpath($extensionDir) ?: $extensionDir;
        if (dirname($resolvedExtensionDir) !== $outputDir) {
            die("Error: Refusing to package outside the requested output directory\n");
        }
        
        if (is_dir($extensionDir)) {
            $this->removeDirectory($extensionDir);
        }
        
        $this->copyDirectory($this->root . "/browser-extension", $extensionDir);
        $this->copyDirectory($this->root . "/companion-service", $extensionDir . "/companion-service");
        
        file_put_contents($extensionDir . "/Sprachdienst-reparieren.cmd", 
            "@echo off\r\ncall \"%~dp0companion-service\\Sprachdienst-reparieren.cmd\"\r\n");
        
        $packageJson = [
            "name" => "tiktok-live-companion-extension-package",
            "private" => true,
            "version" => $version,
            "scripts" => [
                "setup" => "npm --prefix companion-service run setup --",
                "start" => "npm --prefix companion-service start",
                "test" => "npm --prefix companion-service test"
            ]
        ];
        file_put_contents($extensionDir . "/package.json", json_encode($packageJson, JSON_PRETTY_PRINT | JSON_UNESCAPED_UNICODE) . "\n");
        
        // Create extension zip
        $zip = new ZipArchive();
        if ($zip->open($extensionZip, ZipArchive::CREATE | ZipArchive::OVERWRITE) === TRUE) {
            $this->addFilesToZip($zip, $extensionDir, "");
            $zip->close();
        }
        
        // Create plugin zip
        $zip = new ZipArchive();
        if ($zip->open($pluginZip, ZipArchive::CREATE | ZipArchive::OVERWRITE) === TRUE) {
            $this->addFilesToZip($zip, $this->root, "tiktok-live-companion");
            $zip->close();
        }
        
        // Create service zip
        $zip = new ZipArchive();
        if ($zip->open($serviceZip, ZipArchive::CREATE | ZipArchive::OVERWRITE) === TRUE) {
            $this->addFilesToZip($zip, $this->root . "/companion-service", "");
            $zip->close();
        }
        
        $iosSource = isset($args["ios-source"]) ? realpath($args["ios-source"]) : $this->projectRoot . "/mobile/ios";
        $androidSource = isset($args["android-source"]) ? realpath($args["android-source"]) : $this->projectRoot . "/mobile/android";
        
        if (!is_dir($iosSource) || !is_dir($androidSource)) {
            die("Error: --ios-source and --android-source must point to existing source directories\n");
        }
        
        $nativeShared = isset($args["native-shared-source"]) ? realpath($args["native-shared-source"]) : $this->projectRoot . "/mobile/shared";
        if (!file_exists($nativeShared . "/native/tlc_peak_limiter.h")) {
            die("Error: Shared native limiter source is required for both mobile source packages\n");
        }
        
        // Create iOS source zip
        $zip = new ZipArchive();
        if ($zip->open($iosSourceZip, ZipArchive::CREATE | ZipArchive::OVERWRITE) === TRUE) {
            $this->addFilesToZip($zip, $iosSource, "TikTokLiveCompanion-iOS");
            $this->addFilesToZip($zip, $nativeShared, "shared");
            $zip->close();
        }
        
        // Create Android source zip
        $zip = new ZipArchive();
        if ($zip->open($androidSourceZip, ZipArchive::CREATE | ZipArchive::OVERWRITE) === TRUE) {
            $this->addFilesToZip($zip, $androidSource, "TikTokLiveCompanion-Android");
            $this->addFilesToZip($zip, $nativeShared, "shared");
            $zip->close();
        }
        
        if (isset($args["android-apk"])) {
            $sourceApk = realpath($args["android-apk"]);
            if (!file_exists($sourceApk) || strtolower(pathinfo($sourceApk, PATHINFO_EXTENSION)) !== "apk") {
                die("Error: --android-apk must point to an existing APK\n");
            }
            if (realpath($sourceApk) !== realpath($androidApk)) {
                copy($sourceApk, $androidApk);
            }
        }
        
        $artifacts = [$extensionZip, $pluginZip, $serviceZip, $iosSourceZip, $androidSourceZip];
        if (file_exists($androidApk)) {
            $artifacts[] = $androidApk;
        }
        
        $checksums = [];
        foreach ($artifacts as $artifact) {
            $digest = hash_file("sha256", $artifact);
            $checksums[] = $digest . "  " . basename($artifact);
        }
        file_put_contents($checksumFile, implode("\n", $checksums) . "\n");
        
        $result = [
            "extension_dir" => $extensionDir,
            "extension_zip" => $extensionZip,
            "plugin_zip" => $pluginZip,
            "service_zip" => $serviceZip,
            "ios_source_zip" => $iosSourceZip,
            "android_source_zip" => $androidSourceZip,
            "android_apk" => file_exists($androidApk) ? $androidApk : null,
            "checksum_file" => $checksumFile,
            "version" => $version
        ];
        
        echo json_encode($result, JSON_PRETTY_PRINT | JSON_UNESCAPED_UNICODE) . "\n";
    }
    
    private function addFilesToZip($zip, $source, $prefix) {
        $iterator = new RecursiveIteratorIterator(
            new RecursiveDirectoryIterator($source, RecursiveDirectoryIterator::SKIP_DOTS),
            RecursiveIteratorIterator::SELF_FIRST
        );
        
        foreach ($iterator as $file) {
            $relativePath = str_replace($source . DIRECTORY_SEPARATOR, "", $file->getPathname());
            $relativePath = str_replace("\\", "/", $relativePath); // Normalize to forward slashes
            
            if ($file->isFile()) {
                // Skip excluded files
                $skip = false;
                $parts = explode("/", $relativePath);
                foreach ($parts as $part) {
                    if (in_array($part, $this->excludedParts)) {
                        $skip = true;
                        break;
                    }
                }
                
                if (!$skip && !in_array($file->getExtension(), ["pyc", "aar"])) {
                    $archivePath = $prefix ? $prefix . "/" . $relativePath : $relativePath;
                    $zip->addFile($file->getPathname(), $archivePath);
                }
            }
        }
    }
    
    private function removeDirectory($dir) {
        $files = array_diff(scandir($dir), ['.', '..']);
        foreach ($files as $file) {
            $path = $dir . DIRECTORY_SEPARATOR . $file;
            if (is_dir($path)) {
                $this->removeDirectory($path);
            } else {
                unlink($path);
            }
        }
        return rmdir($dir);
    }
    
    private function copyDirectory($src, $dst) {
        $dir = opendir($src);
        if (!is_dir($dst)) {
            mkdir($dst, 0755, true);
        }
        
        while (($file = readdir($dir)) !== false) {
            if ($file === '.' || $file === '..') {
                continue;
            }
            
            if (is_dir($src . DIRECTORY_SEPARATOR . $file)) {
                $this->copyDirectory($src . DIRECTORY_SEPARATOR . $file, $dst . DIRECTORY_SEPARATOR . $file);
            } else {
                copy($src . DIRECTORY_SEPARATOR . $file, $dst . DIRECTORY_SEPARATOR . $file);
            }
        }
        
        closedir($dir);
    }
}

// Run the script
$packager = new PackageArtifacts();
$packager->run($argv);
