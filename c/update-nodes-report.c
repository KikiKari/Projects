// abstraction-provenance: {"artifact_sha256": "a501fcc138c38b47225914fd5fa2be185b152371358ef10b15bbe98d63cdd34a", "source_sha256": "cb7e96de4df6c3d99fc312df6c72552241d20087b9d97b885f58f93f9973f873", "target_language": "c"}
// update-nodes-report.js — portiert nach c
// Quelle: javascript, OpenClaw@gateway1:scripts/update-nodes-report.js
// auch in: OpenClaw@gateway2:scripts/update-nodes-report.js
// Erzeugt: 2026-12-21 durch ABSTRACTIONS_MANAGER.py

#define _POSIX_C_SOURCE 200809L

#include <ctype.h>
#include <errno.h>
#include <math.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>
#include <unistd.h>

#define COLOR_GREEN "\x1b[32m"
#define COLOR_YELLOW "\x1b[33m"
#define COLOR_RED "\x1b[31m"
#define COLOR_BLUE "\x1b[34m"
#define COLOR_RESET "\x1b[0m"

typedef struct {
    char *node_id;
    char *name;
    char *status;
    char *last_seen;
} Node;

typedef struct {
    Node *items;
    size_t count;
    size_t capacity;
} NodeList;

typedef struct {
    const char *text;
    size_t position;
    int failed;
} JsonParser;

typedef struct {
    const char *id;
    const char *name;
    const char *os;
    const char *ip;
    const char *wg;
    const char *tunnel;
    const char *mode;
} NodeConfig;

static const NodeConfig node_config[] = {
    {"1", "Gateway",       "Ubuntu 22.04", "152.53.145.65", "10.10.0.1", "–",          "Gateway"},
    {"2", "Netcup Server", "Ubuntu 22.04", "78.46.123.10",  "10.10.0.2", "–",          "Node"},
    {"3", "xNetX VPS",     "Debian 11",    "5.45.105.20",   "–",        "Port 18794", "Node"},
    {"4", "Webhosting",    "Shared Linux", "–",             "–",        "–",          "–"},
    {"5", "Redmi Note 11", "Android",      "–",             "10.10.0.5","–",          "Node"},
    {"6", "Lenovo (Win)",  "Windows 11",   "–",             "–",        "–",          "Node"}
};

static void skip_whitespace(JsonParser *parser) {
    while (isspace((unsigned char)parser->text[parser->position])) {
        parser->position++;
    }
}

static void append_utf8(char **buffer, size_t *length, size_t *capacity, unsigned int codepoint) {
    unsigned char bytes[4];
    size_t count;

    if (codepoint <= 0x7F) {
        bytes[0] = (unsigned char)codepoint;
        count = 1;
    } else if (codepoint <= 0x7FF) {
        bytes[0] = (unsigned char)(0xC0 | (codepoint >> 6));
        bytes[1] = (unsigned char)(0x80 | (codepoint & 0x3F));
        count = 2;
    } else if (codepoint <= 0xFFFF) {
        bytes[0] = (unsigned char)(0xE0 | (codepoint >> 12));
        bytes[1] = (unsigned char)(0x80 | ((codepoint >> 6) & 0x3F));
        bytes[2] = (unsigned char)(0x80 | (codepoint & 0x3F));
        count = 3;
    } else {
        bytes[0] = (unsigned char)(0xF0 | (codepoint >> 18));
        bytes[1] = (unsigned char)(0x80 | ((codepoint >> 12) & 0x3F));
        bytes[2] = (unsigned char)(0x80 | ((codepoint >> 6) & 0x3F));
        bytes[3] = (unsigned char)(0x80 | (codepoint & 0x3F));
        count = 4;
    }

    if (*length + count + 1 > *capacity) {
        size_t new_capacity = *capacity ? *capacity * 2 : 32;
        while (new_capacity < *length + count + 1) {
            new_capacity *= 2;
        }
        char *new_buffer = realloc(*buffer, new_capacity);
        if (!new_buffer) {
            parser_placeholder:
            return;
        }
        *buffer = new_buffer;
        *capacity = new_capacity;
    }

    memcpy(*buffer + *length, bytes, count);
    *length += count;
    (*buffer)[*length] = '\0';
}

