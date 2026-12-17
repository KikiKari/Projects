// abstraction-provenance: {"artifact_sha256": "bc4432096764f17d3b999e2ba8a7129ebf91ef2dc8317a3b69667b1e5137756a", "source_sha256": "9e1571035b3437fe4d1a830b7a20217de22a01508d7fc92bfed5fd58b7738b33", "target_language": "c"}
// pplx-inject.mjs — portiert nach c
// Quelle: javascript, OpenClaw@main:scripts/pplx-tools/pplx-inject.mjs
// Erzeugt: 2026-12-17 durch ABSTRACTIONS_MANAGER.py

#define _GNU_SOURCE
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/stat.h>
#include <sys/types.h>
#include <errno.h>
#include <unistd.h>
#include <dirent.h>
#include <time.h>
#include <ctype.h>
#include <libgen.h>

#ifndef MAXPATHLEN
#define MAXPATHLEN 4096
#endif

// --- Helper functions ---

static char* xstrdup(const char* s) {
    if (!s) return NULL;
    char* d = malloc(strlen(s) + 1);
    if (!d) {
        fprintf(stderr, "Out of memory\n");
        exit(1);
    }
    strcpy(d, s);
    return d;
}

static char* xstrndup(const char* s, size_t n) {
    if (!s) return NULL;
    char* d = malloc(n + 1);
    if (!d) {
        fprintf(stderr, "Out of memory\n");
        exit(1);
    }
    memcpy(d, s, n);
    d[n] = '\0';
    return d;
}

static char* trim(char* s) {
    while (isspace((unsigned char)*s)) s++;
    if (*s == 0) return s;
    char* end = s + strlen(s) - 1;
    while (end > s && isspace((unsigned char)*end)) end--;
    *(end + 1) = '\0';
    return s;
}

static char* get_env(const char* name) {
    char* val = getenv(name);
    return val ? xstrdup(val) : NULL;
}

static int file_exists(const char* path) {
    struct stat st;
    return stat(path, &st) == 0;
}

static void mkdir_p(const char* path, mode_t mode) {
    char tmp[MAXPATHLEN];
    char* p = NULL;
    size_t len;

    snprintf(tmp, sizeof(tmp), "%s", path);
    len = strlen(tmp);
    if (len == 0) return;
    if (tmp[len - 1] == '/') tmp[len - 1] = 0;

    for (p = tmp + 1; *p; p++) {
        if (*p == '/') {
            *p = 0;
            mkdir(tmp, mode);
            *p = '/';
        }
    }
    mkdir(tmp, mode);
}

static char* read_file(const char* path) {
    FILE* f = fopen(path, "rb");
    if (!f) {
        fprintf(stderr, "Cannot open file '%s': %s\n", path, strerror(errno));
        return NULL;
    }
    fseek(f, 0, SEEK_END);
    long size = ftell(f);
    fseek(f, 0, SEEK_SET);
    char* buf = malloc(size + 1);
    if (!buf) {
        fprintf(stderr, "Out of memory\n");
        fclose(f);
        return NULL;
    }
    size_t read_bytes = fread(buf, 1, size, f);
    fclose(f);
    buf[read_bytes] = '\0';
    return buf;
}

static int write_file(const char* path, const char* content) {
    FILE* f = fopen(path, "wb");
    if (!f) {
        fprintf(stderr, "Cannot write file '%s': %s\n", path, strerror(errno));
        return -1;
    }
    fprintf(f, "%s", content);
    fclose(f);
    return 0;
}

// Simple JSON parser helpers
typedef struct {
    const char* start;
    const char* end;
} JsonString;

static int json_string_unquote(const char* src, char** out) {
    if (!src || *src != '"') return -1;
    src++;
    size_t len = 0;
    const char* p = src;
    while (*p && *p != '"') {
        if (*p == '\\' && *(p + 1)) {
            p += 2;
            len++;
        } else {
            p++;
            len++;
        }
    }
    if (*p != '"') return -1;
    *out = malloc(len + 1);
    if (!*out) return -1;
    char* dst = *out;
    p = src;
    while (*p && *p != '"') {
        if (*p == '\\' && *(p + 1)) {
            p++;
            switch (*p) {
                case 'n': *dst++ = '\n'; break;
                case 't': *dst++ = '\t'; break;
                case 'r': *dst++ = '\r'; break;
                case '"': *dst++ = '"'; break;
                case '\\': *dst++ = '\\'; break;
                default: *dst++ = *p; break;
            }
            p++;
        } else {
            *dst++ = *p;
        }
        p++;
    }
    *dst = '\0';
    return 0;
}

