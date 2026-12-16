// abstraction-provenance: {"artifact_sha256": "b701c12c749355f57531238b5e3e915a2c9fe761c86e8ea28bdce7c18755df17", "source_sha256": "0fed9a52fe39dad803724e2ee35889a4c7781dcd93492784564d895c974ee47b", "target_language": "c"}
// verify-downloads.py — portiert nach c
// Quelle: python, Projects@TikTok-Live-Companion:site/scripts/verify-downloads.py
// auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:site/scripts/verify-downloads.py
// Erzeugt: 2026-12-16 durch ABSTRACTIONS_MANAGER.py

#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <errno.h>
#include <sys/stat.h>
#include <dirent.h>
#include <unistd.h>
#include <getopt.h>
#include <curl/curl.h>
#include <openssl/sha.h>
#include <zlib.h>
#include <json/json.h>

#define MAX_LINE_LEN 1024
#define MAX_PATH_LEN 4096
#define MAX_URL_LEN 2048
#define BUFFER_SIZE 8192

typedef struct {
    char *data;
    size_t size;
} Buffer;

static size_t write_callback(void *contents, size_t size, size_t nmemb, void *userp) {
    size_t realsize = size * nmemb;
    Buffer *buf = (Buffer *)userp;
    
    char *new_data = realloc(buf->data, buf->size + realsize + 1);
    if (new_data == NULL) {
        fprintf(stderr, "Memory allocation failed\n");
        return 0;
    }
    
    buf->data = new_data;
    memcpy(buf->data + buf->size, contents, realsize);
    buf->size += realsize;
    buf->data[buf->size] = '\0';
    
    return realsize;
}

static int get_file_size(const char *path) {
    struct stat st;
    if (stat(path, &st) == 0) {
        return st.st_size;
    }
    return -1;
}

static char *read_file(const char *path, size_t *out_size) {
    FILE *f = fopen(path, "rb");
    if (!f) {
        fprintf(stderr, "Failed to open file %s: %s\n", path, strerror(errno));
        return NULL;
    }
    
    fseek(f, 0, SEEK_END);
    long size = ftell(f);
    fseek(f, 0, SEEK_SET);
    
    if (size < 0) {
        fprintf(stderr, "Failed to get file size for %s\n", path);
        fclose(f);
        return NULL;
    }
    
    char *data = malloc(size + 1);
    if (!data) {
        fprintf(stderr, "Memory allocation failed\n");
        fclose(f);
        return NULL;
    }
    
    size_t read_size = fread(data, 1, size, f);
    fclose(f);
    
    if (read_size != (size_t)size) {
        fprintf(stderr, "Failed to read entire file %s\n", path);
        free(data);
        return NULL;
    }
    
    data[size] = '\0';
    if (out_size) *out_size = size;
    return data;
}

static char *sha256_hash(const unsigned char *data, size_t len) {
    unsigned char hash[SHA256_DIGEST_LENGTH];
    SHA256(data, len, hash);
    
    char *hex = malloc(SHA256_DIGEST_LENGTH * 2 + 1);
    if (!hex) {
        fprintf(stderr, "Memory allocation failed\n");
        return NULL;
    }
    
    for (int i = 0; i < SHA256_DIGEST_LENGTH; i++) {
        sprintf(hex + i * 2, "%02x", hash[i]);
    }
    hex[SHA256_DIGEST_LENGTH * 2] = '\0';
    return hex;
}

static int ends_with(const char *str, const char *suffix) {
    size_t str_len = strlen(str);
    size_t suffix_len = strlen(suffix);
    if (suffix_len > str_len) return 0;
    return strcmp(str + str_len - suffix_len, suffix) == 0;
}

static int contains(const char *str, const char *substr) {
    return strstr(str, substr) != NULL;
}

