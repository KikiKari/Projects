// abstraction-provenance: {"artifact_sha256": "78b4b55a24ffe3f623e4792f037924ae70f8852b296601f690aa69c1efe23c34", "source_sha256": "f76d25200d74ebc530580d7a7afb24c88ee8981f06c4d1734500f4cc830c4fe9", "target_language": "c"}
// scrape_to_markdown.py — portiert nach c
// Quelle: python, OpenClaw@gateway1:skills/web-markdown-scraper/scripts/scrape_to_markdown.py
// auch in: OpenClaw@gateway2:skills/web-markdown-scraper/scripts/scrape_to_markdown.py
// Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <ctype.h>
#include <curl/curl.h>
#include <libxml/HTMLparser.h>
#include <libxml/xpath.h>
#include <libxml/xpathInternals.h>
#include <json-c/json.h>

#define MAX_URLS 1000
#define MAX_LINE_LENGTH 2048
#define MAX_TITLE_LENGTH 512
#define MAX_FILENAME_LENGTH 256
#define MAX_SELECTOR_LENGTH 256

typedef struct {
    char *data;
    size_t size;
} MemoryStruct;

typedef struct {
    char url[2048];
    int ok;
    char title[MAX_TITLE_LENGTH];
    long status;
    char selector_used[MAX_SELECTOR_LENGTH];
    char backend[128];
    char *markdown;
    char preview[1201];
    char output_markdown_file[1024];
    char error[512];
} ResultItem;

typedef struct {
    char **urls;
    int count;
    char selector[256];
    int js;
    char wait_selector[256];
    int preserve_links;
    int body_width;
    int timeout;
    char output_dir[512];
    char automatch_domain[256];
} Args;

static size_t WriteMemoryCallback(void *contents, size_t size, size_t nmemb, void *userp) {
    size_t realsize = size * nmemb;
    MemoryStruct *mem = (MemoryStruct *)userp;

    char *ptr = realloc(mem->data, mem->size + realsize + 1);
    if (!ptr) {
        fprintf(stderr, "Not enough memory (realloc returned NULL)\n");
        return 0;
    }

    mem->data = ptr;
    memcpy(&(mem->data[mem->size]), contents, realsize);
    mem->size += realsize;
    mem->data[mem->size] = 0;

    return realsize;
}

char* strdup_safe(const char* str) {
    if (!str) return NULL;
    char* new_str = malloc(strlen(str) + 1);
    if (new_str) strcpy(new_str, str);
    return new_str;
}

void free_result_item(ResultItem* item) {
    if (item->markdown) {
        free(item->markdown);
    }
}

int is_valid_url(const char* url) {
    if (!url || strlen(url) == 0) return 0;
    if (strncmp(url, "http://", 7) == 0 || strncmp(url, "https://", 8) == 0) {
        const char* host_start = strstr(url, "://");
        if (host_start) {
            host_start += 3;
            return strchr(host_start, '/') != NULL || strlen(host_start) > 0;
        }
    }
    return 0;
}

char* slugify(const char* text, int max_len) {
    if (!text) return strdup("page");
    
    char* result = malloc(max_len + 1);
    int j = 0;
    
    for (int i = 0; text[i] && j < max_len - 1; i++) {
        char c = text[i];
        if (isalnum(c) || c == '-' || c == '_') {
            result[j++] = tolower(c);
        } else if (isspace(c)) {
            result[j++] = '-';
        }
    }
    
    result[j] = '\0';
    
    // Remove multiple dashes
    int write_idx = 0;
    int prev_dash = 0;
    for (int i = 0; result[i] && write_idx < max_len - 1; i++) {
        if (result[i] == '-') {
            if (!prev_dash) {
                result[write_idx++] = '-';
                prev_dash = 1;
            }
        } else {
            result[write_idx++] = result[i];
            prev_dash = 0;
        }
    }
    
    result[write_idx] = '\0';
    
    // Trim leading/trailing dashes
    while (write_idx > 0 && result[write_idx - 1] == '-') result[--write_idx] = '\0';
    int start = 0;
    while (result[start] == '-') start++;
    if (start > 0) {
        memmove(result, result + start, write_idx - start + 1);
    }
    
    if (strlen(result) == 0) {
        strcpy(result, "page");
    }
    
    return result;
}

