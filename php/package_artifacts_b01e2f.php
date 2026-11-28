<?php
// abstraction-provenance: {"artifact_sha256": "0a19f280a0acaa483660cec7c64bc91ed93a5a04778f498df8d238b4069f3998", "source_sha256": "b01e2f07edfb8ddf536da2b96f6dbfe6fbd2dc368e850cf39570a33b70b84102", "target_language": "php"}
// package_artifacts.py — portiert nach php
// Quelle: python, Projects@vercel/install-and-configure-vercel-w-98sxlo:plugin-source/scripts/package_artifacts.py
// Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py
class PackageArtifacts
{
    private $root;
    private $projectRoot;
    private $excludedParts = ['__pycache__', '.gradle', '.kotlin', '.cxx', 'build', 'DerivedData', 'xcuserdata', 'Pods'];
    
    public function __construct()
    {
        $this->root = realpath(dirname(__FILE__) . '/../..');
        $this->projectRoot = dirname($this->root);
    }
    
    private function addTree($archive, $source, $prefix = '')
    {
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
        
        foreach ($files as $filepath) {
            $file = new SplFileInfo($filepath);
            
            // Check if any excluded part is in path
            $pathParts = explode(DIRECTORY_SEPARATOR, substr($filepath, strlen($source)));
            $hasExcludedPart = false;
            foreach ($pathParts as $part) {
                if (in_array($part, $this->excludedParts)) {
                    $hasExcludedPart = true;
                    break;
                }
            }
            
            if ($hasExcludedPart) {
                continue;
            }
            
            $extension = $file->getExtension();
            if (in_array($extension, ['pyc', 'aar'])) {
                continue;
            }
            
            $relative = substr($filepath, strlen($source) + 1);
            $archivePath = $prefix ? $prefix . '/' . $relative : $relative;
            $archivePath = str_replace('\\', '/', $archivePath);
            
            $stat = stat($filepath);
            $mtime = filemtime($filepath);
            $date = getdate($mtime);
            
            $isGradlew = basename($filepath) === 'gradlew';
            $mode = $isGradlew ? 0100755 : 0100644;
            
            $data = file_get_contents($filepath);
            $archive->addFromString($archivePath, $data);
        }
    }
    
