// abstraction-provenance: {"artifact_sha256": "525468cd714ab723bba0fac8656a273af338b3c98a783120a69c1860cce7810a", "source_sha256": "23879e22856f8bcfb0ddda7c9b1d7b0d7f3af474cea8620c1f7c10511ef03ed5", "target_language": "c"}
// tiktok-common.js — portiert nach c
// Quelle: javascript, OpenClaw@gateway2:skills/tiktok-live/scripts/tiktok-common.js
// Erzeugt: 2026-12-19 durch ABSTRACTIONS_MANAGER.py

#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <ctype.h>
#include <math.h>
#include <errno.h>
#include <unistd.h>
#include <sys/loadavg.h>

#define MAX_USERNAME_LEN 24
#define MAX_LOAD_STRING_LEN 32
#define MAX_URL_LEN 2048
#define MAX_HOSTNAME_LEN 256
#define MAX_PATH_LEN 1024

typedef struct {
    int success;
    char status[64];
    char method[64];
    char username[64];
    char message[256];
    char url[MAX_URL_LEN];
    char** streams;
    int streams_count;
    char** allUrls;
    int allUrls_count;
} ExtractorResult;

typedef struct {
    int overloaded;
    double loadPerCpu;
    double maximum;
} LoadState;

typedef struct {
    char status[64];
    char reason[256];
} LiveState;

static const double DEFAULT_MAX_LOAD_PER_CPU = 1.5;

static const char* FAILURE_STATUSES[] = {
    "offline",
    "restricted",
    "overloaded",
    "dependency_missing",
    "technical_error"
};
static const int FAILURE_STATUSES_COUNT = 5;

static int is_failure_status(const char* status) {
    for (int i = 0; i < FAILURE_STATUSES_COUNT; i++) {
        if (strcmp(FAILURE_STATUSES[i], status) == 0) {
            return 1;
        }
    }
    return 0;
}

static int is_valid_username_char(char c) {
    return isalnum((unsigned char)c) || c == '.' || c == '_';
}

static int normalize_username(const char* raw, char* username_out, size_t out_size) {
    if (!raw) raw = "";
    
    // Trim leading/trailing whitespace
    const char* start = raw;
    while (*start && isspace((unsigned char)*start)) start++;
    
    // Skip leading @ symbols
    while (*start == '@') start++;
    
    // Trim trailing whitespace
    size_t len = strlen(start);
    while (len > 0 && isspace((unsigned char)start[len - 1])) len--;
    
    if (len == 0 || len > MAX_USERNAME_LEN) {
        fprintf(stderr, "Invalid TikTok username; expected 1-24 letters, digits, dots, or underscores\n");
        return -1;
    }
    
    // Check all characters
    for (size_t i = 0; i < len; i++) {
        if (!is_valid_username_char(start[i])) {
            fprintf(stderr, "Invalid TikTok username; expected 1-24 letters, digits, dots, or underscores\n");
            return -1;
        }
    }
    
    if ((size_t)snprintf(username_out, out_size, "%.*s", (int)len, start) >= out_size) {
        fprintf(stderr, "Username buffer too small\n");
        return -1;
    }
    
    return 0;
}

static LoadState load_state(const char* env_tiktok_test_load_per_cpu, 
                           const char* env_tiktok_max_load_per_cpu) {
    LoadState state = {0};
    
    int cpu_count = sysconf(_SC_NPROCESSORS_ONLN);
    if (cpu_count < 1) cpu_count = 1;
    
    double observed;
    if (env_tiktok_test_load_per_cpu && strlen(env_tiktok_test_load_per_cpu) > 0) {
        char* endptr;
        errno = 0;
        observed = strtod(env_tiktok_test_load_per_cpu, &endptr);
        if (errno != 0 || *endptr != '\0' || !isfinite(observed)) {
            fprintf(stderr, "Invalid TikTok load configuration\n");
            exit(EXIT_FAILURE);
        }
    } else {
        double loadavg[1];
        if (getloadavg(loadavg, 1) != 1) {
            fprintf(stderr, "Failed to get load average\n");
            exit(EXIT_FAILURE);
        }
        observed = loadavg[0] / cpu_count;
    }
    
    double maximum;
    if (env_tiktok_max_load_per_cpu && strlen(env_tiktok_max_load_per_cpu) > 0) {
        char* endptr;
        errno = 0;
        maximum = strtod(env_tiktok_max_load_per_cpu, &endptr);
        if (errno != 0 || *endptr != '\0' || !isfinite(maximum) || maximum <= 0) {
            fprintf(stderr, "Invalid TikTok load configuration\n");
            exit(EXIT_FAILURE);
        }
    } else {
        maximum = DEFAULT_MAX_LOAD_PER_CPU;
    }
    
    state.overloaded = observed > maximum;
    state.loadPerCpu = observed;
    state.maximum = maximum;
    
    return state;
}