static int read_hex4(JsonParser *parser, unsigned int *value) {
    unsigned int result = 0;

    for (int i = 0; i < 4; i++) {
        char c = parser->text[parser->position++];
        result <<= 4;
        if (c >= '0' && c <= '9') {
            result |= (unsigned int)(c - '0');
        } else if (c >= 'a' && c <= 'f') {
            result |= (unsigned int)(c - 'a' + 10);
        } else if (c >= 'A' && c <= 'F') {
            result |= (unsigned int)(c - 'A' + 10);
        } else {
            return 0;
        }
    }

    *value = result;
    return 1;
}

static char *parse_string(JsonParser *parser) {
    if (parser->text[parser->position] != '"') {
        parser->failed = 1;
        return NULL;
    }

    parser->position++;
    char *buffer = NULL;
    size_t length = 0;
    size_t capacity = 0;

    while (parser->text[parser->position] && parser->text[parser->position] != '"') {
        unsigned int codepoint;
        unsigned char c = (unsigned char)parser->text[parser->position++];

        if (c == '\\') {
            char escaped = parser->text[parser->position++];
            switch (escaped) {
                case '"': codepoint = '"'; break;
                case '\\': codepoint = '\\'; break;
                case '/': codepoint = '/'; break;
                case 'b': codepoint = '\b'; break;
                case 'f': codepoint = '\f'; break;
                case 'n': codepoint = '\n'; break;
                case 'r': codepoint = '\r'; break;
                case 't': codepoint = '\t'; break;
                case 'u': {
                    if (!read_hex4(parser, &codepoint)) {
                        parser->failed = 1;
                        free(buffer);
                        return NULL;
                    }
                    if (codepoint >= 0xD800 && codepoint <= 0xDBFF &&
                        parser->text[parser->position] == '\\' &&
                        parser->text[parser->position + 1] == 'u') {
                        parser->position += 2;
                        unsigned int low;
                        if (!read_hex4(parser, &low) || low < 0xDC00 || low > 0xDFFF) {
                            parser->failed = 1;
                            free(buffer);
                            return NULL;
                        }
                        codepoint = 0x10000 + ((codepoint - 0xD800) << 10) + (low - 0xDC00);
                    }
                    break;
                }
                default:
                    parser->failed = 1;
                    free(buffer);
                    return NULL;
            }
        } else {
            if (c < 0x20) {
                parser->failed = 1;
                free(buffer);
                return NULL;
            }
            codepoint = c;
        }

        size_t old_length = length;
        size_t old_capacity = capacity;
        append_utf8(&buffer, &length, &capacity, codepoint);
        if (length == old_length && capacity == old_capacity && !buffer) {
            parser->failed = 1;
            return NULL;
        }
    }

    if (parser->text[parser->position] != '"') {
        parser->failed = 1;
        free(buffer);
        return NULL;
    }
    parser->position++;

    if (!buffer) {
        buffer = calloc(1, 1);
        if (!buffer) {
            parser->failed = 1;
        }
    }
    return buffer;
}

static char *parse_primitive(JsonParser *parser) {
    size_t start = parser->position;

    while (parser->text[parser->position] &&
           !isspace((unsigned char)parser->text[parser->position]) &&
           parser->text[parser->position] != ',' &&
           parser->text[parser->position] != ']' &&
           parser->text[parser->position] != '}') {
        parser->position++;
    }

    if (parser->position == start) {
        parser->failed = 1;
        return NULL;
    }

    size_t length = parser->position - start;
    char *value = malloc(length + 1);
    if (!value) {
        parser->failed = 1;
        return NULL;
    }
    memcpy(value, parser->text + start, length);
    value[length] = '\0';
    return value;
}

static void skip_value(JsonParser *parser);

static void skip_object(JsonParser *parser) {
    parser->position++;
    skip_whitespace(parser);

    if (parser->text[parser->position] == '}') {
        parser->position++;
        return;
    }

    while (!parser->failed) {
        char *key = parse_string(parser);
        free(key);
        skip_whitespace(parser);
        if (parser->text[parser->position++] != ':') {
            parser->failed = 1;
            return;
        }
        skip_whitespace(parser);
        skip_value(parser);
        skip_whitespace(parser);

        if (parser->text[parser->position] == '}') {
            parser->position++;
            return;
        }
        if (parser->text[parser->position++] != ',') {
            parser->failed = 1;
            return;
        }
        skip_whitespace(parser);
    }
}

