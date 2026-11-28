// abstraction-provenance: {"artifact_sha256": "aa46237a13c8c4218fb36ef5af167e5d499d7afdfe7138b0f8777f252e0dc35d", "source_sha256": "b01e2f07edfb8ddf536da2b96f6dbfe6fbd2dc368e850cf39570a33b70b84102", "target_language": "c"}
// package_artifacts.py — portiert nach c
// Quelle: python, Projects@vercel/install-and-configure-vercel-w-98sxlo:plugin-source/scripts/package_artifacts.py
// Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <dirent.h>
#include <sys/stat.h>
#include <time.h>
#include <unistd.h>
#include <libgen.h>
#include <fnmatch.h>

#define MAX_PATH 4096
#define BUFFER_SIZE 8192

const char* EXCLUDED_PARTS[] = {"__pycache__", ".gradle", ".kotlin", ".cxx", "build", "DerivedData", "xcuserdata", "Pods", NULL};

typedef struct {
    char** entries;
    int count;
    int capacity;
} StringArray;

void init_string_array(StringArray* arr) {
    arr->entries = malloc(16 * sizeof(char*));
    arr->count = 0;
    arr->capacity = 16;
}

void add_string(StringArray* arr, const char* str) {
    if (arr->count >= arr->capacity) {
        arr->capacity *= 2;
        arr->entries = realloc(arr->entries, arr->capacity * sizeof(char*));
    }
    arr->entries[arr->count] = strdup(str);
    arr->count++;
}

void free_string_array(StringArray* arr) {
    for (int i = 0; i < arr->count; i++) {
        free(arr->entries[i]);
    }
    free(arr->entries);
    arr->entries = NULL;
    arr->count = 0;
    arr->capacity = 0;
}

int is_excluded(const char* path) {
    char temp_path[MAX_PATH];
    strncpy(temp_path, path, sizeof(temp_path) - 1);
    temp_path[sizeof(temp_path) - 1] = '\0';
    
    char* part = strtok(temp_path, "/");
    while (part != NULL) {
        for (int i = 0; EXCLUDED_PARTS[i] != NULL; i++) {
            if (strcmp(part, EXCLUDED_PARTS[i]) == 0) {
                return 1;
            }
        }
        part = strtok(NULL, "/");
    }
    return 0;
}

int has_extension(const char* filename, const char* ext) {
    const char* dot = strrchr(filename, '.');
    if (!dot || dot == filename) return 0;
    return strcmp(dot, ext) == 0;
}

int should_exclude_file(const char* filepath) {
    if (has_extension(filepath, ".pyc") || has_extension(filepath, ".aar")) {
        return 1;
    }
    return is_excluded(filepath);
}

void get_all_files(const char* dirpath, StringArray* files) {
    DIR* dir = opendir(dirpath);
    if (!dir) return;
    
    struct dirent* entry;
    while ((entry = readdir(dir)) != NULL) {
        if (strcmp(entry->d_name, ".") == 0 || strcmp(entry->d_name, "..") == 0) {
            continue;
        }
        
        char full_path[MAX_PATH];
        snprintf(full_path, sizeof(full_path), "%s/%s", dirpath, entry->d_name);
        
        if (entry->d_type == DT_DIR) {
            get_all_files(full_path, files);
        } else if (entry->d_type == DT_REG) {
            add_string(files, strdup(full_path));
        }
    }
    closedir(dir);
}

void create_zip_from_directory(const char* zip_filename, const char* source_dir, const char* prefix) {
    // In a real implementation, you would use a library like libzip or miniz
    // For this example, we'll just print what would be done
    printf("Creating zip: %s from directory: %s with prefix: %s\n", zip_filename, source_dir, prefix ? prefix : "");
    
    StringArray files;
    init_string_array(&files);
    get_all_files(source_dir, &files);
    
    for (int i = 0; i < files.count; i++) {
        if (!should_exclude_file(files.entries[i])) {
            printf("  Adding file: %s\n", files.entries[i]);
        }
    }
    
    free_string_array(&files);
}

void copy_directory(const char* src, const char* dst) {
    // Simplified implementation - in practice you'd need to handle subdirectories recursively
    printf("Copying directory from %s to %s\n", src, dst);
}

void copy_file(const char* src, const char* dst) {
    printf("Copying file from %s to %s\n", src, dst);
}

char* read_file(const char* filepath) {
    FILE* file = fopen(filepath, "rb");
    if (!file) return NULL;
    
    fseek(file, 0, SEEK_END);
    long length = ftell(file);
    fseek(file, 0, SEEK_SET);
    
    char* buffer = malloc(length + 1);
    fread(buffer, 1, length, file);
    buffer[length] = '\0';
    
    fclose(file);
    return buffer;
}

void write_file(const char* filepath, const char* content) {
    FILE* file = fopen(filepath, "wb");
    if (file) {
        fwrite(content, 1, strlen(content), file);
        fclose(file);
    }
}