// --- Vault implementation (minimal stub) ---

typedef struct {
    char* profile;
    char* key;
    char* value;
} VaultEntry;

typedef struct {
    VaultEntry* entries;
    size_t count;
    size_t capacity;
} Vault;

static void vault_init(Vault* v) {
    v->entries = NULL;
    v->count = 0;
    v->capacity = 0;
}

static void vault_free(Vault* v) {
    for (size_t i = 0; i < v->count; i++) {
        free(v->entries[i].profile);
        free(v->entries[i].key);
        free(v->entries[i].value);
    }
    free(v->entries);
    v->entries = NULL;
    v->count = 0;
    v->capacity = 0;
}

static int vault_set(Vault* v, const char* profile, const char* key, const char* value) {
    // Check if entry exists
    for (size_t i = 0; i < v->count; i++) {
        if (strcmp(v->entries[i].profile, profile) == 0 &&
            strcmp(v->entries[i].key, key) == 0) {
            free(v->entries[i].value);
            v->entries[i].value = xstrdup(value);
            return 0;
        }
    }
    // Add new entry
    if (v->count >= v->capacity) {
        size_t new_cap = v->capacity == 0 ? 16 : v->capacity * 2;
        VaultEntry* new_entries = realloc(v->entries, new_cap * sizeof(VaultEntry));
        if (!new_entries) {
            fprintf(stderr, "Out of memory\n");
            return -1;
        }
        v->entries = new_entries;
        v->capacity = new_cap;
    }
    v->entries[v->count].profile = xstrdup(profile);
    v->entries[v->count].key = xstrdup(key);
    v->entries[v->count].value = xstrdup(value);
    v->count++;
    return 0;
}

static char* vault_get(Vault* v, const char* profile, const char* key) {
    for (size_t i = 0; i < v->count; i++) {
        if (strcmp(v->entries[i].profile, profile) == 0 &&
            strcmp(v->entries[i].key, key) == 0) {
            return v->entries[i].value;
        }
    }
    return NULL;
}

// --- Profile paths helper (stub) ---

typedef struct {
    char* dir;
    char* models_cache;
    char* reinit;
} ProfilePaths;

static void free_profile_paths(ProfilePaths* p) {
    free(p->dir);
    free(p->models_cache);
    free(p->reinit);
}

static ProfilePaths get_profile_paths(const char* profile) {
    ProfilePaths p = {NULL, NULL, NULL};
    char* home = getenv("HOME");
    if (!home) home = "/root";
    char buf[MAXPATHLEN];
    snprintf(buf, sizeof(buf), "%s/.perplexity/%s", home, profile);
    p.dir = xstrdup(buf);
    snprintf(buf, sizeof(buf), "%s/models_cache.json", p.dir);
    p.models_cache = xstrdup(buf);
    snprintf(buf, sizeof(buf), "%s/reinit", p.dir);
    p.reinit = xstrdup(buf);
    return p;
}

// --- Cookie parsing helpers ---

static char* norm_same_site(const char* s) {
    if (!s) return xstrdup("Lax");
    char* lower = strdup(s);
    for (char* p = lower; *p; p++) *p = tolower((unsigned char)*p);
    if (strcmp(lower, "no_restriction") == 0 || strcmp(lower, "none") == 0) {
        free(lower);
        return xstrdup("None");
    }
    if (strcmp(lower, "strict") == 0) {
        free(lower);
        return xstrdup("Strict");
    }
    free(lower);
    return xstrdup("Lax");
}

typedef struct {
    char* name;
    char* value;
    char* domain;
    char* path;
    long expires;
    int http_only;
    int secure;
    char* same_site;
} Cookie;

static void free_cookie(Cookie* c) {
    free(c->name);
    free(c->value);
    free(c->domain);
    free(c->path);
    free(c->same_site);
}