static char *get_exe_dir(void) {
    char *path = malloc(MAX_PATH_LEN);
    if (!path) {
        fprintf(stderr, "Memory allocation failed\n");
        return NULL;
    }
    
    ssize_t len = readlink("/proc/self/exe", path, MAX_PATH_LEN - 1);
    if (len == -1) {
        fprintf(stderr, "Failed to get executable path: %s\n", strerror(errno));
        free(path);
        return NULL;
    }
    path[len] = '\0';
    
    // Remove executable name
    char *last_slash = strrchr(path, '/');
    if (last_slash) *last_slash = '\0';
    
    // Go up two directories (like parents[1])
    last_slash = strrchr(path, '/');
    if (last_slash) *last_slash = '\0';
    
    return path;
}

static int verify_extension(const char *archive_data, size_t archive_size, const char *root_path) {
    // Create in-memory zip
    unzFile zip = unzOpen2(archive_data, &archive_size, NULL);
    if (!zip) {
        fprintf(stderr, "Failed to open zip archive\n");
        return -1;
    }
    
    // Test zip integrity
    int err = unzGoToFirstFile(zip);
    while (err == UNZ_OK) {
        char filename[256];
        unz_file_info info;
        err = unzGetCurrentFileInfo(zip, &info, filename, sizeof(filename), NULL, 0, NULL, 0);
        if (err != UNZ_OK) break;
        
        err = unzOpenCurrentFile(zip);
        if (err != UNZ_OK) {
            fprintf(stderr, "Corrupt archive: %s\n", filename);
            unzClose(zip);
            return -1;
        }
        
        // Read and discard data to verify
        char buffer[BUFFER_SIZE];
        do {
            err = unzReadCurrentFile(zip, buffer, BUFFER_SIZE);
            if (err < 0) {
                fprintf(stderr, "Corrupt archive: %s\n", filename);
                unzCloseCurrentFile(zip);
                unzClose(zip);
                return -1;
            }
        } while (err > 0);
        
        unzCloseCurrentFile(zip);
        err = unzGoToNextFile(zip);
    }
    
    // Check manifest.json version
    err = unzLocateFile(zip, "manifest.json", 0);
    if (err != UNZ_OK) {
        fprintf(stderr, "manifest.json not found in archive\n");
        unzClose(zip);
        return -1;
    }
    
    err = unzOpenCurrentFile(zip);
    if (err != UNZ_OK) {
        fprintf(stderr, "Failed to open manifest.json\n");
        unzClose(zip);
        return -1;
    }
    
    // Read manifest content
    char manifest[BUFFER_SIZE];
    int total_read = 0;
    do {
        int read_size = unzReadCurrentFile(zip, manifest + total_read, BUFFER_SIZE - total_read - 1);
        if (read_size < 0) {
            fprintf(stderr, "Failed to read manifest.json\n");
            unzCloseCurrentFile(zip);
            unzClose(zip);
            return -1;
        }
        total_read += read_size;
    } while (total_read < BUFFER_SIZE - 1 && unzReadCurrentFile(zip, manifest + total_read, 1) > 0);
    manifest[total_read] = '\0';
    unzCloseCurrentFile(zip);
    
    // Parse JSON and check version
    json_object *root = json_tokener_parse(manifest);
    if (!root) {
        fprintf(stderr, "Failed to parse manifest.json\n");
        unzClose(zip);
        return -1;
    }
    
    json_object *version_obj;
    if (!json_object_object_get_ex(root, "version", &version_obj)) {
        fprintf(stderr, "version field not found in manifest.json\n");
        json_object_put(root);
        unzClose(zip);
        return -1;
    }
    
    const char *version = json_object_get_string(version_obj);
    if (strcmp(version, "0.8.2") != 0) {
        fprintf(stderr, "Wrong extension version: expected 0.8.2, got %s\n", version);
        json_object_put(root);
        unzClose(zip);
        return -1;
    }
    json_object_put(root);
    
    // Verify extension sources
    const char *sources[] = {"background.js", "content.js", "sidepanel.js", "sidepanel.html"};
    char source_path[MAX_PATH_LEN];
    
    for (int i = 0; i < 4; i++) {
        err = unzLocateFile(zip, sources[i], 0);
        if (err != UNZ_OK) {
            fprintf(stderr, "%s not found in archive\n", sources[i]);
            unzClose(zip);
            return -1;
        }
        
        err = unzOpenCurrentFile(zip);
        if (err != UNZ_OK) {
            fprintf(stderr, "Failed to open %s in archive\n", sources[i]);
            unzClose(zip);
            return -1;
        }
        
        // Read file content
        char *archive_content = malloc(BUFFER_SIZE);
        int total_read = 0;
        do {
            int read_size = unzReadCurrentFile(zip, archive_content + total_read, BUFFER_SIZE - total_read);
            if (read_size < 0) {
                fprintf(stderr, "Failed to read %s from archive\n", sources[i]);
                free(archive_content);
                unzCloseCurrentFile(zip);
                unzClose(zip);
                return -1;
            }
            total_read += read_size;
        } while (read_size > 0);
        archive_content[total_read] = '\0';
        unzCloseCurrentFile(zip);
        
        // Read expected file
        snprintf(source_path, sizeof(source_path), "%s/plugin-source/browser-extension/%s", root_path, sources[i]);
        size_t expected_size;
        char *expected_content = read_file(source_path, &expected_size);
        if (!expected_content) {
            fprintf(stderr, "Failed to read expected file: %s\n", source_path);
            free(archive_content);
            unzClose(zip);
            return -1;
        }
        
        if (total_read != expected_size || memcmp(archive_content, expected_content, total_read) != 0) {
            fprintf(stderr, "Extension source mismatch: %s\n", sources[i]);
            free(archive_content);
            free(expected_content);
            unzClose(zip);
            return -1;
        }
        
        free(archive_content);
        free(expected_content);
    }
    
    unzClose(zip);
    return 0;
}