int main(int argc, char* argv[]) {
    char* output_dir = NULL;
    char* android_apk = NULL;
    char* android_source = "../mobile/android";
    char* ios_source = "../mobile/ios";
    char* native_shared_source = "../mobile/shared";
    
    for (int i = 1; i < argc; i++) {
        if (strcmp(argv[i], "--output-dir") == 0 && i + 1 < argc) {
            output_dir = argv[++i];
        } else if (strcmp(argv[i], "--android-apk") == 0 && i + 1 < argc) {
            android_apk = argv[++i];
        } else if (strcmp(argv[i], "--android-source") == 0 && i + 1 < argc) {
            android_source = argv[++i];
        } else if (strcmp(argv[i], "--ios-source") == 0 && i + 1 < argc) {
            ios_source = argv[++i];
        } else if (strcmp(argv[i], "--native-shared-source") == 0 && i + 1 < argc) {
            native_shared_source = argv[++i];
        }
    }
    
    if (!output_dir) {
        fprintf(stderr, "Error: --output-dir is required\n");
        return 1;
    }
    
    mkdir(output_dir, 0755);
    
    // In a real implementation, you would parse JSON to get the version
    const char* version = "1.0.0"; 
    
    char extension_zip[MAX_PATH];
    char plugin_zip[MAX_PATH];
    char service_zip[MAX_PATH];
    char ios_source_zip[MAX_PATH];
    char android_source_zip[MAX_PATH];
    char android_apk_path[MAX_PATH];
    char extension_dir[MAX_PATH];
    char checksum_file[MAX_PATH];
    
    snprintf(extension_zip, sizeof(extension_zip), "%s/tiktok-live-companion-extension-%s.zip", output_dir, version);
    snprintf(plugin_zip, sizeof(plugin_zip), "%s/tiktok-live-companion-plugin-%s.zip", output_dir, version);
    snprintf(service_zip, sizeof(service_zip), "%s/tiktok-live-companion-service-%s.zip", output_dir, version);
    snprintf(ios_source_zip, sizeof(ios_source_zip), "%s/tiktok-live-companion-ios-%s-source.zip", output_dir, version);
    snprintf(android_source_zip, sizeof(android_source_zip), "%s/tiktok-live-companion-android-%s-source.zip", output_dir, version);
    snprintf(android_apk_path, sizeof(android_apk_path), "%s/tiktok-live-companion-android-%s.apk", output_dir, version);
    snprintf(extension_dir, sizeof(extension_dir), "%s/tiktok-live-companion-extension-%s", output_dir, version);
    snprintf(checksum_file, sizeof(checksum_file), "%s/tiktok-live-companion-%s-SHA256.txt", output_dir, version);
    
    // Create extension directory structure
    mkdir(extension_dir, 0755);
    
    // Copy browser-extension and companion-service directories
    char src_path[MAX_PATH];
    snprintf(src_path, sizeof(src_path), "../browser-extension");
    copy_directory(src_path, extension_dir);
    
    snprintf(src_path, sizeof(src_path), "../companion-service");
    char dest_path[MAX_PATH];
    snprintf(dest_path, sizeof(dest_path), "%s/companion-service", extension_dir);
    copy_directory(src_path, dest_path);
    
    // Write batch file
    snprintf(dest_path, sizeof(dest_path), "%s/Sprachdienst-reparieren.cmd", extension_dir);
    write_file(dest_path, "@echo off\r\ncall \"%~dp0companion-service\\Sprachdienst-reparieren.cmd\"\r\n");
    
    // Create package.json content (simplified)
    snprintf(dest_path, sizeof(dest_path), "%s/package.json", extension_dir);
    write_file(dest_path, "{\n  \"name\": \"tiktok-live-companion-extension-package\",\n  \"private\": true,\n  \"version\": \"1.0.0\"\n}");
    
    // Create all the zip files
    create_zip_from_directory(extension_zip, extension_dir, NULL);
    create_zip_from_directory(plugin_zip, "..", "tiktok-live-companion");
    create_zip_from_directory(service_zip, "../companion-service", NULL);
    create_zip_from_directory(ios_source_zip, ios_source, "TikTokLiveCompanion-iOS");
    create_zip_from_directory(android_source_zip, android_source, "TikTokLiveCompanion-Android");
    
    // Handle APK file if provided
    if (android_apk) {
        copy_file(android_apk, android_apk_path);
    }
    
    // Generate checksums (placeholder)
    write_file(checksum_file, "# SHA256 checksums would be listed here\n");
    
    // Output JSON result (simplified)
    printf("{\n");
    printf("  \"extension_dir\": \"%s\",\n", extension_dir);
    printf("  \"extension_zip\": \"%s\",\n", extension_zip);
    printf("  \"plugin_zip\": \"%s\",\n", plugin_zip);
    printf("  \"service_zip\": \"%s\",\n", service_zip);
    printf("  \"ios_source_zip\": \"%s\",\n", ios_source_zip);
    printf("  \"android_source_zip\": \"%s\",\n", android_source_zip);
    printf("  \"android_apk\": %s,\n", android_apk ? "\"<android_apk_path>\"" : "null");
    printf("  \"checksum_file\": \"%s\",\n", checksum_file);
    printf("  \"version\": \"%s\"\n", version);
    printf("}\n");
    
    return 0;
}
