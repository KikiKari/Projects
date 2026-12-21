// abstraction-provenance: {"artifact_sha256": "c72235bac39dc69e96f54140d1a273157b61fc227858cdc7107294827a2192e5", "source_sha256": "4557114fc136c3240a55751a5790e051212e1e8b1c6e659b65b474a2cc2aff14", "target_language": "c"}
// update_readme_stats.py — portiert nach c
// Quelle: python, OpenClaw@main:scripts/update_readme_stats.py
// Erzeugt: 2026-12-21 durch ABSTRACTIONS_MANAGER.py

#include <curl/curl.h>
#include <regex.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <ctype.h>

typedef struct {
    const char *name;
    const char *slug;
} Skill;

static const Skill skills[] = {
    {"Cluster Gateway", "cluster-gateway"},
    {"MCP Tool Utils", "mcp-tool-utils"},
    {"Reports Creator", "reports-creator"},
    {"Relay Node", "relay-node"},
    {"JSON Utils", "json-utils"},
    {"Log Collector", "log-collector"},
    {"TikTok Live Monitor", "tiktok-live-monitor"},
    {"Doc Scraper", "doc-scraper"},
    {"Workspace Database Manager", "workspace-database-manager"},
    {"Scripting Utils", "scripting-utils"}
};

#define SKILL_COUNT (sizeof(skills) / sizeof(skills[0]))
#define API_BASE "https://clawhub.ai/api/v1"

typedef struct JsonNode {
    char *key;
    char *value;
    int type;
    struct JsonNode *child;
    struct JsonNode *next;
} JsonNode;

enum {
    JSON_OBJECT,
    JSON_ARRAY,
    JSON_STRING,
    JSON_PRIMITIVE
};

typedef struct {
    char *data;
    size_t length;
    size_t capacity;
} Buffer;

typedef struct {
    const char *text;
    size_t position;
    int failed;
} JsonParser;

typedef struct {
    char *data;
    size_t size;
} HttpResponse;

typedef struct {
    char *downloads;
    char *version;
    char *security;
    int available;
} SkillStats;

static int buffer_reserve(Buffer *buffer, size_t extra)
{
    size_t needed = buffer->length + extra + 1;
    if (needed <= buffer->capacity)
        return 1;

    size_t capacity = buffer->capacity ? buffer->capacity : 128;
    while (capacity < needed)
        capacity *= 2;

    char *data = realloc(buffer->data, capacity);
    if (!data)
        return 0;
    buffer->data = data;
    buffer->capacity = capacity;
    return 1;
}

static int buffer_append_n(Buffer *buffer, const char *text, size_t length)
{
    if (!buffer_reserve(buffer, length))
        return 0;
    memcpy(buffer->data + buffer->length, text, length);
    buffer->length += length;
    buffer->data[buffer->length] = '\0';
    return 1;
}

static int buffer_append(Buffer *buffer, const char *text)
{
    return buffer_append_n(buffer, text, strlen(text));
}

static char *buffer_take(Buffer *buffer)
{
    if (!buffer->data) {
        buffer->data = calloc(1, 1);
        buffer->capacity = buffer->data ? 1 : 0;
    }
    char *result = buffer->data;
    buffer->data = NULL;
    buffer->length = buffer->capacity = 0;
    return result;
}

static void skip_whitespace(JsonParser *parser)
{
    while (isspace((unsigned char)parser->text[parser->position]))
        parser->position++;
}

