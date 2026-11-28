// abstraction-provenance: {"artifact_sha256": "97fed3fb6d2b70465283fe4737b78d49c7508d700878a1735cbe8220047b3223", "source_sha256": "b01e2f07edfb8ddf536da2b96f6dbfe6fbd2dc368e850cf39570a33b70b84102", "target_language": "java"}
// package_artifacts.py — portiert nach java
// Quelle: python, Projects@vercel/install-and-configure-vercel-w-98sxlo:plugin-source/scripts/package_artifacts.py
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
    
    private static final Path ROOT = Paths.get("").toAbsolutePath();
    private static final Path PROJECT_ROOT = ROOT.getParent();
    
    public static void main(String[] args) throws Exception {
        // Parse arguments
        Map<String, String> parsedArgs = parseArguments(args);
        
        Path outputDir = Paths.get(parsedArgs.get("--output-dir")).toAbsolutePath();
        Files.createDirectories(outputDir);
        
        Path androidApkArg = parsedArgs.containsKey("--android-apk") ? 
            Paths.get(parsedArgs.get("--android-apk")).toAbsolutePath() : null;
            
        Path androidSource = parsedArgs.containsKey("--android-source") ? 
            Paths.get(parsedArgs.get("--android-source")).toAbsolutePath() : 
            PROJECT_ROOT.resolve("mobile").resolve("android");
            
        Path iosSource = parsedArgs.containsKey("--ios-source") ? 
            Paths.get(parsedArgs.get("--ios-source")).toAbsolutePath() : 
            PROJECT_ROOT.resolve("mobile").resolve("ios");
            
        Path nativeSharedSource = parsedArgs.containsKey("--native-shared-source") ? 
            Paths.get(parsedArgs.get("--native-shared-source")).toAbsolutePath() : 
            PROJECT_ROOT.resolve("mobile").resolve("shared");
        
        // Read manifest and get version
        Path manifestPath = ROOT.resolve("browser-extension").resolve("manifest.json");
        String manifestContent = new String(Files.readAllBytes(manifestPath));
        Map<String, Object> manifest = parseJson(manifestContent);
        String version = (String) manifest.get("version");
        
        // Define output files
        Path extensionZip = outputDir.resolve("tiktok-live-companion-extension-" + version + ".zip");
        Path pluginZip = outputDir.resolve("tiktok-live-companion-plugin-" + version + ".zip");
        Path serviceZip = outputDir.resolve("tiktok-live-companion-service-" + version + ".zip");
        Path iosSourceZip = outputDir.resolve("tiktok-live-companion-ios-" + version + "-source.zip");
        Path androidSourceZip = outputDir.resolve("tiktok-live-companion-android-" + version + "-source.zip");
        Path androidApk = outputDir.resolve("tiktok-live-companion-android-" + version + ".apk");
        Path extensionDir = outputDir.resolve("tiktok-live-companion-extension-" + version);
        Path checksumFile = outputDir.resolve("tiktok-live-companion-" + version + "-SHA256.txt");
        
        // Validate paths
        Path resolvedExtensionDir = extensionDir.toAbsolutePath();
        if (!resolvedExtensionDir.getParent().equals(outputDir)) {
            throw new RuntimeException("Refusing to package outside the requested output directory");
        }
        
        if (Files.exists(extensionDir)) {
            deleteRecursively(extensionDir);
        }
        
        // Copy directories
        copyDirectory(ROOT.resolve("browser-extension"), extensionDir);
        copyDirectory(ROOT.resolve("companion-service"), extensionDir.resolve("companion-service"));
        
        // Write batch file
        Path batchFile = extensionDir.resolve("Sprachdienst-reparieren.cmd");
        Files.write(batchFile, Arrays.asList(
            "@echo off",
            "call \"%~dp0companion-service\\Sprachdienst-reparieren.cmd\""
        ));
        
        // Write package.json
        Map<String, Object> packageJson = new HashMap<>();
        packageJson.put("name", "tiktok-live-companion-extension-package");
        packageJson.put("private", true);
        packageJson.put("version", version);
        
        Map<String, String> scripts = new HashMap<>();
        scripts.put("setup", "npm --prefix companion-service run setup --");
        scripts.put("start", "npm --prefix companion-service start");
        scripts.put("test", "npm --prefix companion-service test");
        packageJson.put("scripts", scripts);
        
        String packageJsonContent = toJson(packageJson);
        Files.write(extensionDir.resolve("package.json"), packageJsonContent.getBytes());
        
        // Create ZIP files
        try (ZipOutputStream extensionZipOut = new ZipOutputStream(Files.newOutputStream(extensionZip))) {
            extensionZipOut.setLevel(9);
            addTree(extensionZipOut, extensionDir, "");
        }
        
        try (ZipOutputStream pluginZipOut = new ZipOutputStream(Files.newOutputStream(pluginZip))) {
            pluginZipOut.setLevel(9);
            addTree(pluginZipOut, ROOT, "tiktok-live-companion");
        }
        
        try (ZipOutputStream serviceZipOut = new ZipOutputStream(Files.newOutputStream(serviceZip))) {
            serviceZipOut.setLevel(9);
            addTree(serviceZipOut, ROOT.resolve("companion-service"), "");
        }
        
        // Validate source directories
        if (!Files.isDirectory(iosSource) || !Files.isDirectory(androidSource)) {
            throw new RuntimeException("--ios-source and --android-source must point to existing source directories");
        }
        
        Path sharedHeader = nativeSharedSource.resolve("native").resolve("tlc_peak_limiter.h");
        if (!Files.isRegularFile(sharedHeader)) {
            throw new RuntimeException("Shared native limiter source is required for both mobile source packages");
        }
        
        try (ZipOutputStream iosSourceZipOut = new ZipOutputStream(Files.newOutputStream(iosSourceZip))) {
            iosSourceZipOut.setLevel(9);
            addTree(iosSourceZipOut, iosSource, "TikTokLiveCompanion-iOS");
            addTree(iosSourceZipOut, nativeSharedSource, "shared");
        }
        
        try (ZipOutputStream androidSourceZipOut = new ZipOutputStream(Files.newOutputStream(androidSourceZip))) {
            androidSourceZipOut.setLevel(9);
            addTree(androidSourceZipOut, androidSource, "TikTokLiveCompanion-Android");
            addTree(androidSourceZipOut, nativeSharedSource, "shared");
        }
        
        // Handle APK
        if (androidApkArg != null) {
            if (!Files.isRegularFile(androidApkArg) || !androidApkArg.toString().endsWith(".apk")) {
                throw new RuntimeException("--android-apk must point to an existing APK");
            }
            if (!androidApkArg.equals(androidApk.toAbsolutePath())) {
                Files.copy(androidApkArg, androidApk, StandardCopyOption.REPLACE_EXISTING);
            }
        }
        
        // Calculate checksums
        List<Path> artifacts = Arrays.asList(
            extensionZip, pluginZip, serviceZip, iosSourceZip, androidSourceZip
        );
        
        List<String> checksums = new ArrayList<>();
        for (Path artifact : artifacts) {
            if (Files.exists(artifact)) {
                String digest = calculateSha256(artifact);
                checksums.add(digest + "  " + artifact.getFileName());
            }
        }
        
        if (Files.exists(androidApk)) {
            String digest = calculateSha256(androidApk);
            checksums.add(digest + "  " + androidApk.getFileName());
        }
        
        Files.write(checksumFile, checksums);
        
        // Output result
        Map<String, Object> result = new HashMap<>();
        result.put("extension_dir", extensionDir.toAbsolutePath().toString());
        result.put("extension_zip", extensionZip.toAbsolutePath().toString());
        result.put("plugin_zip", pluginZip.toAbsolutePath().toString());
        result.put("service_zip", serviceZip.toAbsolutePath().toString());
        result.put("ios_source_zip", iosSourceZip.toAbsolutePath().toString());
        result.put("android_source_zip", androidSourceZip.toAbsolutePath().toString());
        result.put("android_apk", Files.exists(androidApk) ? androidApk.toAbsolutePath().toString() : null);
        result.put("checksum_file", checksumFile.toAbsolutePath().toString());
        result.put("version", version);
        
        System.out.println(toJson(result));
    }
    
    private static Map<String, String> parseArguments(String[] args) {
        Map<String, String> result = new HashMap<>();
        for (int i = 0; i < args.length; i++) {
            if (args[i].startsWith("--")) {
                String key = args[i];
                String value = "";
                if (i + 1 < args.length && !args[i + 1].startsWith("--")) {
                    value = args[++i];
                }
                result.put(key, value);
            }
        }
        return result;
    }
    
    private static void addTree(ZipOutputStream zipOut, Path source, String prefix) throws IOException {
        Files.walk(source)
            .filter(Files::isRegularFile)
            .filter(path -> {
                for (String part : path.toString().split("[\\\\/]")) {
                    if (EXCLUDED_PARTS.contains(part)) {
                        return false;
                    }
                }
                return !path.toString().endsWith(".pyc") && !path.toString().endsWith(".aar");
            })
            .sorted()
            .forEach(path -> {
                try {
                    Path relative = source.relativize(path);
                    String entryName = prefix.isEmpty() ? relative.toString() : prefix + "/" + relative.toString();
                    entryName = entryName.replace('\\', '/');
                    
                    ZipEntry entry = new ZipEntry(entryName);
                    entry.setTime(31536000000L); // 1980-01-01 00:00:00
                    
                    if (path.getFileName().toString().equals("gradlew")) {
                        entry.setUnixMode(0100755);
                    } else {
                        entry.setUnixMode(0100644);
                    }
                    
                    zipOut.putNextEntry(entry);
                    Files.copy(path, zipOut);
                    zipOut.closeEntry();
                } catch (IOException e) {
                    throw new RuntimeException(e);
                }
            });
    }
    
    private static void copyDirectory(Path source, Path target) throws IOException {
        Files.walk(source)
            .forEach(path -> {
                try {
                    Path targetPath = target.resolve(source.relativize(path));
                    if (Files.isDirectory(path)) {
                        Files.createDirectories(targetPath);
                    } else {
                        Files.copy(path, targetPath, StandardCopyOption.REPLACE_EXISTING);
                    }
                } catch (IOException e) {
                    throw new RuntimeException(e);
                }
            });
    }
    
    private static void deleteRecursively(Path path) throws IOException {
        if (Files.isDirectory(path)) {
            try (DirectoryStream<Path> stream = Files.newDirectoryStream(path)) {
                for (Path entry : stream) {
                    deleteRecursively(entry);
                }
            }
        }
        Files.delete(path);
    }
    
    private static String calculateSha256(Path path) throws Exception {
        MessageDigest digest = MessageDigest.getInstance("SHA-256");
        byte[] hash = digest.digest(Files.readAllBytes(path));
        StringBuilder hexString = new StringBuilder();
        for (byte b : hash) {
            String hex = Integer.toHexString(0xff & b);
            if (hex.length() == 1) hexString.append('0');
            hexString.append(hex);
        }
        return hexString.toString();
    }
    
    // Simple JSON parsing and generation (for this specific use case)
    @SuppressWarnings("unchecked")
    private static Map<String, Object> parseJson(String json) {
        // Very basic JSON parser for this specific case
        // In a real application, you'd want to use a proper JSON library like Jackson or Gson
        Map<String, Object> result = new HashMap<>();
        json = json.trim();
        if (json.startsWith("{") && json.endsWith("}")) {
            json = json.substring(1, json.length() - 1);
            String[] pairs = json.split(",");
            for (String pair : pairs) {
                String[] keyValue = pair.split(":", 2);
                if (keyValue.length == 2) {
                    String key = keyValue[0].trim().replaceAll("^\"|\"$", "");
                    String value = keyValue[1].trim().replaceAll("^\"|\"$", "");
                    result.put(key, value);
                }
            }
        }
        return result;
    }
    
    private static String toJson(Map<String, Object> map) {
        StringBuilder sb = new StringBuilder("{");
        boolean first = true;
        for (Map.Entry<String, Object> entry : map.entrySet()) {
            if (!first) sb.append(",");
            sb.append("\"").append(entry.getKey()).append("\":");
            if (entry.getValue() instanceof String) {
                sb.append("\"").append(entry.getValue()).append("\"");
            } else if (entry.getValue() instanceof Map) {
                sb.append(toJson((Map<String, Object>) entry.getValue()));
            } else {
                sb.append(entry.getValue().toString());
            }
            first = false;
        }
        sb.append("}");
        return sb.toString();
    }
}