char* extract_title_from_html(const char* html) {
    if (!html) return strdup("");
    
    const char* title_start = strcasestr(html, "<title");
    if (!title_start) return strdup("");
    
    title_start = strchr(title_start, '>');
    if (!title_start) return strdup("");
    title_start++;
    
    const char* title_end = strcasestr(title_start, "</title>");
    if (!title_end) return strdup("");
    
    int len = title_end - title_start;
    char* title = malloc(len + 1);
    strncpy(title, title_start, len);
    title[len] = '\0';
    
    // Remove HTML tags from title
    int write_idx = 0;
    int in_tag = 0;
    for (int i = 0; title[i]; i++) {
        if (title[i] == '<') {
            in_tag = 1;
        } else if (title[i] == '>') {
            in_tag = 0;
        } else if (!in_tag) {
            title[write_idx++] = title[i];
        }
    }
    title[write_idx] = '\0';
    
    // Normalize whitespace
    write_idx = 0;
    int prev_space = 1;
    for (int i = 0; title[i]; i++) {
        if (isspace(title[i])) {
            if (!prev_space) {
                title[write_idx++] = ' ';
                prev_space = 1;
            }
        } else {
            title[write_idx++] = title[i];
            prev_space = 0;
        }
    }
    title[write_idx] = '\0';
    
    return title;
}

char* html_to_text_simple(const char* html) {
    if (!html) return strdup("");
    
    int len = strlen(html);
    char* text = malloc(len + 1);
    int write_idx = 0;
    int in_tag = 0;
    int prev_newline = 0;
    
    for (int i = 0; html[i]; i++) {
        if (html[i] == '<') {
            in_tag = 1;
            if (write_idx > 0 && text[write_idx - 1] != '\n') {
                text[write_idx++] = ' ';
            }
        } else if (html[i] == '>') {
            in_tag = 0;
        } else if (!in_tag) {
            if (html[i] == '\n' || html[i] == '\r') {
                if (!prev_newline) {
                    text[write_idx++] = '\n';
                    prev_newline = 1;
                }
            } else if (isspace(html[i])) {
                if (!prev_newline && write_idx > 0) {
                    text[write_idx++] = ' ';
                    prev_newline = 0;
                }
            } else {
                text[write_idx++] = html[i];
                prev_newline = 0;
            }
        }
    }
    
    text[write_idx] = '\0';
    return text;
}

char* simple_html_to_markdown(const char* html) {
    if (!html) return strdup("");
    
    char* text = html_to_text_simple(html);
    int len = strlen(text);
    
    // Normalize multiple newlines
    char* result = malloc(len * 2 + 1);
    int write_idx = 0;
    int newlines = 0;
    
    for (int i = 0; text[i]; i++) {
        if (text[i] == '\n') {
            newlines++;
            if (newlines <= 2) {
                result[write_idx++] = '\n';
            }
        } else {
            result[write_idx++] = text[i];
            newlines = 0;
        }
    }
    
    result[write_idx] = '\0';
    free(text);
    
    // Trim trailing whitespace
    while (write_idx > 0 && isspace(result[write_idx - 1])) {
        result[--write_idx] = '\0';
    }
    
    return result;
}

int fetch_page(const char* url, MemoryStruct* chunk, long* status_code, int timeout) {
    CURL *curl_handle;
    CURLcode res;
    
    curl_handle = curl_easy_init();
    if (!curl_handle) {
        return 0;
    }
    
    curl_easy_setopt(curl_handle, CURLOPT_URL, url);
    curl_easy_setopt(curl_handle, CURLOPT_WRITEFUNCTION, WriteMemoryCallback);
    curl_easy_setopt(curl_handle, CURLOPT_WRITEDATA, (void *)chunk);
    curl_easy_setopt(curl_handle, CURLOPT_USERAGENT, "scrape-to-markdown/1.0");
    curl_easy_setopt(curl_handle, CURLOPT_FOLLOWLOCATION, 1L);
    curl_easy_setopt(curl_handle, CURLOPT_TIMEOUT, (long)timeout);
    
    res = curl_easy_perform(curl_handle);
    
    if (res != CURLE_OK) {
        curl_easy_cleanup(curl_handle);
        return 0;
    }
    
    curl_easy_getinfo(curl_handle, CURLINFO_RESPONSE_CODE, status_code);
    curl_easy_cleanup(curl_handle);
    return 1;
}

char* get_domain_from_url(const char* url) {
    if (!url) return strdup("");
    
    const char* start = url;
    if (strncmp(url, "http://", 7) == 0) {
        start = url + 7;
    } else if (strncmp(url, "https://", 8) == 0) {
        start = url + 8;
    }
    
    const char* end = strchr(start, '/');
    if (!end) end = start + strlen(start);
    
    int len = end - start;
    char* domain = malloc(len + 1);
    strncpy(domain, start, len);
    domain[len] = '\0';
    
    return domain;
}