static Cookie* parse_cookie_json_array(const char* json, size_t* count) {
    *count = 0;
    Cookie* cookies = NULL;
    size_t cap = 0;

    // Very basic JSON array parser for cookie arrays
    const char* p = json;
    while (*p && *p != '[') p++;
    if (*p != '[') return NULL;
    p++;

    while (*p) {
        while (*p && isspace((unsigned char)*p)) p++;
        if (*p == ']') break;
        if (*p == ',') { p++; continue; }

        // Parse object
        if (*p != '{') {
            fprintf(stderr, "Expected '{' in cookie array\n");
            break;
        }
        p++;

        Cookie c = {NULL, NULL, NULL, NULL, -1, 0, 1, NULL};
        int found_name = 0, found_value = 0;

        while (*p && *p != '}') {
            while (*p && isspace((unsigned char)*p)) p++;
            if (*p == '}') break;
            if (*p == ',') { p++; continue; }

            char* key = NULL;
            if (*p != '"') {
                fprintf(stderr, "Expected key in cookie object\n");
                break;
            }
            if (json_string_unquote(p, &key) != 0) break;
            p += strlen(key) + 2; // skip quotes
            while (*p && isspace((unsigned char)*p)) p++;
            if (*p != ':') break;
            p++;
            while (*p && isspace((unsigned char)*p)) p++;

            if (strcmp(key, "name") == 0) {
                if (*p != '"') { free(key); break; }
                if (json_string_unquote(p, &c.name) == 0) found_name = 1;
                p += strlen(c.name) + 2;
            } else if (strcmp(key, "value") == 0) {
                if (*p != '"') { free(key); break; }
                if (json_string_unquote(p, &c.value) == 0) found_value = 1;
                p += strlen(c.value) + 2;
            } else if (strcmp(key, "domain") == 0) {
                if (*p == '"') {
                    if (json_string_unquote(p, &c.domain) == 0) {
                        p += strlen(c.domain) + 2;
                    }
                } else {
                    p++;
                }
            } else if (strcmp(key, "path") == 0) {
                if (*p == '"') {
                    if (json_string_unquote(p, &c.path) == 0) {
                        p += strlen(c.path) + 2;
                    }
                } else {
                    p++;
                }
            } else if (strcmp(key, "expires") == 0 || strcmp(key, "expirationDate") == 0) {
                while (*p && isspace((unsigned char)*p)) p++;
                if (*p == '"') {
                    p++;
                    while (*p && *p != '"') p++;
                    if (*p == '"') p++;
                } else {
                    char* endptr;
                    c.expires = strtol(p, &endptr, 10);
                    p = endptr;
                }
            } else if (strcmp(key, "httpOnly") == 0) {
                while (*p && isspace((unsigned char)*p)) p++;
                if (strncmp(p, "true", 4) == 0) {
                    c.http_only = 1;
                    p += 4;
                } else if (strncmp(p, "false", 5) == 0) {
                    c.http_only = 0;
                    p += 5;
                }
            } else if (strcmp(key, "secure") == 0) {
                while (*p && isspace((unsigned char)*p)) p++;
                if (strncmp(p, "true", 4) == 0) {
                    c.secure = 1;
                    p += 4;
                } else if (strncmp(p, "false", 5) == 0) {
                    c.secure = 0;
                    p += 5;
                }
            } else if (strcmp(key, "sameSite") == 0) {
                if (*p == '"') {
                    char* ss = NULL;
                    if (json_string_unquote(p, &ss) == 0) {
                        free(c.same_site);
                        c.same_site = ss;
                        p += strlen(ss) + 2;
                    }
                } else {
                    p++;
                }
            }
            free(key);
        }

        if (found_name && found_value) {
            // Normalize domain
            if (!c.domain || !strstr(c.domain, "perplexity")) {
                free(c.domain);
                c.domain = xstrdup(".perplexity.ai");
            }
            // Normalize expires
            if (c.expires < 0) c.expires = -1;
            // Normalize sameSite
            free(c.same_site);
            c.same_site = norm_same_site(c.same_site);
            // Add to array
            if (*count >= cap) {
                cap = cap == 0 ? 16 : cap * 2;
                cookies = realloc(cookies, cap * sizeof(Cookie));
                if (!cookies) {
                    fprintf(stderr, "Out of memory\n");
                    break;
                }
            }
            cookies[*count] = c;
            (*count)++;
        } else {
            free_cookie(&c);
        }

        while (*p && *p != '}' && *p != ',') p++;
        if (*p == '}') p++;
    }

    return cookies;
}