static void enforce_load_limit(const char* method) {
    LoadState state = load_state(getenv("TIKTOK_TEST_LOAD_PER_CPU"), 
                                 getenv("TIKTOK_MAX_LOAD_PER_CPU"));
    
    if (!state.overloaded) return;
    
    fprintf(stderr, "{\"status\":\"overloaded\",\"method\":\"%s\","
            "\"loadPerCpu\":%.3f,\"maximum\":%.3f,"
            "\"message\":\"Host is overloaded; retry on another node or later\"}\n",
            method, state.loadPerCpu, state.maximum);
    exit(75);
}

static void live_href_selectors(const char* username, char** selectors) {
    char href[256];
    snprintf(href, sizeof(href), "/@%s/live", username);
    
    snprintf(selectors[0], 1024, "a[href=\"%s\"]", href);
    snprintf(selectors[1], 1024, "a[href^=\"%s?\"]", href);
}

static int is_allowed_stream_url(const char* value) {
    if (!value) return 0;
    
    // Simple URL parsing
    char url_copy[MAX_URL_LEN];
    strncpy(url_copy, value, MAX_URL_LEN - 1);
    url_copy[MAX_URL_LEN - 1] = '\0';
    
    // Extract protocol
    char* protocol_end = strstr(url_copy, "://");
    if (!protocol_end) return 0;
    *protocol_end = '\0';
    const char* protocol = url_copy;
    
    if (strcmp(protocol, "https") != 0) return 0;
    
    // Extract hostname and path
    char* host_start = protocol_end + 3;
    char* path_start = strchr(host_start, '/');
    if (!path_start) return 0;
    
    char hostname[MAX_HOSTNAME_LEN];
    size_t host_len = path_start - host_start;
    if (host_len >= MAX_HOSTNAME_LEN) return 0;
    strncpy(hostname, host_start, host_len);
    hostname[host_len] = '\0';
    
    // Convert hostname to lowercase
    for (size_t i = 0; i < host_len; i++) {
        hostname[i] = tolower((unsigned char)hostname[i]);
    }
    
    // Check for .flv in path
    const char* path = path_start;
    if (!strstr(path, ".flv")) return 0;
    
    // Check hostname pattern: tiktokcdn[-alphanum-]*.com
    const char* tiktokcdn = strstr(hostname, "tiktokcdn");
    if (!tiktokcdn) return 0;
    
    // Make sure it starts with tiktokcdn or .tiktokcdn
    if (tiktokcdn != hostname && *(tiktokcdn - 1) != '.') return 0;
    
    // Check it ends with .com
    const char* com = strstr(hostname, ".com");
    if (!com || com != hostname + strlen(hostname) - 4) return 0;
    
    // Check that after tiktokcdn there are only allowed chars until .com
    const char* after_tiktokcdn = tiktokcdn + 9; // strlen("tiktokcdn")
    while (after_tiktokcdn < com) {
        if (!isalnum((unsigned char)*after_tiktokcdn) && *after_tiktokcdn != '-') {
            return 0;
        }
        after_tiktokcdn++;
    }
    
    return 1;
}

static int is_successful_stream_response(int status, const char* value) {
    return status >= 200 && status < 300 && is_allowed_stream_url(value);
}

static const char* QUALITY_URL_PATTERN = "_(uhd_60|hd_60|origin|hd|sd|ld|ao)\\.(?:flv|m3u8)";

static char* quality_key_from_url(const char* value) {
    if (!value) return NULL;
    
    char url_copy[MAX_URL_LEN];
    strncpy(url_copy, value, MAX_URL_LEN - 1);
    url_copy[MAX_URL_LEN - 1] = '\0';
    
    // Extract path
    char* protocol_end = strstr(url_copy, "://");
    if (!protocol_end) return NULL;
    
    char* host_start = protocol_end + 3;
    char* path_start = strchr(host_start, '/');
    if (!path_start) return NULL;
    
    const char* path = path_start;
    
    // Simple regex matching for quality pattern
    const char* patterns[] = {"_uhd_60.", "_hd_60.", "_origin.", "_hd.", "_sd.", "_ld.", "_ao."};
    for (int i = 0; i < 7; i++) {
        const char* match = strstr(path, patterns[i]);
        if (match) {
            // Return the matched quality key
            static char result[16];
            const char* start = match + 1; // Skip underscore
            const char* end = strchr(start, '.');
            int len = (int)(end - start);
            if (len < 16) {
                strncpy(result, start, len);
                result[len] = '\0';
                return result;
            }
        }
    }
    
    return NULL;
}