static int append_utf8(Buffer *buffer, unsigned int codepoint)
{
    char bytes[4];
    size_t count;

    if (codepoint <= 0x7F) {
        bytes[0] = (char)codepoint;
        count = 1;
    } else if (codepoint <= 0x7FF) {
        bytes[0] = (char)(0xC0 | (codepoint >> 6));
        bytes[1] = (char)(0x80 | (codepoint & 0x3F));
        count = 2;
    } else if (codepoint <= 0xFFFF) {
        bytes[0] = (char)(0xE0 | (codepoint >> 12));
        bytes[1] = (char)(0x80 | ((codepoint >> 6) & 0x3F));
        bytes[2] = (char)(0x80 | (codepoint & 0x3F));
        count = 3;
    } else {
        bytes[0] = (char)(0xF0 | (codepoint >> 18));
        bytes[1] = (char)(0x80 | ((codepoint >> 12) & 0x3F));
        bytes[2] = (char)(0x80 | ((codepoint >> 6) & 0x3F));
        bytes[3] = (char)(0x80 | (codepoint & 0x3F));
        count = 4;
    }
    return buffer_append_n(buffer, bytes, count);
}

static int parse_hex4(const char *text, unsigned int *value)
{
    unsigned int result = 0;
    for (int i = 0; i < 4; i++) {
        unsigned char c = (unsigned char)text[i];
        int digit;
        if (c >= '0' && c <= '9')
            digit = c - '0';
        else if (c >= 'a' && c <= 'f')
            digit = c - 'a' + 10;
        else if (c >= 'A' && c <= 'F')
            digit = c - 'A' + 10;
        else
            return 0;
        result = (result << 4) | (unsigned int)digit;
    }
    *value = result;
    return 1;
}

static char *parse_json_string(JsonParser *parser)
{
    Buffer result = {0};

    if (parser->text[parser->position] != '"') {
        parser->failed = 1;
        return NULL;
    }
    parser->position++;

    while (parser->text[parser->position] &&
           parser->text[parser->position] != '"') {
        unsigned char c = (unsigned char)parser->text[parser->position++];

        if (c == '\\') {
            char escaped = parser->text[parser->position++];
            switch (escaped) {
            case '"':  c = '"'; break;
            case '\\': c = '\\'; break;
            case '/':  c = '/'; break;
            case 'b':  c = '\b'; break;
            case 'f':  c = '\f'; break;
            case 'n':  c = '\n'; break;
            case 'r':  c = '\r'; break;
            case 't':  c = '\t'; break;
            case 'u': {
                unsigned int codepoint;
                if (!parse_hex4(parser->text + parser->position, &codepoint)) {
                    parser->failed = 1;
                    free(result.data);
                    return NULL;
                }
                parser->position += 4;

                if (codepoint >= 0xD800 && codepoint <= 0xDBFF &&
                    parser->text[parser->position] == '\\' &&
                    parser->text[parser->position + 1] == 'u') {
                    unsigned int low;
                    if (parse_hex4(parser->text + parser->position + 2, &low) &&
                        low >= 0xDC00 && low <= 0xDFFF) {
                        parser->position += 6;
                        codepoint = 0x10000 +
                            ((codepoint - 0xD800) << 10) + (low - 0xDC00);
                    }
                }
                if (!append_utf8(&result, codepoint)) {
                    parser->failed = 1;
                    free(result.data);
                    return NULL;
                }
                continue;
            }
            default:
                parser->failed = 1;
                free(result.data);
                return NULL;
            }
        }

        if (!buffer_append_n(&result, (const char *)&c, 1)) {
            parser->failed = 1;
            free(result.data);
            return NULL;
        }
    }

    if (parser->text[parser->position] != '"') {
        parser->failed = 1;
        free(result.data);
        return NULL;
    }
    parser->position++;

    if (!result.data)
        return calloc(1, 1);
    return buffer_take(&result);
}

static JsonNode *new_json_node(int type)
{
    JsonNode *node = calloc(1, sizeof(*node));
    if (node)
        node->type = type;
    return node;
}

static void append_child(JsonNode *parent, JsonNode *child)
{
    if (!parent->child) {
        parent->child = child;
        return;
    }
    JsonNode *last = parent->child;
    while (last->next)
        last = last->next;
    last->next = child;
}

static JsonNode *parse_json_value(JsonParser *parser);

