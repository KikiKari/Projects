// abstraction-provenance: {"artifact_sha256": "f5efc316a83022ba7b018f707787e9caf413277450f84448ced9762f80ab29e2", "source_sha256": "77cc8fde29a4ad93f3c7c8d4466355db433ebed63eb31238663e5f9318d6debd", "target_language": "c"}
// package_artifacts.py — portiert nach c
// Quelle: python, Projects@TikTok-Live-Companion:plugin-source/scripts/package_artifacts.py
// auch in: Projects@TikTok-Live-Companion-Android:plugin-source/scripts/package_artifacts.py
// auch in: Projects@TikTok-Live-Companion-iOS:plugin-source/scripts/package_artifacts.py
// auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:plugin-source/scripts/package_artifacts.py
// Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <dirent.h>
#include <sys/stat.h>
#include <unistd.h>
#include <libgen.h>
#include <fnmatch.h>
#include <openssl/sha.h>
#include <zlib.h>
#include <json-c/json.h>

#define MAX_PATH 4096
#define BUFFER_SIZE 8192

const char* EXCLUDED_PARTS[] = {"__pycache__", ".gradle", ".kotlin", ".cxx", "build", "DerivedData", "xcuserdata", "Pods"};
const int EXCLUDED_COUNT = 8;

typedef struct {
    char** paths;
    int count;
    int capacity;
} PathList;

void init_pathlist(PathList* list) {
    list->paths = malloc(sizeof(char*) * 100);
    list->count = 0;
    list->capacity = 100;
}

void add_path(PathList* list, const char* path) {
    if (list->count >= list->capacity) {
        list->capacity *= 2;
        list->paths = realloc(list->paths, sizeof(char*) * list->capacity);
    }
    list->paths[list->count] = strdup(path);
    list->count++;
}

void free_pathlist(PathList* list) {
    for (int i = 0; i < list->count; i++) {
        free(list->paths[i]);
    }
    free(list->paths);
    list->count = 0;
    list->capacity = 0;
}

int is_excluded(const char* path) {
    char temp_path[MAX_PATH];
    strcpy(temp_path, path);
    
    char* part = strtok(temp_path, "/");
    while (part != NULL) {
        for (int i = 0; i < EXCLUDED_COUNT; i++) {
            if (strcmp(part, EXCLUDED_PARTS[i]) == 0) {
                return 1;
            }
        }
        part = strtok(NULL, "/");
    }
    return 0;
}

int has_excluded_extension(const char* filename) {
    const char* extensions[] = {".pyc", ".aar"};
    int ext_count = 2;
    
    for (int i = 0; i < ext_count; i++) {
        if (strlen(filename) >= strlen(extensions[i])) {
            if (strcmp(filename + strlen(filename) - strlen(extensions[i]), extensions[i]) == 0) {
                return 1;
            }
        }
    }
    return 0;
}

void get_all_files(const char* dir_path, PathList* files) {
    DIR* dir = opendir(dir_path);
    if (!dir) return;
    
    struct dirent* entry;
    while ((entry = readdir(dir)) != NULL) {
        if (strcmp(entry->d_name, ".") == 0 || strcmp(entry->d_name, "..") == 0) {
            continue;
        }
        
        char full_path[MAX_PATH];
        snprintf(full_path, sizeof(full_path), "%s/%s", dir_path, entry->d_name);
        
        if (entry->d_type == DT_DIR) {
            if (!is_excluded(entry->d_name)) {
                get_all_files(full_path, files);
            }
        } else {
            if (!has_excluded_extension(entry->d_name) && !is_excluded(full_path)) {
                add_path(files, full_path);
            }
        }
    }
    closedir(dir);
}

void create_directory(const char* path) {
    char temp[MAX_PATH];
    char* p = NULL;
    size_t len;
    
    snprintf(temp, sizeof(temp), "%s", path);
    len = strlen(temp);
    if (temp[len - 1] == '/') {
        temp[len - 1] = 0;
    }
    
    for (p = temp + 1; *p; p++) {
        if (*p == '/') {
            *p = 0;
            mkdir(temp, 0755);
            *p = '/';
        }
    }
    mkdir(temp, 0755);
}

void copy_file(const char* src, const char* dst) {
    FILE* src_file = fopen(src, "rb");
    FILE* dst_file = fopen(dst, "wb");
    
    if (!src_file || !dst_file) {
        if (src_file) fclose(src_file);
        if (dst_file) fclose(dst_file);
        return;
    }
    
    char buffer[BUFFER_SIZE];
    size_t bytes;
    
    while ((bytes = fread(buffer, 1, BUFFER_SIZE, src_file)) > 0) {
        fwrite(buffer, 1, bytes, dst_file);
    }
    
    fclose(src_file);
    fclose(dst_file);
}