int main(int argc, char *argv[]) {
    char *base_url = NULL;
    char *report_path = NULL;
    
    static struct option long_options[] = {
        {"base-url", required_argument, 0, 'b'},
        {"report", required_argument, 0, 'r'},
        {0, 0, 0, 0}
    };
    
    int opt;
    while ((opt = getopt_long(argc, argv, "b:r:", long_options, NULL)) != -1) {
        switch (opt) {
            case 'b':
                base_url = optarg;
                break;
            case 'r':
                report_path = optarg;
                break;
            default:
                fprintf(stderr, "Usage: %s --base-url URL --report FILE\n", argv[0]);
                return 1;
        }
    }
    
    if (!base_url || !report_path) {
        fprintf(stderr, "Usage: %s --base-url URL --report FILE\n", argv[0]);
        return 1;
    }
    
    // Get root directory (two levels up from executable)
    char *root = get_exe_dir();
    if (!root) {
        return 1;
    }
    
    // Construct checksum file path
    char checksum_path[MAX_PATH_LEN];
    snprintf(checksum_path, sizeof(checksum_path), "%s/public/downloads/tiktok-live-companion-0.8.2-SHA256.txt", root);
    
    // Read checksum file
    size_t checksum_size;
    char *checksum_content = read_file(checksum_path, &checksum_size);
    if (!checksum_content) {
        free(root);
        return 1;
    }
    
    // Initialize curl
    curl_global_init(CURL_GLOBAL_DEFAULT);
    CURL *curl = curl_easy_init();
    if (!curl) {
        fprintf(stderr, "Failed to initialize curl\n");
        free(root);
        free(checksum_content);
        return 1;
    }
    
    // Process each line in checksum file
    char *line = strtok(checksum_content, "\n");
    int result_count = 0;
    char **results = malloc(sizeof(char *) * 100); // Max 100 artifacts
    
    while (line) {
        // Skip empty lines
        if (strlen(line) == 0) {
            line = strtok(NULL, "\n");
            continue;
        }
        
        // Parse line: expected_hash  filename
        char *hash_end = strstr(line, "  ");
        if (!hash_end) {
            fprintf(stderr, "Invalid checksum line format: %s\n", line);
            line = strtok(NULL, "\n");
            continue;
        }
        
        char expected_hash[65];
        strncpy(expected_hash, line, hash_end - line);
        expected_hash[hash_end - line] = '\0';
        
        char *name = hash_end + 2;
        
        // Build URL
        char url[MAX_URL_LEN];
        snprintf(url, sizeof(url), "%s/downloads/%s", base_url, name);
        
        // Download file
        Buffer buffer = {NULL, 0};
        curl_easy_setopt(curl, CURLOPT_URL, url);
        curl_easy_setopt(curl, CURLOPT_WRITEFUNCTION, write_callback);
        curl_easy_setopt(curl, CURLOPT_WRITEDATA, &buffer);
        curl_easy_setopt(curl, CURLOPT_TIMEOUT, 30L);
        
        CURLcode res = curl_easy_perform(curl);
        if (res != CURLE_OK) {
            fprintf(stderr, "Failed to download %s: %s\n", name, curl_easy_strerror(res));
            free(buffer.data);
            line = strtok(NULL, "\n");
            continue;
        }
        
        // Calculate SHA256
        char *actual_hash = sha256_hash((unsigned char *)buffer.data, buffer.size);
        if (!actual_hash) {
            free(buffer.data);
            line = strtok(NULL, "\n");
            continue;
        }
        
        // Check against expected hash
        if (strcmp(actual_hash, expected_hash) != 0) {
            fprintf(stderr, "HTTP artifact mismatch: %s (hash mismatch)\n", name);
            free(actual_hash);
            free(buffer.data);
            line = strtok(NULL, "\n");
            continue;
        }
        
        // Check against local file
        char local_path[MAX_PATH_LEN];
        snprintf(local_path, sizeof(local_path), "%s/public/downloads/%s", root, name);
        size_t local_size;
        char *local_content = read_file(local_path, &local_size);
        if (!local_content) {
            fprintf(stderr, "Failed to read local file: %s\n", local_path);
            free(actual_hash);
            free(buffer.data);
            line = strtok(NULL, "\n");
            continue;
        }
        
        if (buffer.size != local_size || memcmp(buffer.data, local_content, buffer.size) != 0) {
            fprintf(stderr, "HTTP artifact mismatch: %s (content mismatch)\n", name);
            free(actual_hash);
            free(buffer.data);
            free(local_content);
            line = strtok(NULL, "\n");
            continue;
        }
        free(local_content);
        
        // Verify archive integrity
        if (ends_with(name, ".zip")) {
            if (verify_extension(buffer.data, buffer.size, root) != 0) {
                fprintf(stderr, "Corrupt archive: %s\n", name);
                free(actual_hash);
                free(buffer.data);
                line = strtok(NULL, "\n");
                continue;
            }
        }
        
        // Build result JSON
        char *result = malloc(1024);
        snprintf(result, 1024, 
            "{\"name\": \"%s\", \"sha256\": \"%s\", \"bytes\": %zu, \"verified\": true}",
            name, actual_hash, buffer.size);
        results[result_count++] = result;
        
        free(actual_hash);
        free(buffer.data);
        line = strtok(NULL, "\n");
    }
    
    // Write report
    FILE *report = fopen(report_path, "w");
    if (!report) {
        fprintf(stderr, "Failed to open report file: %s\n", report_path);
        free(root);
        free(checksum_content);
        curl_easy_cleanup(curl);
        curl_global_cleanup();
        return 1;
    }
    
    fprintf(report, "{\n");
    fprintf(report, "  \"base_url\": \"%s\",\n", base_url);
    fprintf(report, "  \"artifacts\": [\n");
    for (int i = 0; i < result_count; i++) {
        fprintf(report, "    %s", results[i]);
        if (i < result_count - 1) fprintf(report, ",");
        fprintf(report, "\n");
    }
    fprintf(report, "  ]\n");
    fprintf(report, "}\n");
    fclose(report);
    
    // Print results to stdout
    printf("{\n");
    for (int i = 0; i < result_count; i++) {
        printf("  %s", results[i]);
        if (i < result_count - 1) printf(",");
        printf("\n");
    }
    printf("}\n");
    
    // Cleanup
    for (int i = 0; i < result_count; i++) {
        free(results[i]);
    }
    free(results);
    free(root);
    free(checksum_content);
    curl_easy_cleanup(curl);
    curl_global_cleanup();
    
    return 0;
}