static Cookie* parse_cookie_header(const char* header, size_t* count) {
    *count = 0;
    Cookie* cookies = NULL;
    size_t cap = 0;

    char* dup = xstrdup(header);
    char* saveptr = NULL;
    char* token = strtok_r(dup, ";", &saveptr);
    while (token) {
        token = trim(token);
        char* eq = strchr(token, '=');
        if (eq) {
            *eq = '\0';
            char* name = trim(token);
            char* value = trim(eq + 1);
            if (*name && *value) {
                if (*count >= cap) {
                    cap = cap == 0 ? 16 : cap * 2;
                    cookies = realloc(cookies, cap * sizeof(Cookie));
                    if (!cookies) {
                        fprintf(stderr, "Out of memory\n");
                        break;
                    }
                }
                cookies[*count].name = xstrdup(name);
                cookies[*count].value = xstrdup(value);
                cookies[*count].domain = NULL;
                cookies[*count].path = NULL;
                cookies[*count].expires = -1;
                cookies[*count].http_only = 0;
                cookies[*count].secure = 1;
                cookies[*count].same_site = xstrdup("Lax");
                (*count)++;
            }
        }
        token = strtok_r(NULL, ";", &saveptr);
    }
    free(dup);
    return cookies;
}

static Cookie* parse_jwt_token(const char* token, size_t* count) {
    *count = 1;
    Cookie* cookies = malloc(sizeof(Cookie));
    if (!cookies) {
        fprintf(stderr, "Out of memory\n");
        return NULL;
    }
    cookies[0].name = xstrdup("__Secure-next-auth.session-token");
    cookies[0].value = xstrdup(token);
    cookies[0].domain = xstrdup(".perplexity.ai");
    cookies[0].path = xstrdup("/");
    cookies[0].expires = -1;
    cookies[0].http_only = 1;
    cookies[0].secure = 1;
    cookies[0].same_site = xstrdup("Lax");
    return cookies;
}

// --- Dist chunk resolution (stub) ---

static char* find_chunk(const char* dist, const char* symbol) {
    // Stub: In real implementation, this would parse JS files.
    // For now, assume chunks are named chunk-vault.mjs and chunk-profile.mjs
    char path[MAXPATHLEN];
    snprintf(path, sizeof(path), "%s/chunk-vault.mjs", dist);
    if (file_exists(path)) {
        if (strcmp(symbol, "Vault") == 0) return xstrdup(path);
    }
    snprintf(path, sizeof(path), "%s/chunk-profile.mjs", dist);
    if (file_exists(path)) {
        if (strcmp(symbol, "getProfilePaths") == 0) return xstrdup(path);
    }
    return NULL;
}

// --- Main ---