void save_markdown_file(const char* dir, const char* filename, const char* content) {
    char filepath[1024];
    snprintf(filepath, sizeof(filepath), "%s/%s", dir, filename);
    
    FILE* file = fopen(filepath, "w");
    if (file) {
        fputs(content, file);
        fclose(file);
    }
}

void create_output_directory(const char* dir) {
    // In a real implementation, you'd use mkdir here
    // For now we'll just assume it exists or gets created externally
}

int load_urls_from_file(const char* filename, char** urls, int max_urls) {
    FILE* file = fopen(filename, "r");
    if (!file) return 0;
    
    char line[MAX_LINE_LENGTH];
    int count = 0;
    
    while (fgets(line, sizeof(line), file) && count < max_urls) {
        // Trim whitespace
        char* end = line + strlen(line) - 1;
        while (end > line && isspace(*end)) end--;
        *(end + 1) = '\0';
        
        char* start = line;
        while (*start && isspace(*start)) start++;
        
        // Skip empty lines and comments
        if (*start && *start != '#') {
            urls[count] = strdup(start);
            count++;
        }
    }
    
    fclose(file);
    return count;
}

void process_url(const char* url, Args* args, ResultItem* item) {
    MemoryStruct chunk;
    chunk.data = malloc(1);
    chunk.size = 0;
    long status_code = 0;
    
    item->ok = 0;
    strcpy(item->url, url);
    item->status = 0;
    item->selector_used[0] = '\0';
    item->backend[0] = '\0';
    item->markdown = NULL;
    item->preview[0] = '\0';
    item->output_markdown_file[0] = '\0';
    item->error[0] = '\0';
    
    if (!fetch_page(url, &chunk, &status_code, args->timeout)) {
        strcpy(item->error, "Failed to fetch page");
        free(chunk.data);
        return;
    }
    
    item->status = status_code;
    strcpy(item->backend, "libcurl");
    
    // Extract HTML content (simplified version)
    char* html_content = chunk.data;
    if (!html_content || strlen(html_content) == 0) {
        strcpy(item->error, "No HTML content received");
        free(chunk.data);
        return;
    }
    
    // Extract title
    char* title = extract_title_from_html(html_content);
    if (!title || strlen(title) == 0) {
        char* domain = get_domain_from_url(url);
        strcpy(item->title, domain);
        free(domain);
    } else {
        strncpy(item->title, title, MAX_TITLE_LENGTH - 1);
        item->title[MAX_TITLE_LENGTH - 1] = '\0';
        free(title);
    }
    
    // Convert to markdown
    item->markdown = simple_html_to_markdown(html_content);
    
    // Create preview
    int preview_len = strlen(item->markdown);
    if (preview_len > 1200) preview_len = 1200;
    strncpy(item->preview, item->markdown, preview_len);
    item->preview[preview_len] = '\0';
    
    // Save markdown file
    char* domain = get_domain_from_url(url);
    char* slug = slugify(item->title, 50);
    char filename[256];
    snprintf(filename, sizeof(filename), "%s-%s.md", domain, slug);
    free(slug);
    free(domain);
    
    save_markdown_file(args->output_dir, filename, item->markdown);
    snprintf(item->output_markdown_file, sizeof(item->output_markdown_file), "%s/%s", args->output_dir, filename);
    
    item->ok = 1;
    free(chunk.data);
}

json_object* result_item_to_json(ResultItem* item) {
    json_object* obj = json_object_new_object();
    
    json_object_object_add(obj, "url", json_object_new_string(item->url));
    json_object_object_add(obj, "ok", json_object_new_boolean(item->ok));
    json_object_object_add(obj, "title", json_object_new_string(item->title));
    json_object_object_add(obj, "status", json_object_new_int(item->status));
    json_object_object_add(obj, "selector_used", json_object_new_string(item->selector_used[0] ? item->selector_used : ""));
    json_object_object_add(obj, "backend", json_object_new_string(item->backend[0] ? item->backend : ""));
    json_object_object_add(obj, "markdown", json_object_new_string(item->markdown ? item->markdown : ""));
    json_object_object_add(obj, "preview", json_object_new_string(item->preview));
    json_object_object_add(obj, "output_markdown_file", json_object_new_string(item->output_markdown_file[0] ? item->output_markdown_file : ""));
    json_object_object_add(obj, "error", json_object_new_string(item->error[0] ? item->error : ""));
    
    return obj;
}