static JsonNode *parse_json_container(JsonParser *parser, int type)
{
    char closing = type == JSON_OBJECT ? '}' : ']';
    JsonNode *container = new_json_node(type);
    if (!container) {
        parser->failed = 1;
        return NULL;
    }

    parser->position++;
    skip_whitespace(parser);

    if (parser->text[parser->position] == closing) {
        parser->position++;
        return container;
    }

    while (!parser->failed) {
        char *key = NULL;
        if (type == JSON_OBJECT) {
            key = parse_json_string(parser);
            if (!key) {
                parser->failed = 1;
                break;
            }
            skip_whitespace(parser);
            if (parser->text[parser->position++] != ':') {
                free(key);
                parser->failed = 1;
                break;
            }
            skip_whitespace(parser);
        }

        JsonNode *child = parse_json_value(parser);
        if (!child) {
            free(key);
            parser->failed = 1;
            break;
        }
        child->key = key;
        append_child(container, child);

        skip_whitespace(parser);
        if (parser->text[parser->position] == closing) {
            parser->position++;
            return container;
        }
        if (parser->text[parser->position++] != ',') {
            parser->failed = 1;
            break;
        }
        skip_whitespace(parser);
    }

    return container;
}

static JsonNode *parse_json_value(JsonParser *parser)
{
    skip_whitespace(parser);
    char c = parser->text[parser->position];

    if (c == '{')
        return parse_json_container(parser, JSON_OBJECT);
    if (c == '[')
        return parse_json_container(parser, JSON_ARRAY);
    if (c == '"') {
        JsonNode *node = new_json_node(JSON_STRING);
        if (!node) {
            parser->failed = 1;
            return NULL;
        }
        node->value = parse_json_string(parser);
        if (!node->value)
            parser->failed = 1;
        return node;
    }

    size_t start = parser->position;
    while (parser->text[parser->position] &&
           !isspace((unsigned char)parser->text[parser->position]) &&
           parser->text[parser->position] != ',' &&
           parser->text[parser->position] != ']' &&
           parser->text[parser->position] != '}')
        parser->position++;

    if (parser->position == start) {
        parser->failed = 1;
        return NULL;
    }

    JsonNode *node = new_json_node(JSON_PRIMITIVE);
    if (!node) {
        parser->failed = 1;
        return NULL;
    }
    size_t length = parser->position - start;
    node->value = malloc(length + 1);
    if (!node->value) {
        free(node);
        parser->failed = 1;
        return NULL;
    }
    memcpy(node->value, parser->text + start, length);
    node->value[length] = '\0';
    return node;
}

static void free_json(JsonNode *node)
{
    while (node) {
        JsonNode *next = node->next;
        free_json(node->child);
        free(node->key);
        free(node->value);
        free(node);
        node = next;
    }
}

static JsonNode *json_get(JsonNode *object, const char *key)
{
    if (!object || object->type != JSON_OBJECT)
        return NULL;
    for (JsonNode *child = object->child; child; child = child->next) {
        if (child->key && strcmp(child->key, key) == 0)
            return child;
    }
    return NULL;
}

static int json_truthy(JsonNode *node)
{
    if (!node || (node->type == JSON_PRIMITIVE &&
                  strcmp(node->value, "null") == 0))
        return 0;
    if (node->type == JSON_PRIMITIVE) {
        if (strcmp(node->value, "false") == 0)
            return 0;
        if (strcmp(node->value, "true") == 0)
            return 1;
        char *end = NULL;
        double number = strtod(node->value, &end);
        if (end && *end == '\0')
            return number != 0.0;
    }
    if (node->type == JSON_STRING)
        return node->value && node->value[0] != '\0';
    return 1;
}

static size_t receive_data(void *contents, size_t size, size_t count, void *user)
{
    size_t bytes = size * count;
    HttpResponse *response = user;
    char *data = realloc(response->data, response->size + bytes + 1);
    if (!data)
        return 0;
    response->data = data;
    memcpy(response->data + response->size, contents, bytes);
    response->size += bytes;
    response->data[response->size] = '\0';
    return bytes;
}