static void skip_array(JsonParser *parser) {
    parser->position++;
    skip_whitespace(parser);

    if (parser->text[parser->position] == ']') {
        parser->position++;
        return;
    }

    while (!parser->failed) {
        skip_value(parser);
        skip_whitespace(parser);

        if (parser->text[parser->position] == ']') {
            parser->position++;
            return;
        }
        if (parser->text[parser->position++] != ',') {
            parser->failed = 1;
            return;
        }
        skip_whitespace(parser);
    }
}

static void skip_value(JsonParser *parser) {
    skip_whitespace(parser);
    char c = parser->text[parser->position];

    if (c == '"') {
        char *value = parse_string(parser);
        free(value);
    } else if (c == '{') {
        skip_object(parser);
    } else if (c == '[') {
        skip_array(parser);
    } else {
        char *value = parse_primitive(parser);
        free(value);
    }
}

static void free_node(Node *node) {
    free(node->node_id);
    free(node->name);
    free(node->status);
    free(node->last_seen);
}

static void free_nodes(NodeList *nodes) {
    for (size_t i = 0; i < nodes->count; i++) {
        free_node(&nodes->items[i]);
    }
    free(nodes->items);
    nodes->items = NULL;
    nodes->count = 0;
    nodes->capacity = 0;
}

static int add_node(NodeList *nodes, Node *node) {
    if (nodes->count == nodes->capacity) {
        size_t capacity = nodes->capacity ? nodes->capacity * 2 : 8;
        Node *items = realloc(nodes->items, capacity * sizeof(*items));
        if (!items) {
            return 0;
        }
        nodes->items = items;
        nodes->capacity = capacity;
    }
    nodes->items[nodes->count++] = *node;
    return 1;
}

static int parse_node_object(JsonParser *parser, NodeList *nodes) {
    Node node = {0};
    parser->position++;
    skip_whitespace(parser);

    if (parser->text[parser->position] == '}') {
        parser->position++;
        return add_node(nodes, &node);
    }

    while (!parser->failed) {
        char *key = parse_string(parser);
        if (!key) {
            break;
        }
        skip_whitespace(parser);

        if (parser->text[parser->position++] != ':') {
            free(key);
            parser->failed = 1;
            break;
        }
        skip_whitespace(parser);

        char *value = NULL;
        int is_string = parser->text[parser->position] == '"';
        if (is_string) {
            value = parse_string(parser);
        } else if (parser->text[parser->position] == '{' ||
                   parser->text[parser->position] == '[') {
            skip_value(parser);
        } else {
            value = parse_primitive(parser);
        }

        if (value) {
            char **destination = NULL;
            if (strcmp(key, "nodeId") == 0 && is_string) {
                destination = &node.node_id;
            } else if (strcmp(key, "name") == 0 && is_string) {
                destination = &node.name;
            } else if (strcmp(key, "status") == 0 && is_string) {
                destination = &node.status;
            } else if (strcmp(key, "lastSeen") == 0) {
                destination = &node.last_seen;
            }

            if (destination) {
                free(*destination);
                *destination = value;
            } else {
                free(value);
            }
        }

        free(key);
        skip_whitespace(parser);

        if (parser->text[parser->position] == '}') {
            parser->position++;
            if (!add_node(nodes, &node)) {
                parser->failed = 1;
                free_node(&node);
                return 0;
            }
            return 1;
        }
        if (parser->text[parser->position++] != ',') {
            parser->failed = 1;
            break;
        }
        skip_whitespace(parser);
    }

    free_node(&node);
    return 0;
}

static int parse_nodes(const char *text, NodeList *nodes) {
    JsonParser parser = {text, 0, 0};
    skip_whitespace(&parser);

    if (parser.text[parser.position++] != '[') {
        return 0;
    }

    skip_whitespace(&parser);
    if (parser.text[parser.position] != ']') {
        while (!parser.failed) {
            skip_whitespace(&parser);
            if (parser.text[parser.position] != '{') {
                parser.failed = 1;
                break;
            }
            if (!parse_node_object(&parser, nodes)) {
                parser.failed = 1;
                break;
            }
            skip_whitespace(&parser);

            if (parser.text[parser.position] == ']') {
                break;
            }
            if (parser.text[parser.position++] != ',') {
                parser.failed = 1;
                break;
            }
        }
    }

    if (!parser.failed && parser.text[parser.position] == ']') {
        parser.position++;
    } else {
        parser.failed = 1;
    }

    skip_whitespace(&parser);
    if (parser.text[parser.position] != '\0') {
        parser.failed = 1;
    }

    if (parser.failed) {
        free_nodes(nodes);
        return 0;
    }
    return 1;
}