void save_index_file(const char* dir, ResultItem* results, int count) {
    char filepath[1024];
    snprintf(filepath, sizeof(filepath), "%s/index.json", dir);
    
    json_object* root = json_object_new_object();
    json_object* results_array = json_object_new_array();
    
    int success_count = 0;
    for (int i = 0; i < count; i++) {
        if (results[i].ok) success_count++;
        json_object_array_add(results_array, result_item_to_json(&results[i]));
    }
    
    json_object_object_add(root, "ok", json_object_new_boolean(success_count > 0));
    json_object_object_add(root, "count", json_object_new_int(count));
    json_object_object_add(root, "success_count", json_object_new_int(success_count));
    json_object_object_add(root, "failure_count", json_object_new_int(count - success_count));
    json_object_object_add(root, "output_index_file", json_object_new_string(filepath));
    json_object_object_add(root, "results", results_array);
    
    FILE* file = fopen(filepath, "w");
    if (file) {
        const char* json_str = json_object_to_json_string_ext(root, JSON_C_TO_STRING_PRETTY);
        fputs(json_str, file);
        fclose(file);
    }
    
    printf("%s\n", json_object_to_json_string(root));
    json_object_put(root);
}

int main(int argc, char *argv[]) {
    Args args = {0};
    char* urls[MAX_URLS];
    int url_count = 0;
    
    // Default values
    strcpy(args.output_dir, "outputs");
    args.timeout = 30;
    
    // Parse command line arguments
    for (int i = 1; i < argc; i++) {
        if (strcmp(argv[i], "--url") == 0 && i + 1 < argc) {
            urls[url_count++] = strdup(argv[++i]);
        } else if (strcmp(argv[i], "--url-file") == 0 && i + 1 < argc) {
            url_count += load_urls_from_file(argv[++i], &urls[url_count], MAX_URLS - url_count);
        } else if (strcmp(argv[i], "--selector") == 0 && i + 1 < argc) {
            strncpy(args.selector, argv[++i], sizeof(args.selector) - 1);
        } else if (strcmp(argv[i], "--js") == 0) {
            args.js = 1;
        } else if (strcmp(argv[i], "--wait-selector") == 0 && i + 1 < argc) {
            strncpy(args.wait_selector, argv[++i], sizeof(args.wait_selector) - 1);
        } else if (strcmp(argv[i], "--preserve-links") == 0) {
            args.preserve_links = 1;
        } else if (strcmp(argv[i], "--body-width") == 0 && i + 1 < argc) {
            args.body_width = atoi(argv[++i]);
        } else if (strcmp(argv[i], "--timeout") == 0 && i + 1 < argc) {
            args.timeout = atoi(argv[++i]);
        } else if (strcmp(argv[i], "--output-dir") == 0 && i + 1 < argc) {
            strncpy(args.output_dir, argv[++i], sizeof(args.output_dir) - 1);
        } else if (strcmp(argv[i], "--automatch-domain") == 0 && i + 1 < argc) {
            strncpy(args.automatch_domain, argv[++i], sizeof(args.automatch_domain) - 1);
        }
    }
    
    if (url_count == 0) {
        json_object* error_obj = json_object_new_object();
        json_object_object_add(error_obj, "ok", json_object_new_boolean(0));
        json_object_object_add(error_obj, "error", json_object_new_string("No URLs provided"));
        printf("%s\n", json_object_to_json_string(error_obj));
        json_object_put(error_obj);
        return 1;
    }
    
    // Validate URLs
    for (int i = 0; i < url_count; i++) {
        if (!is_valid_url(urls[i])) {
            json_object* error_obj = json_object_new_object();
            json_object_object_add(error_obj, "ok", json_object_new_boolean(0));
            json_object_object_add(error_obj, "error", json_object_new_string("Invalid URL"));
            printf("%s\n", json_object_to_json_string(error_obj));
            json_object_put(error_obj);
            return 1;
        }
    }
    
    // Initialize curl
    curl_global_init(CURL_GLOBAL_DEFAULT);
    
    // Create output directory
    create_output_directory(args.output_dir);
    
    // Process URLs
    ResultItem results[MAX_URLS];
    for (int i = 0; i < url_count; i++) {
        process_url(urls[i], &args, &results[i]);
    }
    
    // Save index file
    save_index_file(args.output_dir, results, url_count);
    
    // Cleanup
    for (int i = 0; i < url_count; i++) {
        free(urls[i]);
        free_result_item(&results[i]);
    }
    
    curl_global_cleanup();
    return 0;
}