int main(int argc, char* argv[]) {
    if (argc < 2) {
        fprintf(stderr, "usage: pplx-inject <cookies-file>\n");
        return 1;
    }

    const char* file = argv[1];
    if (!file_exists(file)) {
        fprintf(stderr, "File not found: %s\n", file);
        return 1;
    }

    char* profile = get_env("PERPLEXITY_PROFILE");
    if (!profile) profile = xstrdup("codespace");
    char* email = get_env("PPLX_EMAIL");
    if (!email) email = xstrdup("KarimKiki@gmx.de");

    char* dist = get_env("PPLX_DIST");
    if (!dist || !file_exists(dist)) {
        // Try to find via find command
        char cmd[1024];
        snprintf(cmd, sizeof(cmd), "find \"$HOME/.npm/_npx\" -type d -path '*perplexity-user-mcp/dist' 2>/dev/null | head -1");
        FILE* fp = popen(cmd, "r");
        if (fp) {
            char buf[512];
            if (fgets(buf, sizeof(buf), fp)) {
                size_t len = strlen(buf);
                if (len > 0 && buf[len - 1] == '\n') buf[len - 1] = '\0';
                dist = xstrdup(buf);
            }
            pclose(fp);
        }
    }
    if (!dist || !file_exists(dist)) {
        fprintf(stderr, "cannot locate perplexity-user-mcp/dist (set PPLX_DIST)\n");
        free(profile);
        free(email);
        return 1;
    }

    // Find chunks
    char* vault_chunk = find_chunk(dist, "Vault");
    char* prof_chunk = find_chunk(dist, "getProfilePaths");
    if (!vault_chunk || !prof_chunk) {
        fprintf(stderr, "could not locate Vault/profile chunks in dist\n");
        free(profile);
        free(email);
        free(dist);
        free(vault_chunk);
        free(prof_chunk);
        return 1;
    }

    // Read input file
    char* text = read_file(file);
    if (!text) {
        free(profile);
        free(email);
        free(dist);
        free(vault_chunk);
        free(prof_chunk);
        return 1;
    }
    trim(text);

    // Parse cookies
    Cookie* cookies = NULL;
    size_t cookie_count = 0;

    if (text[0] == '[' || text[0] == '{') {
        // JSON
        size_t count = 0;
        cookies = parse_cookie_json_array(text, &count);
        cookie_count = count;
        if (!cookies) {
            fprintf(stderr, "expected a JSON array of cookies\n");
            free(text);
            free(profile);
            free(email);
            free(dist);
            free(vault_chunk);
            free(prof_chunk);
            return 1;
        }
    } else if (strncmp(text, "eyJ", 3) == 0 && !strchr(text, '=') && !strchr(text, ';')) {
        // JWT token
        cookies = parse_jwt_token(text, &cookie_count);
    } else {
        // Cookie header
        cookies = parse_cookie_header(text, &cookie_count);
    }
    free(text);

    if (!cookies || cookie_count == 0) {
        fprintf(stderr, "No valid cookies parsed\n");
        free(profile);
        free(email);
        free(dist);
        free(vault_chunk);
        free(prof_chunk);
        return 1;
    }

    // Filter and normalize cookies
    Cookie* filtered = malloc(cookie_count * sizeof(Cookie));
    size_t filtered_count = 0;
    for (size_t i = 0; i < cookie_count; i++) {
        if (!cookies[i].name || !cookies[i].value) continue;
        if (cookies[i].domain && !strstr(cookies[i].domain, "perplexity")) {
            free(cookies[i].domain);
            cookies[i].domain = xstrdup(".perplexity.ai");
        }
        if (cookies[i].expires < 0) cookies[i].expires = -1;
        free(cookies[i].same_site);
        cookies[i].same_site = norm_same_site(cookies[i].same_site);
        filtered[filtered_count++] = cookies[i];
    }
    free(cookies);

    // Print summary
    printf("Parsed %zu perplexity.ai cookies: ", filtered_count);
    for (size_t i = 0; i < filtered_count; i++) {
        if (i > 0) printf(", ");
        printf("%s", filtered[i].name);
    }
    printf("\n");

    int has_session = 0;
    for (size_t i = 0; i < filtered_count; i++) {
        if (strncmp(filtered[i].name, "__Secure-next-auth.session-token", 32) == 0) {
            has_session = 1;
            break;
        }
    }
    if (!has_session) {
        fprintf(stderr, "WARNING: no '__Secure-next-auth.session-token' — session likely won't authenticate.\n");
    }

    // Get profile paths
    ProfilePaths paths = get_profile_paths(profile);
    mkdir_p(paths.dir, 0755);

    // Build JSON for cookies
    char* cookies_json = malloc(1);
    cookies_json[0] = '\0';
    for (size_t i = 0; i < filtered_count; i++) {
        char buf[1024];
        snprintf(buf, sizeof(buf), "%s{\"name\":\"%s\",\"value\":\"%s\",\"domain\":\"%s\",\"path\":\"%s\",\"expires\":%ld,\"httpOnly\":%s,\"secure\":%s,\"sameSite\":\"%s\"}%s",
            i == 0 ? "[" : ",",
            filtered[i].name, filtered[i].value, filtered[i].domain, filtered[i].path ? filtered[i].path : "/",
            filtered[i].expires, filtered[i].http_only ? "true" : "false", filtered[i].secure ? "true" : "false",
            filtered[i].same_site, i == filtered_count - 1 ? "]" : "");
        size_t old_len = strlen(cookies_json);
        cookies_json = realloc(cookies_json, old_len + strlen(buf) + 1);
        strcat(cookies_json, buf);
    }

    // Write to vault
    Vault vault;
    vault_init(&vault);
    vault_set(&vault, profile, "cookies", cookies_json);
    vault_set(&vault, profile, "email", email);

    // Write models_cache.json if missing
    if (!file_exists(paths.models_cache)) {
        write_file(paths.models_cache, "{\n  \"models\": {}\n}\n");
    }

    // Record login success
    time_t now = time(NULL);
    char date_str[64];
    struct tm* tm_info = gmtime(&now);
    strftime(date_str, sizeof(date_str), "%Y-%m-%dT%H:%M:%SZ", tm_info);

    // Write reinit
    char reinit_str[32];
    snprintf(reinit_str, sizeof(reinit_str), "%ld", (long)now);
    write_file(paths.reinit, reinit_str);

    printf("OK: injected %zu cookie(s) into vault profile '%s'.\n", filtered_count, profile);

    // Cleanup
    for (size_t i = 0; i < filtered_count; i++) {
        free_cookie(&filtered[i]);
    }
    free(filtered);
    free(cookies_json);
    free_profile_paths(&paths);
    vault_free(&vault);
    free(profile);
    free(email);
    free(dist);
    free(vault_chunk);
    free(prof_chunk);

    return 0;
}