static char *read_command_output(int *success) {
    FILE *pipe = popen("openclaw nodes status --json", "r");
    if (!pipe) {
        *success = 0;
        return NULL;
    }

    size_t capacity = 4096;
    size_t length = 0;
    char *output = malloc(capacity);
    if (!output) {
        pclose(pipe);
        *success = 0;
        return NULL;
    }

    int ch;
    while ((ch = fgetc(pipe)) != EOF) {
        if (length + 2 > capacity) {
            capacity *= 2;
            char *larger = realloc(output, capacity);
            if (!larger) {
                free(output);
                pclose(pipe);
                *success = 0;
                return NULL;
            }
            output = larger;
        }
        output[length++] = (char)ch;
    }
    output[length] = '\0';

    int status = pclose(pipe);
    *success = status == 0;
    return output;
}

static NodeList get_node_status(void) {
    NodeList nodes = {0};
    int command_success = 0;
    char *output = read_command_output(&command_success);

    if (!command_success || !output || !parse_nodes(output, &nodes)) {
        fprintf(stderr, "%s❌ Fehler beim Abrufen des Node-Status:%s %s\n",
                COLOR_RED, COLOR_RESET,
                command_success ? "Ungültige JSON-Ausgabe" : "Befehl fehlgeschlagen");
        free(output);
        free_nodes(&nodes);
        return (NodeList){0};
    }

    free(output);
    return nodes;
}

static int name_contains(const char *name, const char *needle) {
    return name && needle && strstr(name, needle) != NULL;
}

static Node *find_node(NodeList *nodes, const NodeConfig *config) {
    char first_word[128];
    size_t length = 0;
    while (config->name[length] && config->name[length] != ' ' &&
           length + 1 < sizeof(first_word)) {
        first_word[length] = config->name[length];
        length++;
    }
    first_word[length] = '\0';

    for (size_t i = 0; i < nodes->count; i++) {
        Node *node = &nodes->items[i];
        if ((node->node_id && strcmp(node->node_id, config->id) == 0) ||
            name_contains(node->name, first_word)) {
            return node;
        }
    }
    return NULL;
}

static void format_date(double milliseconds, char *buffer, size_t size) {
    if (!isfinite(milliseconds) ||
        milliseconds > 8640000000000000.0 ||
        milliseconds < -8640000000000000.0) {
        snprintf(buffer, size, "Invalid Date");
        return;
    }

    time_t seconds = (time_t)floor(milliseconds / 1000.0);
    struct tm tm_value;
    if (!localtime_r(&seconds, &tm_value)) {
        snprintf(buffer, size, "Invalid Date");
        return;
    }

    snprintf(buffer, size, "%02d.%02d.%04d, %02d:%02d:%02d",
             tm_value.tm_mday, tm_value.tm_mon + 1, tm_value.tm_year + 1900,
             tm_value.tm_hour, tm_value.tm_min, tm_value.tm_sec);
}