static void normalize_extractor_result(const char* value_json, const char* method, 
                                      const char* username, ExtractorResult* result) {
    // Initialize result
    memset(result, 0, sizeof(ExtractorResult));
    strncpy(result->method, method, sizeof(result->method) - 1);
    strncpy(result->username, username, sizeof(result->username) - 1);
    
    // Check if value is a valid JSON object (simplified check)
    if (!value_json || strlen(value_json) == 0 || value_json[0] != '{') {
        result->success = 0;
        result->status[0] = 't';
        result->status[1] = 'e';
        result->status[2] = 'c';
        result->status[3] = 'h';
        result->status[4] = 'n';
        result->status[5] = 'i';
        result->status[6] = 'c';
        result->status[7] = '_';
        result->status[8] = 'e';
        result->status[9] = 'r';
        result->status[10] = 'r';
        result->status[11] = 'o';
        result->status[12] = 'r';
        result->status[13] = '\0';
        strncpy(result->message, "invalid extractor result", sizeof(result->message) - 1);
        return;
    }
    
    // Check for success field
    if (strstr(value_json, "\"success\":true") || strstr(value_json, "\"success\": true")) {
        // Check status is "live"
        if (!strstr(value_json, "\"status\":\"live\"") && !strstr(value_json, "\"status\": \"live\"")) {
            result->success = 0;
            result->status[0] = 't';
            result->status[1] = 'e';
            result->status[2] = 'c';
            result->status[3] = 'h';
            result->status[4] = 'n';
            result->status[5] = 'i';
            result->status[6] = 'c';
            result->status[7] = '_';
            result->status[8] = 'e';
            result->status[9] = 'r';
            result->status[10] = 'r';
            result->status[11] = 'o';
            result->status[12] = 'r';
            result->status[13] = '\0';
            strncpy(result->message, "invalid extractor result", sizeof(result->message) - 1);
            return;
        }
        
        // Check URL is allowed
        const char* url_start = strstr(value_json, "\"url\":\"");
        if (!url_start) {
            result->success = 0;
            result->status[0] = 't';
            result->status[1] = 'e';
            result->status[2] = 'c';
            result->status[3] = 'h';
            result->status[4] = 'n';
            result->status[5] = 'i';
            result->status[6] = 'c';
            result->status[7] = '_';
            result->status[8] = 'e';
            result->status[9] = 'r';
            result->status[10] = 'r';
            result->status[11] = 'o';
            result->status[12] = 'r';
            result->status[13] = '\0';
            strncpy(result->message, "invalid extractor result", sizeof(result->message) - 1);
            return;
        }
        url_start += 7;
        const char* url_end = strchr(url_start, '"');
        if (!url_end) {
            result->success = 0;
            result->status[0] = 't';
            result->status[1] = 'e';
            result->status[2] = 'c';
            result->status[3] = 'h';
            result->status[4] = 'n';
            result->status[5] = 'i';
            result->status[6] = 'c';
            result->status[7] = '_';
            result->status[8] = 'e';
            result->status[9] = 'r';
            result->status[10] = 'r';
            result->status[11] = 'o';
            result->status[12] = 'r';
            result->status[13] = '\0';
            strncpy(result->message, "invalid extractor result", sizeof(result->message) - 1);
            return;
        }
        
        size_t url_len = url_end - url_start;
        if (url_len >= MAX_URL_LEN) {
            result->success = 0;
            result->status[0] = 't';
            result->status[1] = 'e';
            result->status[2] = 'c';
            result->status[3] = 'h';
            result->status[4] = 'n';
            result->status[5] = 'i';
            result->status[6] = 'c';
            result->status[7] = '_';
            result->status[8] = 'e';
            result->status[9] = 'r';
            result->status[10] = 'r';
            result->status[11] = 'o';
            result->status[12] = 'r';
            result->status[13] = '\0';
            strncpy(result->message, "invalid extractor result", sizeof(result->message) - 1);
            return;
        }
        
        char url[MAX_URL_LEN];
        strncpy(url, url_start, url_len);
        url[url_len] = '\0';
        
        if (!is_allowed_stream_url(url)) {
            result->success = 0;
            result->status[0] = 't';
            result->status[1] = 'e';
            result->status[2] = 'c';
            result->status[3] = 'h';
            result->status[4] = 'n';
            result->status[5] = 'i';
            result->status[6] = 'c';
            result->status[7] = '_';
            result->status[8] = 'e';
            result->status[9] = 'r';
            result->status[10] = 'r';
            result->status[11] = 'o';
            result->status[12] = 'r';
            result->status[13] = '\0';
            strncpy(result->message, "invalid extractor result", sizeof(result->message) - 1);
            return;
        }
        
        // Valid success result
        result->success = 1;
        strncpy(result->status, "live", sizeof(result->status) - 1);
        strncpy(result->url, url, sizeof(result->url) - 1);
        return;
    }
    
    // Check for success=false
    if (strstr(value_json, "\"success\":false") || strstr(value_json, "\"success\": false")) {
        result->success = 0;
        
        // Extract status
        const char* status_start = strstr(value_json, "\"status\":\"");
        if (status_start) {
            status_start += 10;
            const char* status_end = strchr(status_start, '"');
            if (status_end) {
                size_t status_len = status_end - status_start;
                if (status_len < sizeof(result->status)) {
                    strncpy(result->status, status_start, status_len);
                    result->status[status_len] = '\0';
                }
            }
        }
        
        // Normalize status if not in failure list
        if (!is_failure_status(result->status)) {
            strncpy(result->status, "technical_error", sizeof(result->status) - 1);
        }
        
        // Extract method if present
        const char* method_start = strstr(value_json, "\"method\":\"");
        if (method_start) {
            method_start += 10;
            const char* method_end = strchr(method_start, '"');
            if (method_end) {
                size_t method_len = method_end - method_start;
                if (method_len < sizeof(result->method)) {
                    strncpy(result->method, method_start, method_len);
                    result->method[method_len] = '\0';
                }
            }
        }
        
        // Extract username if present
        const char* username_start = strstr(value_json, "\"username\":\"");
        if (username_start) {
            username_start += 12;
            const char* username_end = strchr(username_start, '"');
            if (username_end) {
                size_t username_len = username_end - username_start;
                if (username_len < sizeof(result->username)) {
                    strncpy(result->username, username_start, username_len);
                    result->username[username_len] = '\0';
                }
            }
        }
        
        return;
    }
    
    // Invalid success field
    result->success = 0;
    result->status[0] = 't';
    result->status[1] = 'e';
    result->status[2] = 'c';
    result->status[3] = 'h';
    result->status[4] = 'n';
    result->status[5] = 'i';
    result->status[6] = 'c';
    result->status[7] = '_';
    result->status[8] = 'e';
    result->status[9] = 'r';
    result->status[10] = 'r';
    result->status[11] = 'o';
    result->status[12] = 'r';
    result->status[13] = '\0';
    strncpy(result->message, "invalid extractor result", sizeof(result->message) - 1);
}

