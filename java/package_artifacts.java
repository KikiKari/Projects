// abstraction-provenance: {"artifact_sha256": "896279e96a2c16604de1086f79218ab16769dc8c9877a1e4a1df7b8831ee3776", "source_sha256": "77cc8fde29a4ad93f3c7c8d4466355db433ebed63eb31238663e5f9318d6debd", "target_language": "java"}
// package_artifacts.py — portiert nach java
// Quelle: python, Projects@TikTok-Live-Companion:plugin-source/scripts/package_artifacts.py
// auch in: Projects@TikTok-Live-Companion-Android:plugin-source/scripts/package_artifacts.py
// auch in: Projects@TikTok-Live-Companion-iOS:plugin-source/scripts/package_artifacts.py
// auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:plugin-source/scripts/package_artifacts.py
// Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

import java.io.*;
import java.nio.file.*;
import java.nio.file.attribute.PosixFilePermission;
import java.security.MessageDigest;
import java.util.*;
import java.util.zip.*;

public class PackageArtifacts {
    private static final Set<String> EXCLUDED_PARTS = new HashSet<>(Arrays.asList(
        "__pycache__", ".gradle", ".kotlin", ".cxx", "build", "DerivedData", "xcuserdata", "Pods"
    ));
    
    private static final Path ROOT = Paths.get("").toAbsolutePath().getParent();
    private static final Path PROJECT_ROOT = ROOT.getParent();
    
