// abstraction-provenance: {"artifact_sha256": "f5a1d13f92af8752f5c33770eeb9f21a8c46a66bb6da16b55d5b7c3c3863b397", "source_sha256": "e190771731206d75eebd1a9213900e407b752909dabcfb13d38b115d7710d8e1", "target_language": "java"}
// test_mobile_projects.py — portiert nach java
// Quelle: python, Projects@vercel/install-and-configure-vercel-w-98sxlo:plugin-source/scripts/test_mobile_projects.py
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

    public static void main(String[] args) throws IOException {
        if (Files.exists(ANDROID)) {
            String manifest = Files.readString(ANDROID.resolve("app/src/main/AndroidManifest.xml"));
            String gradle = Files.readString(ANDROID.resolve("app/build.gradle.kts"));
            String androidWebview = Files.readString(ANDROID.resolve("app/src/main/java/app/tiktoklivecompanion/CompanionWebView.kt"));
            
            require(gradle.contains("minSdk = 21") && gradle.contains("versionName = \"0.8.2\""), "Android version contract");
            require(manifest.contains("usesCleartextTraffic=\"false\""), "Android cleartext must be disabled");
            require(!androidWebview.contains("addJavascriptInterface"), "insecure Android JavaScript interface");
            require(androidWebview.contains("addWebMessageListener") && androidWebview.contains("ALLOWED_ORIGIN"), "origin-restricted Android bridge");
            
            List<Path> aarFiles = Files.list(ANDROID.resolve("app/libs"))
                .filter(path -> path.toString().endsWith(".aar"))
                .collect(Collectors.toList());
            require(aarFiles.isEmpty(), "ShazamKit AAR must not be committed");
            
            byte[] sharedBytes = Files.readAllBytes(SHARED);
            byte[] androidBridgeBytes = Files.readAllBytes(ANDROID.resolve("app/src/main/res/raw/webview-bridge.js"));
            require(Arrays.equals(sharedBytes, androidBridgeBytes), "Android bridge copy drift");
        }

        if (Files.exists(IOS)) {
            String iosWebview = Files.readString(IOS.resolve("TikTokLiveCompanion/CompanionWebView.swift"));
            String pbx = Files.readString(IOS.resolve("TikTokLiveCompanion.xcodeproj/project.pbxproj"));
            
            require(iosWebview.contains("forMainFrameOnly: false") && 
                   iosWebview.contains("securityOrigin.host == \"www.tiktok.com\""), 
                   "origin-restricted iOS subframe bridge");
            require(pbx.contains("MARKETING_VERSION = 0.8.2") && 
                   pbx.contains("IPHONEOS_DEPLOYMENT_TARGET = 15.0"), 
                   "iOS version contract");
            
            List<String> requiredNames = Arrays.asList(
                "StreamNameNormalizer.swift in Sources", 
                "StreamNameNormalizerTests.swift in Sources", 
                "MobileUIStructureTests.swift in Sources"
            );
            for (String name : requiredNames) {
                require(pbx.contains(name), "iOS source and XCTest membership");
            }
            
            byte[] sharedBytes = Files.readAllBytes(SHARED);
            byte[] iosBridgeBytes = Files.readAllBytes(IOS.resolve("Resources/webview-bridge.js"));
            require(Arrays.equals(sharedBytes, iosBridgeBytes), "iOS bridge copy drift");
        }

        List<Path> p8Files = Files.walk(ROOT)
            .filter(path -> path.toString().endsWith(".p8"))
            .collect(Collectors.toList());
        require(p8Files.isEmpty(), "Apple private key must not be committed");

        Path schemaPath = ROOT.resolve("plugin-source/mobile-shared/recognition-result.schema.json");
        String schemaContent = Files.readString(schemaPath);
        // Simple JSON parsing - in real application, use a proper JSON library like Jackson or Gson
        require(schemaContent.contains("\"source\":[\"microphone\",\"webview\"]") || 
               schemaContent.contains("\"source\" : [\"microphone\", \"webview\"]"),
               "recognition source schema");

        System.out.println("PASS: available mobile platform versions, bridge boundaries, policies, schema, source sync and secret exclusions");
    }
}