static const char* classify_final_failure(const ExtractorResult* results, int count) {
    int has_overloaded = 0;
    int has_restricted = 0;
    int has_technical_error = 0;
    int has_offline = 0;
    int has_dependency_missing = 0;
    
    for (int i = 0; i < count; i++) {
        if (!results[i].success && is_failure_status(results[i].status)) {
            if (strcmp(results[i].status, "overloaded") == 0) has_overloaded = 1;
            else if (strcmp(results[i].status, "restricted") == 0) has_restricted = 1;
            else if (strcmp(results[i].status, "technical_error") == 0) has_technical_error = 1;
            else if (strcmp(results[i].status, "offline") == 0) has_offline = 1;
            else if (strcmp(results[i].status, "dependency_missing") == 0) has_dependency_missing = 1;
        }
    }
    
    if (has_overloaded) return "overloaded";
    if (has_restricted) return "restricted";
    if (has_technical_error) return "technical_error";
    if (has_offline) return "offline";
    if (has_dependency_missing) return "dependency_missing";
    return "technical_error";
}

static int exit_code_for_result(const ExtractorResult* result) {
    if (result && result->success == 1 && strcmp(result->status, "live") == 0) {
        return 0;
    }
    if (result && strcmp(result->status, "overloaded") == 0) {
        return 75;
    }
    if (result && (strcmp(result->status, "offline") == 0 || strcmp(result->status, "restricted") == 0)) {
        return 1;
    }
    return 2;
}

