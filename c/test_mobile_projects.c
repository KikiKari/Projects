// abstraction-provenance: {"artifact_sha256": "63c25eefc45f13fa183f1dce3e95b53b6a4a2d20ce2567a91014757e42112e73", "source_sha256": "d7205cd67bbc5d61a633ae0c6e82b69c67d9d380febf4ce47f8890daf93c15ba", "target_language": "c"}
// test_mobile_projects.py — portiert nach c
// Quelle: python, Projects@TikTok-Live-Companion:plugin-source/scripts/test_mobile_projects.py
// auch in: Projects@TikTok-Live-Companion-Android:plugin-source/scripts/test_mobile_projects.py
// auch in: Projects@TikTok-Live-Companion-iOS:plugin-source/scripts/test_mobile_projects.py
// auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:plugin-source/scripts/test_mobile_projects.py
// Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <dirent.h>
#include <sys/stat.h>

#define MAX_PATH 1024
#define MAX_CONTENT 100000

const char* ROOT = "../..";
const char IOS[] = "../../mobile/ios";
const char ANDROID[] = "../../mobile/android";
const char SHARED[] = "../../plugin-source/mobile-shared/webview-bridge.js";

void require(int condition, const char* message) {
    if (!condition) {
        fprintf(stderr, "Assertion failed: %s\n", message);
        exit(1);
    }
}

int file_exists(const char* path) {
    struct stat buffer;
    return (stat(path, &buffer) == 0);
}

char* read_file(const char* path) {
    FILE* file = fopen(path, "r");
    if (!file) {
        perror("Error opening file");
        return NULL;
    }

    fseek(file, 0, SEEK_END);
    long length = ftell(file);
    fseek(file, 0, SEEK_SET);

    char* content = malloc(length + 1);
    if (!content) {
        fclose(file);
        return NULL;
    }

    fread(content, 1, length, file);
    content[length] = '\0';
    fclose(file);
    return content;
}

int file_contains(const char* path, const char* search) {
    char* content = read_file(path);
    if (!content) return 0;
    
    int result = (strstr(content, search) != NULL);
    free(content);
    return result;
}

int compare_files(const char* path1, const char* path2) {
    FILE *f1 = fopen(path1, "rb");
    FILE *f2 = fopen(path2, "rb");
    
    if (!f1 || !f2) {
        if (f1) fclose(f1);
        if (f2) fclose(f2);
        return 0;
    }
    
    int result = 1;
    int byte1, byte2;
    do {
        byte1 = fgetc(f1);
        byte2 = fgetc(f2);
        if (byte1 != byte2) {
            result = 0;
            break;
        }
    } while (byte1 != EOF && byte2 != EOF);
    
    fclose(f1);
    fclose(f2);
    return result;
}

int directory_empty(const char* path) {
    DIR* dir = opendir(path);
    if (!dir) return 1;
    
    struct dirent* entry;
    while ((entry = readdir(dir)) != NULL) {
        if (strcmp(entry->d_name, ".") != 0 && strcmp(entry->d_name, "..") != 0) {
            closedir(dir);
            return 0;
        }
    }
    closedir(dir);
    return 1;
}

int find_p8_files(const char* path) {
    DIR* dir = opendir(path);
    if (!dir) return 0;
    
    int found = 0;
    struct dirent* entry;
    char full_path[MAX_PATH];
    
    while ((entry = readdir(dir)) != NULL && !found) {
        if (strcmp(entry->d_name, ".") == 0 || strcmp(entry->d_name, "..") == 0) {
            continue;
        }
        
        snprintf(full_path, sizeof(full_path), "%s/%s", path, entry->d_name);
        
        if (entry->d_type == DT_DIR) {
            found = find_p8_files(full_path);
        } else if (strlen(entry->d_name) > 3 && 
                   strcmp(entry->d_name + strlen(entry->d_name) - 3, ".p8") == 0) {
            found = 1;
        }
    }
    
    closedir(dir);
    return found;
}

int main() {
    char path_buffer[MAX_PATH];
    
    // Android checks
    if (file_exists(ANDROID)) {
        snprintf(path_buffer, sizeof(path_buffer), "%s/app/src/main/AndroidManifest.xml", ANDROID);
        require(file_contains(path_buffer, "usesCleartextTraffic=\"false\""), 
                "Android cleartext must be disabled");
        
        snprintf(path_buffer, sizeof(path_buffer), "%s/app/build.gradle.kts", ANDROID);
        require(file_contains(path_buffer, "minSdk = 21") && 
                file_contains(path_buffer, "versionName = \"0.8.2\""), 
                "Android version contract");
        
        snprintf(path_buffer, sizeof(path_buffer), "%s/app/src/main/java/app/tiktoklivecompanion/CompanionWebView.kt", ANDROID);
        require(!file_contains(path_buffer, "addJavascriptInterface"), 
                "insecure Android JavaScript interface");
        require(file_contains(path_buffer, "addWebMessageListener") && 
                file_contains(path_buffer, "ALLOWED_ORIGIN"), 
                "origin-restricted Android bridge");
        
        snprintf(path_buffer, sizeof(path_buffer), "%s/app/libs", ANDROID);
        require(directory_empty(path_buffer), "ShazamKit AAR must not be committed");
        
        snprintf(path_buffer, sizeof(path_buffer), "%s/app/src/main/res/raw/webview_bridge.js", ANDROID);
        require(compare_files(SHARED, path_buffer), "Android bridge copy drift");
    }
    
    // iOS checks
    if (file_exists(IOS)) {
        snprintf(path_buffer, sizeof(path_buffer), "%s/TikTokLiveCompanion/CompanionWebView.swift", IOS);
        require(file_contains(path_buffer, "forMainFrameOnly: false") && 
                file_contains(path_buffer, "securityOrigin.host == \"www.tiktok.com\""), 
                "origin-restricted iOS subframe bridge");
        
        snprintf(path_buffer, sizeof(path_buffer), "%s/TikTokLiveCompanion.xcodeproj/project.pbxproj", IOS);
        require(file_contains(path_buffer, "MARKETING_VERSION = 0.8.2") && 
                file_contains(path_buffer, "IPHONEOS_DEPLOYMENT_TARGET = 15.0"), 
                "iOS version contract");
        require(file_contains(path_buffer, "StreamNameNormalizer.swift in Sources") && 
                file_contains(path_buffer, "StreamNameNormalizerTests.swift in Sources") && 
                file_contains(path_buffer, "MobileUIStructureTests.swift in Sources"), 
                "iOS source and XCTest membership");
        
        snprintf(path_buffer, sizeof(path_buffer), "%s/Resources/webview-bridge.js", IOS);
        require(compare_files(SHARED, path_buffer), "iOS bridge copy drift");
    }
    
    // Apple private key check
    require(!find_p8_files(ROOT), "Apple private key must not be committed");
    
    printf("PASS: available mobile platform versions, bridge boundaries, policies, schema, source sync and secret exclusions\n");
    return 0;
}