static char *fetch_skill(const char *slug, const char *token, char **error)
{
    char url[512];
    snprintf(url, sizeof(url), "%s/skills/%s", API_BASE, slug);

    HttpResponse response = {0};
    CURL *curl = curl_easy_init();
    if (!curl) {
        *error = strdup("could not initialize HTTP client");
        return NULL;
    }

    struct curl_slist *headers = NULL;
    headers = curl_slist_append(headers, "Accept: application/json");
    if (token && token[0]) {
        char *authorization = malloc(strlen(token) + 16);
        if (!authorization) {
            curl_slist_free_all(headers);
            curl_easy_cleanup(curl);
            *error = strdup("out of memory");
            return NULL;
        }
        sprintf(authorization, "Authorization: Bearer %s", token);
        headers = curl_slist_append(headers, authorization);
        free(authorization);
    }

    curl_easy_setopt(curl, CURLOPT_URL, url);
    curl_easy_setopt(curl, CURLOPT_HTTPHEADER, headers);
    curl_easy_setopt(curl, CURLOPT_TIMEOUT, 10L);
    curl_easy_setopt(curl, CURLOPT_FAILONERROR, 1L);
    curl_easy_setopt(curl, CURLOPT_WRITEFUNCTION, receive_data);
    curl_easy_setopt(curl, CURLOPT_WRITEDATA, &response);

    CURLcode result = curl_easy_perform(curl);
    if (result != CURLE_OK) {
        *error = strdup(curl_easy_strerror(result));
        free(response.data);
        response.data = NULL;
    } else if (!response.data) {
        response.data = calloc(1, 1);
    }

    curl_slist_free_all(headers);
    curl_easy_cleanup(curl);

    if (!response.data)
        return NULL;

    JsonParser parser = {response.data, 0, 0};
    JsonNode *root = parse_json_value(&parser);
    skip_whitespace(&parser);
    if (parser.failed || !root || response.data[parser.position] != '\0') {
        free_json(root);
        free(response.data);
        *error = strdup("invalid JSON response");
        return NULL;
    }
    free(response.data);
    return (char *)root;
}

static JsonNode *fetch_skill_json(const char *slug, const char *token, char **error)
{
    char url[512];
    snprintf(url, sizeof(url), "%s/skills/%s", API_BASE, slug);

    HttpResponse response = {0};
    CURL *curl = curl_easy_init();
    if (!curl) {
        *error = strdup("could not initialize HTTP client");
        return NULL;
    }

    struct curl_slist *headers = NULL;
    headers = curl_slist_append(headers, "Accept: application/json");
    if (token && token[0]) {
        char *authorization = malloc(strlen(token) + 16);
        if (!authorization) {
            curl_slist_free_all(headers);
            curl_easy_cleanup(curl);
            *error = strdup("out of memory");
            return NULL;
        }
        sprintf(authorization, "Authorization: Bearer %s", token);
        headers = curl_slist_append(headers, authorization);
        free(authorization);
    }

    curl_easy_setopt(curl, CURLOPT_URL, url);
    curl_easy_setopt(curl, CURLOPT_HTTPHEADER, headers);
    curl_easy_setopt(curl, CURLOPT_TIMEOUT, 10L);
    curl_easy_setopt(curl, CURLOPT_FAILONERROR, 1L);
    curl_easy_setopt(curl, CURLOPT_WRITEFUNCTION, receive_data);
    curl_easy_setopt(curl, CURLOPT_WRITEDATA, &response);

    CURLcode result = curl_easy_perform(curl);
    if (result != CURLE_OK) {
        *error = strdup(curl_easy_strerror(result));
        free(response.data);
        response.data = NULL;
    } else if (!response.data) {
        response.data = calloc(1, 1);
    }

    curl_slist_free_all(headers);
    curl_easy_cleanup(curl);

    if (!response.data)
        return NULL;

    JsonParser parser = {response.data, 0, 0};
    JsonNode *root = parse_json_value(&parser);
    skip_whitespace(&parser);
    if (parser.failed || !root || response.data[parser.position] != '\0') {
        free_json(root);
        free(response.data);
        *error = strdup("invalid JSON response");
        return NULL;
    }
    free(response.data);
    return root;
}