    public function run($argv)
    {
        $args = $this->parseArgs($argv);
        
        if (!isset($args['output-dir'])) {
            throw new Exception("--output-dir is required");
        }
        
        $outputDir = rtrim($args['output-dir'], '/\\');
        if (!is_dir($outputDir)) {
            mkdir($outputDir, 0755, true);
        }
        $outputDir = realpath($outputDir);
        
        $manifest = json_decode(file_get_contents($this->root . '/browser-extension/manifest.json'), true);
        $version = $manifest['version'];
        
        $extensionZip = $outputDir . "/tiktok-live-companion-extension-{$version}.zip";
        $pluginZip = $outputDir . "/tiktok-live-companion-plugin-{$version}.zip";
        $serviceZip = $outputDir . "/tiktok-live-companion-service-{$version}.zip";
        $iosSourceZip = $outputDir . "/tiktok-live-companion-ios-{$version}-source.zip";
        $androidSourceZip = $outputDir . "/tiktok-live-companion-android-{$version}-source.zip";
        $androidApk = $outputDir . "/tiktok-live-companion-android-{$version}.apk";
        $extensionDir = $outputDir . "/tiktok-live-companion-extension-{$version}";
        $checksumFile = $outputDir . "/tiktok-live-companion-{$version}-SHA256.txt";
        
        if (realpath(dirname($extensionDir)) !== $outputDir) {
            throw new Exception("Refusing to package outside the requested output directory");
        }
        
        if (is_dir($extensionDir)) {
            $this->removeDirectory($extensionDir);
        }
        
        $this->copyDirectory($this->root . '/browser-extension', $extensionDir);
        $this->copyDirectory($this->root . '/companion-service', $extensionDir . '/companion-service');
        
        file_put_contents(
            $extensionDir . '/Sprachdienst-reparieren.cmd',
            "@echo off\r\ncall \"%~dp0companion-service\\Sprachdienst-reparieren.cmd\"\r\n"
        );
        
        $packageJson = [
            'name' => 'tiktok-live-companion-extension-package',
            'private' => true,
            'version' => $version,
            'scripts' => [
                'setup' => 'npm --prefix companion-service run setup --',
                'start' => 'npm --prefix companion-service start',
                'test' => 'npm --prefix companion-service test'
            ]
        ];
        file_put_contents(
            $extensionDir . '/package.json',
            json_encode($packageJson, JSON_PRETTY_PRINT | JSON_UNESCAPED_UNICODE) . "\n"
        );
        
        // Create extension zip
        $archive = new ZipArchive();
        $archive->open($extensionZip, ZipArchive::CREATE | ZipArchive::OVERWRITE);
        $this->addTree($archive, $extensionDir);
        $archive->close();
        
        // Create plugin zip
        $archive = new ZipArchive();
        $archive->open($pluginZip, ZipArchive::CREATE | ZipArchive::OVERWRITE);
        $this->addTree($archive, $this->root, 'tiktok-live-companion');
        $archive->close();
        
        // Create service zip
        $archive = new ZipArchive();
        $archive->open($serviceZip, ZipArchive::CREATE | ZipArchive::OVERWRITE);
        $this->addTree($archive, $this->root . '/companion-service');
        $archive->close();
        
        $iosSource = isset($args['ios-source']) ? realpath($args['ios-source']) : 
                     realpath($this->projectRoot . '/mobile/ios');
        $androidSource = isset($args['android-source']) ? realpath($args['android-source']) : 
                         realpath($this->projectRoot . '/mobile/android');
                         
        if (!is_dir($iosSource) || !is_dir($androidSource)) {
            throw new Exception("--ios-source and --android-source must point to existing source directories");
        }
        
        $nativeShared = isset($args['native-shared-source']) ? realpath($args['native-shared-source']) : 
                       realpath($this->projectRoot . '/mobile/shared');
                       
        if (!file_exists($nativeShared . '/native/tlc_peak_limiter.h')) {
            throw new Exception("Shared native limiter source is required for both mobile source packages");
        }
        
        // Create iOS source zip
        $archive = new ZipArchive();
        $archive->open($iosSourceZip, ZipArchive::CREATE | ZipArchive::OVERWRITE);
        $this->addTree($archive, $iosSource, 'TikTokLiveCompanion-iOS');
        $this->addTree($archive, $nativeShared, 'shared');
        $archive->close();
        
        // Create Android source zip
        $archive = new ZipArchive();
        $archive->open($androidSourceZip, ZipArchive::CREATE | ZipArchive::OVERWRITE);
        $this->addTree($archive, $androidSource, 'TikTokLiveCompanion-Android');
        $this->addTree($archive, $nativeShared, 'shared');
        $archive->close();
        
        if (isset($args['android-apk'])) {
            $sourceApk = realpath($args['android-apk']);
            if (!$sourceApk || strtolower(pathinfo($sourceApk, PATHINFO_EXTENSION)) !== 'apk') {
                throw new Exception("--android-apk must point to an existing APK");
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
            $digest = hash_file('sha256', $artifact);
            $basename = basename($artifact);
            $checksums[] = "{$digest}  {$basename}";
        }
        file_put_contents($checksumFile, implode("\n", $checksums) . "\n");
        
        $result = [
            'extension_dir' => realpath($extensionDir),
            'extension_zip' => realpath($extensionZip),
            'plugin_zip' => realpath($pluginZip),
            'service_zip' => realpath($serviceZip),
            'ios_source_zip' => realpath($iosSourceZip),
            'android_source_zip' => realpath($androidSourceZip),
            'android_apk' => file_exists($androidApk) ? realpath($androidApk) : null,
            'checksum_file' => realpath($checksumFile),
            'version' => $version
        ];
        
        echo json_encode($result, JSON_UNESCAPED_UNICODE);
    }
    
    private function parseArgs($argv)
    {
        $args = [];
        for ($i = 1; $i < count($argv); $i++) {
            $arg = $argv[$i];
            if (strpos($arg, '--') === 0) {
                $key = substr($arg, 2);
                if ($i + 1 < count($argv) && strpos($argv[$i + 1], '--') !== 0) {
                    $args[$key] = $argv[$i + 1];
                    $i++;
                } else {
                    $args[$key] = true;
                }
            }
        }
        return $args;
    }
    
    private function removeDirectory($dir)
    {
        if (!is_dir($dir)) {
            return;
        }
        
        $files = array_diff(scandir($dir), ['.', '..']);
        foreach ($files as $file) {
            $path = $dir . DIRECTORY_SEPARATOR . $file;
            if (is_dir($path)) {
                $this->removeDirectory($path);
            } else {
                unlink($path);
            }
        }
        rmdir($dir);
    }
    
    private function copyDirectory($src, $dst)
    {
        if (!is_dir($dst)) {
            mkdir($dst, 0755, true);
        }
        
        $files = array_diff(scandir($src), ['.', '..']);
        foreach ($files as $file) {
            $srcPath = $src . DIRECTORY_SEPARATOR . $file;
            $dstPath = $dst . DIRECTORY_SEPARATOR . $file;
            
            if (is_dir($srcPath)) {
                $this->copyDirectory($srcPath, $dstPath);
            } else {
                copy($srcPath, $dstPath);
            }
        }
    }
}

try {
    $packager = new PackageArtifacts();
    $packager->run($argv);
} catch (Exception $e) {
    fwrite(STDERR, "Error: " . $e->getMessage() . "\n");
    exit(1);
}
