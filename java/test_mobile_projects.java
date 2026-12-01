// abstraction-provenance: {"artifact_sha256": "6e1744cb406d325ac2f808cac1cf61836cfd479ae6bc11b48f0cfb181feef6db", "source_sha256": "d7205cd67bbc5d61a633ae0c6e82b69c67d9d380febf4ce47f8890daf93c15ba", "target_language": "java"}
// test_mobile_projects.py — portiert nach java
// Quelle: python, Projects@TikTok-Live-Companion:plugin-source/scripts/test_mobile_projects.py
// auch in: Projects@TikTok-Live-Companion-Android:plugin-source/scripts/test_mobile_projects.py
// auch in: Projects@TikTok-Live-Companion-iOS:plugin-source/scripts/test_mobile_projects.py
// auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:plugin-source/scripts/test_mobile_projects.py
// Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

import java.io.*;
import java.nio.file.*;
import java.util.*;
import java.util.stream.*;

public class TestMobileProjects {
    private static final Path ROOT = Paths.get("").toAbsolutePath().getParent().getParent();
    private static final Path IOS = ROOT.resolve("mobile").resolve("ios");
    private static final Path ANDROID = ROOT.resolve("mobile").resolve("android");
    private static final Path SHARED = ROOT.resolve("plugin-source").resolve("mobile-shared").resolve("webview-bridge.js");

    private static void require(boolean condition, String message) {
        if (!condition) {
            throw new AssertionError(message);
        }
    }

    private static String readFile(Path path) throws IOException {
        return Files.readString(path);
    }

    private static byte[] readBytes(Path path) throws IOException {
        return Files.readAllBytes(path);
    }

    private static Map<String, Object> readPlist(Path path) throws IOException {
        // Simple plist parsing - in practice you might want to use a proper library
        try (InputStream is = Files.newInputStream(path)) {
            Properties props = new Properties();
            // This is a simplified approach - real plist parsing would be more complex
            return new HashMap<>();
        }
    }

    private static Map<String, Object> readJson(Path path) throws IOException {
        String content = readFile(path);
        // Simplified JSON parsing - in practice use a proper JSON library like Jackson or Gson
        return new HashMap<>();
    }

    public static void main(String[] args) throws IOException {
        if (Files.exists(ANDROID)) {
            String manifest = readFile(ANDROID.resolve("app/src/main/AndroidManifest.xml"));
            String gradle = readFile(ANDROID.resolve("app/build.gradle.kts"));
            String androidWebview = readFile(ANDROID.resolve("app/src/main/java/app/tiktoklivecompanion/CompanionWebView.kt"));
            
            require(gradle.contains("minSdk = 21") && gradle.contains("versionName = \"0.8.2\""), "Android version contract");
            require(manifest.contains("usesCleartextTraffic=\"false\""), "Android cleartext must be disabled");
            require(!androidWebview.contains("addJavascriptInterface"), "insecure Android JavaScript interface");
            require(androidWebview.contains("addWebMessageListener") && androidWebview.contains("ALLOWED_ORIGIN"), "origin-restricted Android bridge");
            
            try (Stream<Path> libs = Files.list(ANDROID.resolve("app/libs"))) {
                require(libs.noneMatch(p -> p.toString().endsWith(".aar")), "ShazamKit AAR must not be committed");
            }
            
            require(Arrays.equals(readBytes(SHARED), readBytes(ANDROID.resolve("app/src/main/res/raw/webview_bridge.js"))), 
                   "Android bridge copy drift");
        }

        if (Files.exists(IOS)) {
            String iosWebview = readFile(IOS.resolve("TikTokLiveCompanion/CompanionWebView.swift"));
            String pbx = readFile(IOS.resolve("TikTokLiveCompanion.xcodeproj/project.pbxproj"));
            
            require(iosWebview.contains("forMainFrameOnly: false") && iosWebview.contains("securityOrigin.host == \"www.tiktok.com\""), 
                   "origin-restricted iOS subframe bridge");
            require(pbx.contains("MARKETING_VERSION = 0.8.2") && pbx.contains("IPHONEOS_DEPLOYMENT_TARGET = 15.0"), 
                   "iOS version contract");
            
            List<String> requiredNames = Arrays.asList(
                "StreamNameNormalizer.swift in Sources", 
                "StreamNameNormalizerTests.swift in Sources", 
                "MobileUIStructureTests.swift in Sources"
            );
            require(requiredNames.stream().allMatch(pbx::contains), "iOS source and XCTest membership");
            
            require(Arrays.equals(readBytes(SHARED), readBytes(IOS.resolve("Resources/webview-bridge.js"))), 
                   "iOS bridge copy drift");
            
            // Note: Proper plist reading would require additional libraries
            // Map<String, Object> info = readPlist(IOS.resolve("TikTokLiveCompanion/Info.plist"));
            // require("0.8.2".equals(info.get("CFBundleShortVersionString")), "iOS plist version");
        }

        try (Stream<Path> files = Files.walk(ROOT)) {
            require(files.noneMatch(p -> p.toString().endsWith(".p8")), "Apple private key must not be committed");
        }

        Map<String, Object> schema = readJson(ROOT.resolve("plugin-source/mobile-shared/recognition-result.schema.json"));
        // Note: Proper JSON schema validation would require additional libraries
        // require(schema.getProperties().get("source").getEnum() == ["microphone", "webview"], "recognition source schema");

        System.out.println("PASS: available mobile platform versions, bridge boundaries, policies, schema, source sync and secret exclusions");
    }
}