static void parse_skill(JsonNode *data, SkillStats *stats)
{
    JsonNode *skill = json_get(data, "skill");
    JsonNode *skill_stats = json_get(skill, "stats");
    JsonNode *downloads = json_get(skill_stats, "downloads");
    JsonNode *latest = json_get(data, "latestVersion");
    JsonNode *version = json_get(latest, "version");
    JsonNode *moderation = json_get(data, "moderation");

    stats->downloads = strdup(downloads && downloads->value ?
                              downloads->value : "0");

    const char *version_text = version && version->value ?
                               version->value : "1.0.0";
    if (version_text[0] == 'v')
        stats->version = strdup(version_text);
    else {
        stats->version = malloc(strlen(version_text) + 2);
        if (stats->version) {
            stats->version[0] = 'v';
            strcpy(stats->version + 1, version_text);
        }
    }

    if (!moderation ||
        (moderation->type == JSON_PRIMITIVE &&
         strcmp(moderation->value, "null") == 0)) {
        stats->security = strdup("✅ Pass");
    } else {
        JsonNode *blocked = json_get(moderation, "isMalwareBlocked");
        stats->security = strdup(json_truthy(blocked) ?
                                 "🚫 Blocked" : "🔍 Review");
    }

    stats->available = stats->downloads && stats->version && stats->security;
}

static char *regex_escape(const char *text)
{
    Buffer escaped = {0};
    const char *special = ".\\[*^$()+?{|";
    for (; *text; text++) {
        if (strchr(special, *text) && !buffer_append_n(&escaped, "\\", 1)) {
            free(escaped.data);
            return NULL;
        }
        if (!buffer_append_n(&escaped, text, 1)) {
            free(escaped.data);
            return NULL;
        }
    }
    return buffer_take(&escaped);
}

static char *replace_download_count(const char *content, const char *name,
                                   const char *downloads, int *changed)
{
    char *escaped_name = regex_escape(name);
    if (!escaped_name)
        return NULL;

    size_t pattern_size = strlen(escaped_name) + 96;
    char *pattern = malloc(pattern_size);
    if (!pattern) {
        free(escaped_name);
        return NULL;
    }
    snprintf(pattern, pattern_size,
             "(\\|[[:space:]]*\\[?%s\\]?[^|]*\\|[^|]*\\|)"
             "[[:space:]]*[0-9]+[[:space:]]*(\\|)", escaped_name);
    free(escaped_name);

    regex_t regex;
    if (regcomp(&regex, pattern, REG_EXTENDED | REG_ICASE) != 0) {
        free(pattern);
        return NULL;
    }
    free(pattern);

    Buffer output = {0};
    const char *cursor = content;
    regmatch_t matches[3];
    *changed = 0;

    while (regexec(&regex, cursor, 3, matches, 0) == 0) {
        if (matches[0].rm_so < 0 || matches[0].rm_eo <= matches[0].rm_so ||
            matches[1].rm_so < 0 || matches[2].rm_so < 0) {
            break;
        }

        if (!buffer_append_n(&output, cursor, (size_t)matches[1].rm_eo) ||
            !buffer_append(&output, " ") ||
            !buffer_append(&output, downloads) ||
            !buffer_append(&output, " ") ||
            !buffer_append_n(&output, cursor + matches[2].rm_so,
                             (size_t)(matches[2].rm_eo - matches[2].rm_so))) {
            regfree(&regex);
            free(output.data);
            return NULL;
        }

        cursor += matches[0].rm_eo;
        *changed = 1;
    }

    if (!buffer_append(&output, cursor)) {
        regfree(&regex);
        free(output.data);
        return NULL;
    }

    regfree(&regex);
    return buffer_take(&output);
}