static void update_dashboard(NodeList *nodes, const char *dashboard_path) {
    time_t now_time = time(NULL);
    char now[64];
    format_date((double)now_time * 1000.0, now, sizeof(now));

    FILE *file = fopen(dashboard_path, "w");
    if (!file) {
        fprintf(stderr, "%s❌ Fehler beim Schreiben der Datei:%s %s\n",
                COLOR_RED, COLOR_RESET, strerror(errno));
        return;
    }

    fprintf(file,
        "# Nodes Overview (Network Status)\n\n"
        "| Node | Name          | OS           | IP             | Mode       | Primär WG IP       | Sekundär/SSH Tunnel | StatusVPN | StatusSSH | SSH Key (Deployed) | Letzter Check       |\n"
        "|------|---------------|--------------|----------------|------------|--------------------|---------------------|-----------|-----------|---------------------|---------------------|\n");

    for (size_t i = 0; i < sizeof(node_config) / sizeof(node_config[0]); i++) {
        const NodeConfig *config = &node_config[i];
        Node *node = find_node(nodes, config);
        const char *status_vpn = node ? (node->status && strcmp(node->status, "paired") == 0 ? "✅" : "🔴") : "⚠️";
        const char *status_ssh = strcmp(config->tunnel, "–") != 0 ? "✅" : "❌";
        const char *ssh_key = strcmp(config->id, "2") == 0 || strcmp(config->id, "3") == 0
            ? "❌ (Pending)"
            : (strcmp(config->id, "1") == 0 ? "Local (id_ed25519)" : "❌");

        char last_check[64];
        if (node) {
            char *end = NULL;
            double last_seen = node->last_seen ? strtod(node->last_seen, &end) : NAN;
            if (!node->last_seen || end == node->last_seen) {
                last_seen = NAN;
            }
            format_date(last_seen * 1000.0, last_check, sizeof(last_check));
        } else {
            snprintf(last_check, sizeof(last_check), "–");
        }

        fprintf(file, "| %s    | %s | %s | %s | %s       | %s             | %s | %s | %s | %s | %s |\n",
                config->id, config->name, config->os, config->ip, config->mode,
                config->wg, config->tunnel, status_vpn, status_ssh, ssh_key, last_check);
    }

    fprintf(file,
        "\n"
        "> 💡 **Legende:** \n"
        "> - **Primär WG IP**: Die WireGuard-VPN-IP des Nodes\n"
        "> - **Sekundär/SSH Tunnel**: Fallback-Mechanismus (z. B. Reverse-Tunnel)\n"
        "> - **StatusVPN**: Verbunden über OpenClaw/WireGuard\n"
        "> - **StatusSSH**: SSH-Zugriff via Reverse-Tunnel aktiv\n"
        "> - **SSH Key (Deployed)**: Zeigt an, ob der Gateway-Schlüssel (`id_ed25519`) auf dem Ziel bereitgestellt ist\n"
        "> - Letzter Stand: **%s CET**\n"
        "\n"
        "*Größe: ~1.8 KB | Automatisch aktualisiert via `update-nodes-report.js`*",
        now);

    if (fclose(file) != 0) {
        fprintf(stderr, "%s❌ Fehler beim Schreiben der Datei:%s %s\n",
                COLOR_RED, COLOR_RESET, strerror(errno));
        return;
    }

    printf("%s✅ Dashboard aktualisiert:%s %s\n", COLOR_GREEN, COLOR_RESET, dashboard_path);
}

static char *get_dashboard_path(const char *argv0) {
    char executable[4096];
    ssize_t length = readlink("/proc/self/exe", executable, sizeof(executable) - 1);

    if (length >= 0) {
        executable[length] = '\0';
    } else {
        snprintf(executable, sizeof(executable), "%s", argv0);
    }

    char *slash = strrchr(executable, '/');
    char directory[4096];

    if (slash) {
        size_t directory_length = (size_t)(slash - executable);
        if (directory_length == 0) {
            directory_length = 1;
        }
        if (directory_length >= sizeof(directory)) {
            return NULL;
        }
        memcpy(directory, executable, directory_length);
        directory[directory_length] = '\0';
    } else {
        if (!getcwd(directory, sizeof(directory))) {
            return NULL;
        }
    }

    size_t required = strlen(directory) + sizeof("/../dashboards/nodes-overview.md");
    char *path = malloc(required);
    if (!path) {
        return NULL;
    }
    snprintf(path, required, "%s/../dashboards/nodes-overview.md", directory);
    return path;
}

int main(int argc, char **argv) {
    (void)argc;

    setenv("TZ", "Europe/Berlin", 1);
    tzset();

    printf("%s🔄 Aktualisiere Nodes-Übersicht...%s\n", COLOR_BLUE, COLOR_RESET);

    NodeList nodes = get_node_status();
    char *dashboard_path = get_dashboard_path(argv[0]);

    if (!dashboard_path) {
        fprintf(stderr, "%s❌ Fehler beim Schreiben der Datei:%s Pfad konnte nicht erstellt werden\n",
                COLOR_RED, COLOR_RESET);
        free_nodes(&nodes);
        return 1;
    }

    update_dashboard(&nodes, dashboard_path);

    free(dashboard_path);
    free_nodes(&nodes);
    return 0;
}