static LiveState classify_direct_live_state(const char* username, const char* current_path,
                                           const char* title, const char* body_text,
                                           int successful_stream_response) {
    LiveState state = {0};
    
    char expected_path[256];
    snprintf(expected_path, sizeof(expected_path), "/@%s/live", username);
    
    if (strcmp(current_path, expected_path) != 0) {
        strncpy(state.status, "offline", sizeof(state.status) - 1);
        strncpy(state.reason, "target live page redirected", sizeof(state.reason) - 1);
        return state;
    }
    
    if (successful_stream_response) {
        strncpy(state.status, "live", sizeof(state.status) - 1);
        strncpy(state.reason, "successful TikTok CDN stream response", sizeof(state.reason) - 1);
        return state;
    }
    
    // Normalize body and title
    char normalized_body[4096];
    char normalized_title[1024];
    
    // Normalize body: collapse whitespace and lowercase
    int j = 0;
    int prev_space = 0;
    for (size_t i = 0; body_text && body_text[i]; i++) {
        if (isspace((unsigned char)body_text[i])) {
            if (!prev_space && j > 0) {
                normalized_body[j++] = ' ';
                prev_space = 1;
            }
        } else {
            normalized_body[j++] = tolower((unsigned char)body_text[i]);
            prev_space = 0;
        }
    }
    if (j > 0 && normalized_body[j-1] == ' ') j--;
    normalized_body[j] = '\0';
    
    // Normalize title: lowercase
    j = 0;
    for (size_t i = 0; title && title[i]; i++) {
        normalized_title[j++] = tolower((unsigned char)title[i]);
    }
    normalized_title[j] = '\0';
    
    // Check account live title
    char account_live_title_check[256];
    snprintf(account_live_title_check, sizeof(account_live_title_check), "(@%s) is live", 
             strcasecmp(username, "username") == 0 ? "username" : username);
    int account_live_title = strstr(normalized_title, account_live_title_check) != NULL;
    
    // Check ended markers
    const char* ended_markers[] = {
        "live has ended",
        "das live ist beendet",
        "live wurde beendet",
        "dieses live ist beendet",
        "stream has ended"
    };
    for (int i = 0; i < 5; i++) {
        if (strstr(normalized_body, ended_markers[i])) {
            strncpy(state.status, "offline", sizeof(state.status) - 1);
            strncpy(state.reason, "target live page reports ended stream", sizeof(state.reason) - 1);
            return state;
        }
    }
    
    // Check restriction markers
    const char* restriction_markers[] = {
        "dieses live enthält themen, die von einigen als unangenehm empfunden werden könnten",
        "melde dich an, um das beste aus deiner tiktok-erfahrung herauszuholen",
        "bei tiktok anmelden",
        "melde dich an für das volle live-erlebnis",
        "melde dich an für das vollständige erlebnis",
        "this live may contain content that could be uncomfortable",
        "log in to tiktok",
        "log in for the full live experience",
        "mature content",
        "age-restricted",
        "viewer discretion"
    };
    
    if (account_live_title) {
        for (int i = 0; i < 11; i++) {
            if (strstr(normalized_body, restriction_markers[i])) {
                strncpy(state.status, "restricted", sizeof(state.status) - 1);
                strncpy(state.reason, "target live page requires authentication", sizeof(state.reason) - 1);
                return state;
            }
        }
        
        strncpy(state.status, "restricted", sizeof(state.status) - 1);
        strncpy(state.reason, "target is live but no accessible media response was available", sizeof(state.reason) - 1);
        return state;
    }
    
    strncpy(state.status, "offline", sizeof(state.status) - 1);
    strncpy(state.reason, "no account-specific live signal", sizeof(state.reason) - 1);
    return state;
}

static int forced_offline(const char* method, const char* username) {
    if (getenv("TIKTOK_TEST_OFFLINE") == NULL || strcmp(getenv("TIKTOK_TEST_OFFLINE"), "1") != 0) {
        return 0;
    }
    
    fprintf(stderr, "{\"success\":false,\"status\":\"offline\",\"method\":\"%s\","
            "\"username\":\"%s\",\"message\":\"forced offline test mode\"}\n",
            method, username);
    return 1;
}