    public static void main(String[] args) throws Exception {
        // Parse arguments
        Map<String, String> parsedArgs = parseArguments(args);
        
        Path outputDir = Paths.get(parsedArgs.get("--output-dir")).toAbsolutePath();
        Files.createDirectories(outputDir);
        
        Path androidApkArg = parsedArgs.containsKey("--android-apk") ? 
            Paths.get(parsedArgs.get("--android-apk")) : null;
        Path androidSource = Paths.get(parsedArgs.getOrDefault("--android-source",
            PROJECT_ROOT.resolve("mobile").resolve("android").toString()));
        Path iosSource = Paths.get(parsedArgs.getOrDefault("--ios-source",
            PROJECT_ROOT.resolve("mobile").resolve("ios").toString()));
        Path nativeSharedSource = Paths.get(parsedArgs.getOrDefault("--native-shared-source",
            PROJECT_ROOT.resolve("mobile").resolve("shared").toString()));
            
        // Read manifest and get version
        Path manifestPath = ROOT.resolve("browser-extension").resolve("manifest.json");
        String manifestContent = new String(Files.readAllBytes(manifestPath));
        // Simple JSON parsing - in real code you'd use a proper JSON library
        String version = extractVersionFromManifest(manifestContent);
        
        Path extensionZip = outputDir.resolve("tiktok-live-companion-extension-" + version + ".zip");
        Path pluginZip = outputDir.resolve("tiktok-live-companion-plugin-" + version + ".zip");
        Path serviceZip = outputDir.resolve("tiktok-live-companion-service-" + version + ".zip");
        Path iosSourceZip = outputDir.resolve("tiktok-live-companion-ios-" + version + "-source.zip");
        Path androidSourceZip = outputDir.resolve("tiktok-live-companion-android-" + version + "-source.zip");
        Path androidApk = outputDir.resolve("tiktok-live-companion-android-" + version + ".apk");
        Path extensionDir = outputDir.resolve("tiktok-live-companion-extension-" + version);
        Path checksumFile = outputDir.resolve("tiktok-live-companion-" + version + "-SHA256.txt");
        
        // Validate paths
        if (!extensionDir.getParent().equals(outputDir)) {
            throw new RuntimeException("Refusing to package outside the requested output directory");
        }
        
        // Clean and copy directories
        if (Files.exists(extensionDir)) {
            deleteRecursively(extensionDir);
        }
        
        copyRecursively(ROOT.resolve("browser-extension"), extensionDir);
        copyRecursively(ROOT.resolve("companion-service"), extensionDir.resolve("companion-service"));
        
        // Write batch file
        String batchContent = "@echo off\r\ncall \"%~dp0companion-service\\Sprachdienst-reparieren.cmd\"\r\n";
        Files.write(extensionDir.resolve("Sprachdienst-reparieren.cmd"), 
                   batchContent.getBytes("UTF-8"));
        
        // Write package.json
        String packageJson = "{\n" +
            "  \"name\": \"tiktok-live-companion-extension-package\",\n" +
            "  \"private\": true,\n" +
            "  \"version\": \"" + version + "\",\n" +
            "  \"scripts\": {\n" +
            "    \"setup\": \"npm --prefix companion-service run setup --\",\n" +
            "    \"start\": \"npm --prefix companion-service start\",\n" +
            "    \"test\": \"npm --prefix companion-service test\"\n" +
            "  }\n" +
            "}\n";
        Files.write(extensionDir.resolve("package.json"), packageJson.getBytes("UTF-8"));
        
        // Create zip files
        try (ZipOutputStream zos = new ZipOutputStream(new FileOutputStream(extensionZip.toFile()))) {
            zos.setLevel(9);
            addTree(zos, extensionDir, "");
        }
        
        try (ZipOutputStream zos = new ZipOutputStream(new FileOutputStream(pluginZip.toFile()))) {
            zos.setLevel(9);
            addTree(zos, ROOT, "tiktok-live-companion");
        }
        
        try (ZipOutputStream zos = new ZipOutputStream(new FileOutputStream(serviceZip.toFile()))) {
            zos.setLevel(9);
            addTree(zos, ROOT.resolve("companion-service"), "");
        }
        
        // Validate source directories
        if (!Files.isDirectory(iosSource) || !Files.isDirectory(androidSource)) {
            throw new RuntimeException("--ios-source and --android-source must point to existing source directories");
        }
        
        Path limiterHeader = nativeSharedSource.resolve("native").resolve("tlc_peak_limiter.h");
        if (!Files.isRegularFile(limiterHeader)) {
            throw new RuntimeException("Shared native limiter source is required for both mobile source packages");
        }
        
        try (ZipOutputStream zos = new ZipOutputStream(new FileOutputStream(iosSourceZip.toFile()))) {
            zos.setLevel(9);
            addTree(zos, iosSource, "TikTokLiveCompanion-iOS");
            addTree(zos, nativeSharedSource, "shared");
        }
        
        try (ZipOutputStream zos = new ZipOutputStream(new FileOutputStream(androidSourceZip.toFile()))) {
            zos.setLevel(9);
            addTree(zos, androidSource, "TikTokLiveCompanion-Android");
            addTree(zos, nativeSharedSource, "shared");
        }
        
        // Handle APK
        if (androidApkArg != null) {
            Path sourceApk = androidApkArg.toAbsolutePath();
            if (!Files.isRegularFile(sourceApk) || 
                !sourceApk.toString().toLowerCase().endsWith(".apk")) {
                throw new RuntimeException("--android-apk must point to an existing APK");
            }
            if (!sourceApk.equals(androidApk.toAbsolutePath())) {
                Files.copy(sourceApk, androidApk, StandardCopyOption.REPLACE_EXISTING);
            }
        }
        
        // Calculate checksums
        List<Path> artifacts = Arrays.asList(extensionZip, pluginZip, serviceZip, iosSourceZip, androidSourceZip);
        if (Files.exists(androidApk)) {
            artifacts = new ArrayList<>(artifacts);
            artifacts.add(androidApk);
        }
        
        List<String> checksums = new ArrayList<>();
        for (Path artifact : artifacts) {
            byte[] fileBytes = Files.readAllBytes(artifact);
            String digest = bytesToHex(MessageDigest.getInstance("SHA-256").digest(fileBytes));
            checksums.add(digest + "  " + artifact.getFileName());
        }
        Files.write(checksumFile, checksums, java.nio.charset.StandardCharsets.UTF_8);
        
        // Output result
        System.out.println("{");
        System.out.println("  \"extension_dir\": \"" + extensionDir.toAbsolutePath() + "\",");
        System.out.println("  \"extension_zip\": \"" + extensionZip.toAbsolutePath() + "\",");
        System.out.println("  \"plugin_zip\": \"" + pluginZip.toAbsolutePath() + "\",");
        System.out.println("  \"service_zip\": \"" + serviceZip.toAbsolutePath() + "\",");
        System.out.println("  \"ios_source_zip\": \"" + iosSourceZip.toAbsolutePath() + "\",");
        System.out.println("  \"android_source_zip\": \"" + androidSourceZip.toAbsolutePath() + "\",");
        System.out.println("  \"android_apk\": \"" + (Files.exists(androidApk) ? androidApk.toAbsolutePath() : "null") + "\",");
        System.out.println("  \"checksum_file\": \"" + checksumFile.toAbsolutePath() + "\",");
        System.out.println("  \"version\": \"" + version + "\"");
        System.out.println("}");
    }
    