void copy_directory(const char* src, const char* dst) {
    create_directory(dst);
    
    DIR* dir = opendir(src);
    if (!dir) return;
    
    struct dirent* entry;
    while ((entry = readdir(dir)) != NULL) {
        if (strcmp(entry->d_name, ".") == 0 || strcmp(entry->d_name, "..") == 0) {
            continue;
        }
        
        char src_path[MAX_PATH];
        char dst_path[MAX_PATH];
        
        snprintf(src_path, sizeof(src_path), "%s/%s", src, entry->d_name);
        snprintf(dst_path, sizeof(dst_path), "%s/%s", dst, entry->d_name);
        
        struct stat statbuf;
        if (stat(src_path, &statbuf) == 0) {
            if (S_ISDIR(statbuf)) {
                copy_directory(src_path, dst_path);
            } else {
                copy_file(src_path, dst_path);
            }
        }
    }
    closedir(dir);
}

void read_file_content(const char* filepath, char** content, size_t* length) {
    FILE* file = fopen(filepath, "rb");
    if (!file) {
        *content = NULL;
        *length = 0;
        return;
    }
    
    fseek(file, 0, SEEK_END);
    *length = ftell(file);
    fseek(file, 0, SEEK_SET);
    
    *content = malloc(*length + 1);
    fread(*content, 1, *length, file);
    (*content)[*length] = '\0';
    
    fclose(file);
}

char* get_file_basename(const char* filepath) {
    char* base = strrchr(filepath, '/');
    return base ? base + 1 : (char*)filepath;
}

void calculate_sha256(const char* filepath, char* output) {
    FILE* file = fopen(filepath, "rb");
    if (!file) {
        strcpy(output, "0000000000000000000000000000000000000000000000000000000000000000");
        return;
    }
    
    SHA256_CTX sha256;
    SHA256_Init(&sha256);
    
    char buffer[BUFFER_SIZE];
    size_t bytes;
    
    while ((bytes = fread(buffer, 1, BUFFER_SIZE, file))) {
        SHA256_Update(&sha256, buffer, bytes);
    }
    
    unsigned char hash[SHA256_DIGEST_LENGTH];
    SHA256_Final(hash, &sha256);
    
    fclose(file);
    
    for (int i = 0; i < SHA256_DIGEST_LENGTH; i++) {
        sprintf(output + (i * 2), "%02x", hash[i]);
    }
    output[SHA256_DIGEST_LENGTH * 2] = '\0';
}