static char *read_file(const char *path)
{
    FILE *file = fopen(path, "rb");
    if (!file)
        return NULL;
    if (fseek(file, 0, SEEK_END) != 0) {
        fclose(file);
        return NULL;
    }
    long size = ftell(file);
    if (size < 0 || fseek(file, 0, SEEK_SET) != 0) {
        fclose(file);
        return NULL;
    }
    char *content = malloc((size_t)size + 1);
    if (!content) {
        fclose(file);
        return NULL;
    }
    size_t read_size = fread(content, 1, (size_t)size, file);
    if (read_size != (size_t)size && ferror(file)) {
        free(content);
        fclose(file);
        return NULL;
    }
    content[read_size] = '\0';
    fclose(file);
    return content;
}

int main(void)
{
    const char *token = getenv("CLAWHUB_TOKEN");
    SkillStats stats[SKILL_COUNT] = {{0}};
    int errors = 0;
    size_t fetched = 0;

    if (curl_global_init(CURL_GLOBAL_DEFAULT) != 0) {
        fprintf(stderr, "Unable to initialize HTTP client.\n");
        return 1;
    }

    for (size_t i = 0; i < SKILL_COUNT; i++) {
        char *error = NULL;
        JsonNode *data = fetch_skill_json(skills[i].slug, token, &error);

        if (!data) {
            fprintf(stderr, "  ERR %s: %s\n", skills[i].slug,
                    error ? error : "request failed");
            free(error);
            errors++;
            continue;
        }

        parse_skill(data, &stats[i]);
        free_json(data);

        if (!stats[i].available) {
            fprintf(stderr, "  ERR %s: out of memory\n", skills[i].slug);
            free(stats[i].downloads);
            free(stats[i].version);
            free(stats[i].security);
            memset(&stats[i], 0, sizeof(stats[i]));
            errors++;
            continue;
        }

        fetched++;
        printf("  OK  %s: %s downloads, %s, %s\n",
               skills[i].slug, stats[i].downloads,
               stats[i].version, stats[i].security);
    }

    curl_global_cleanup();

    if (fetched == 0) {
        fprintf(stderr, "No data fetched — aborting.\n");
        return 1;
    }

    char *content = read_file("README.md");
    if (!content) {
        fprintf(stderr, "Unable to read README.md\n");
        return 1;
    }

    for (size_t i = 0; i < SKILL_COUNT; i++) {
        if (!stats[i].available)
            continue;

        int changed = 0;
        char *updated = replace_download_count(content, skills[i].name,
                                                stats[i].downloads, &changed);
        if (!updated) {
            fprintf(stderr, "Unable to update README.md\n");
            free(content);
            return 1;
        }
        if (changed) {
            free(content);
            content = updated;
            printf("  Updated: %s -> %s\n",
                   skills[i].name, stats[i].downloads);
        } else {
            free(updated);
        }
    }

    FILE *file = fopen("README.md", "wb");
    if (!file) {
        fprintf(stderr, "Unable to write README.md\n");
        free(content);
        return 1;
    }
    size_t content_length = strlen(content);
    int write_failed = fwrite(content, 1, content_length, file) != content_length;
    if (fclose(file) != 0)
        write_failed = 1;
    free(content);

    if (write_failed) {
        fprintf(stderr, "Unable to write README.md\n");
        return 1;
    }

    printf("Done: %zu skills, %d errors.\n", fetched, errors);

    for (size_t i = 0; i < SKILL_COUNT; i++) {
        free(stats[i].downloads);
        free(stats[i].version);
        free(stats[i].security);
    }

    return 0;
}