    private static void addTree(ZipOutputStream zos, Path source, String prefix) throws IOException {
        Files.walk(source)
            .filter(Files::isRegularFile)
            .filter(path -> !shouldExcludePath(path))
            .filter(path -> !path.toString().endsWith(".pyc"))
            .filter(path -> !path.toString().endsWith(".aar"))
            .sorted()
            .forEach(path -> {
                try {
                    Path relative = source.relativize(path);
                    String entryName = prefix.isEmpty() ? relative.toString() : 
                        prefix + "/" + relative.toString();
                    entryName = entryName.replace('\\', '/');
                    
                    ZipEntry entry = new ZipEntry(entryName);
                    entry.setTime(315532800000L); // 1980-01-01 00:00:00
                    
                    if (path.getFileName().toString().equals("gradlew")) {
                        entry.setUnixMode(0100755);
                    } else {
                        entry.setUnixMode(0100644);
                    }
                    
                    zos.putNextEntry(entry);
                    Files.copy(path, zos);
                    zos.closeEntry();
                } catch (IOException e) {
                    throw new RuntimeException(e);
                }
            });
    }
    
    private static boolean shouldExcludePath(Path path) {
        for (Path part : path) {
            if (EXCLUDED_PARTS.contains(part.toString())) {
                return true;
            }
        }
        return false;
    }
    
    private static Map<String, String> parseArguments(String[] args) {
        Map<String, String> result = new HashMap<>();
        for (int i = 0; i < args.length; i++) {
            if (args[i].startsWith("--")) {
                if (i + 1 < args.length && !args[i+1].startsWith("--")) {
                    result.put(args[i], args[i+1]);
                    i++;
                } else {
                    result.put(args[i], "");
                }
            }
        }
        return result;
    }
    
    private static String extractVersionFromManifest(String content) {
        // Very simple extraction - in real code use proper JSON parsing
        int start = content.indexOf("\"version\"");
        if (start == -1) return "unknown";
        start = content.indexOf(":", start);
        if (start == -1) return "unknown";
        int end = content.indexOf(",", start);
        if (end == -1) end = content.indexOf("}", start);
        String version = content.substring(start + 1, end).trim();
        if (version.startsWith("\"") && version.endsWith("\"")) {
            version = version.substring(1, version.length() - 1);
        }
        return version;
    }
    
    private static void copyRecursively(Path source, Path target) throws IOException {
        Files.walk(source)
            .forEach(path -> {
                try {
                    Path targetPath = target.resolve(source.relativize(path));
                    if (Files.isDirectory(path)) {
                        Files.createDirectories(targetPath);
                    } else {
                        Files.copy(path, targetPath);
                    }
                } catch (IOException e) {
                    throw new RuntimeException(e);
                }
            });
    }
    
    private static void deleteRecursively(Path path) throws IOException {
        if (Files.isDirectory(path)) {
            Files.list(path).forEach(child -> {
                try {
                    deleteRecursively(child);
                } catch (IOException e) {
                    throw new RuntimeException(e);
                }
            });
        }
        Files.deleteIfExists(path);
    }
    
    private static String bytesToHex(byte[] bytes) {
        StringBuilder sb = new StringBuilder();
        for (byte b : bytes) {
            sb.append(String.format("%02x", b));
        }
        return sb.toString();
    }
}