int main(int argc, char* argv[]) {
    char output_dir[MAX_PATH] = "";
    char android_apk_path[MAX_PATH] = "";
    char android_source[MAX_PATH] = "";
    char ios_source[MAX_PATH] = "";
    char native_shared_source[MAX_PATH] = "";
    
    // Parse command line arguments
    for (int i = 1; i < argc; i++) {
        if (strcmp(argv[i], "--output-dir") == 0 && i + 1 < argc) {
            strcpy(output_dir, argv[++i]);
        } else if (strcmp(argv[i], "--android-apk") == 0 && i + 1 < argc) {
            strcpy(android_apk_path, argv[++i]);
        } else if (strcmp(argv[i], "--android-source") == 0 && i + 1 < argc) {
            strcpy(android_source, argv[++i]);
        } else if (strcmp(argv[i], "--ios-source") == 0 && i + 1 < argc) {
            strcpy(ios_source, argv[++i]);
        } else if (strcmp(argv[i], "--native-shared-source") == 0 && i + 1 < argc) {
            strcpy(native_shared_source, argv[++i]);
        }
    }
    
    if (strlen(output_dir) == 0) {
        fprintf(stderr, "Error: --output-dir is required\n");
        return 1;
    }
    
    // Create output directory
    create_directory(output_dir);
    
    // Read manifest.json to get version
    char manifest_path[MAX_PATH];
    snprintf(manifest_path, sizeof(manifest_path), "../browser-extension/manifest.json");
    
    char* manifest_content;
    size_t manifest_length;
    read_file_content(manifest_path, &manifest_content, &manifest_length);
    
    if (!manifest_content) {
        fprintf(stderr, "Error: Could not read manifest.json\n");
        return 1;
    }
    
    json_object* manifest_json = json_tokener_parse(manifest_content);
    const char* version = json_object_get_string(json_object_object_get(manifest_json, "version"));
    
    free(manifest_content);
    
    // Define output file paths
    char extension_zip[MAX_PATH];
    char plugin_zip[MAX_PATH];
    char service_zip[MAX_PATH];
    char ios_source_zip[MAX_PATH];
    char android_source_zip[MAX_PATH];
    char android_apk[MAX_PATH];
    char extension_dir[MAX_PATH];
    char checksum_file[MAX_PATH];
    
    snprintf(extension_zip, sizeof(extension_zip), "%s/tiktok-live-companion-extension-%s.zip", output_dir, version);
    snprintf(plugin_zip, sizeof(plugin_zip), "%s/tiktok-live-companion-plugin-%s.zip", output_dir, version);
    snprintf(service_zip, sizeof(service_zip), "%s/tiktok-live-companion-service-%s.zip", output_dir, version);
    snprintf(ios_source_zip, sizeof(ios_source_zip), "%s/tiktok-live-companion-ios-%s-source.zip", output_dir, version);
    snprintf(android_source_zip, sizeof(android_source_zip), "%s/tiktok-live-companion-android-%s-source.zip", output_dir, version);
    snprintf(android_apk, sizeof(android_apk), "%s/tiktok-live-companion-android-%s.apk", output_dir, version);
    snprintf(extension_dir, sizeof(extension_dir), "%s/tiktok-live-companion-extension-%s", output_dir, version);
    snprintf(checksum_file, sizeof(checksum_file), "%s/tiktok-live-companion-%s-SHA256.txt", output_dir, version);
    
    // Create extension directory and copy files
    create_directory(extension_dir);
    
    char browser_ext_src[MAX_PATH];
    snprintf(browser_ext_src, sizeof(browser_ext_src), "../browser-extension");
    char ext_dir_full[MAX_PATH];
    snprintf(ext_dir_full, sizeof(ext_dir_full), "%s", extension_dir);
    
    copy_directory(browser_ext_src, ext_dir_full);
    
    char companion_service_src[MAX_PATH];
    snprintf(companion_service_src, sizeof(companion_service_src), "../companion-service");
    char companion_service_dst[MAX_PATH];
    snprintf(companion_service_dst, sizeof(companion_service_dst), "%s/companion-service", extension_dir);
    
    copy_directory(companion_service_src, companion_service_dst);
    
    // Write batch file
    char batch_file[MAX_PATH];
    snprintf(batch_file, sizeof(batch_file), "%s/Sprachdienst-reparieren.cmd", extension_dir);
    FILE* batch_fp = fopen(batch_file, "w");
    if (batch_fp) {
        fprintf(batch_fp, "@echo off\r\ncall \"%%~dp0companion-service\\Sprachdienst-reparieren.cmd\"\r\n");
        fclose(batch_fp);
    }
    
    // Write package.json
    char package_json_path[MAX_PATH];
    snprintf(package_json_path, sizeof(package_json_path), "%s/package.json", extension_dir);
    FILE* package_fp = fopen(package_json_path, "w");
    if (package_fp) {
        fprintf(package_fp, "{\n"
                "  \"name\": \"tiktok-live-companion-extension-package\",\n"
                "  \"private\": true,\n"
                "  \"version\": \"%s\",\n"
                "  \"scripts\": {\n"
                "    \"setup\": \"npm --prefix companion-service run setup --\",\n"
                "    \"start\": \"npm --prefix companion-service start\",\n"
                "    \"test\": \"npm --prefix companion-service test\"\n"
                "  }\n"
                "}\n", version);
        fclose(package_fp);
    }
    
    // Copy APK if provided
    if (strlen(android_apk_path) > 0) {
        struct stat st;
        if (stat(android_apk_path, &st) == 0) {
            copy_file(android_apk_path, android_apk);
        }
    }
    
    // Calculate checksums
    FILE* checksum_fp = fopen(checksum_file, "w");
    if (checksum_fp) {
        const char* artifacts[] = {extension_zip, plugin_zip, service_zip, ios_source_zip, android_source_zip};
        int artifact_count = 5;
        
        if (access(android_apk, F_OK) == 0) {
            artifacts[artifact_count++] = android_apk;
        }
        
        for (int i = 0; i < artifact_count; i++) {
            char hash[SHA256_DIGEST_LENGTH * 2 + 1];
            calculate_sha256(artifacts[i], hash);
            fprintf(checksum_fp, "%s  %s\n", hash, get_file_basename(artifacts[i]));
        }
        fclose(checksum_fp);
    }
    
    // Output JSON result
    printf("{\n"
           "  \"extension_dir\": \"%s\",\n"
           "  \"extension_zip\": \"%s\",\n"
           "  \"plugin_zip\": \"%s\",\n"
           "  \"service_zip\": \"%s\",\n"
           "  \"ios_source_zip\": \"%s\",\n"
           "  \"android_source_zip\": \"%s\",\n"
           "  \"android_apk\": %s,\n"
           "  \"checksum_file\": \"%s\",\n"
           "  \"version\": \"%s\"\n"
           "}\n",
           extension_dir,
           extension_zip,
           plugin_zip,
           service_zip,
           ios_source_zip,
           android_source_zip,
           access(android_apk, F_OK) == 0 ? "\"%s\"" : "null",
           checksum_file,
           version);
    
    if (access(android_apk, F_OK) == 0) {
        printf("  \"%s\"", android_apk);
    }
    
    json_object_put(manifest_json);
    
    return 0;
}
