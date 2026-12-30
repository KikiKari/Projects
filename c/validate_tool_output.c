// abstraction-provenance: {"artifact_sha256": "04b3e661e4e49121a10c4546f8995735d7779e8459d4cc2832c8316699cd7267", "source_sha256": "fa9702cab516ee001c6aed000a02fb03a668ab1c12ea14c1aa138a197804ee10", "target_language": "c"}
// validate_tool_output.py — portiert nach c
// Quelle: python, OpenClaw@gateway1:skills/json-utils/scripts/validate_tool_output.py
// auch in: OpenClaw@gateway2:skills/json-utils/scripts/validate_tool_output.py
// Erzeugt: 2026-12-30 durch ABSTRACTIONS_MANAGER.py

#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <stdbool.h>
#include <ctype.h>
#include <errno.h>

#define MAX_PATH 4096
#define MAX_BUFFER 1048576

typedef enum {
    JSON_TYPE_STRING,
    JSON_TYPE_INTEGER,
    JSON_TYPE_NUMBER,
    JSON_TYPE_BOOLEAN,
    JSON_TYPE_ARRAY,
    JSON_TYPE_OBJECT,
    JSON_TYPE_NULL
} JsonType;

typedef struct SchemaField {
    char *name;
    JsonType type;
    bool required;
    char *description;
    struct SchemaField *next;
} SchemaField;

typedef struct {
    SchemaField *fields;
    char **required;
    int required_count;
} Schema;

typedef struct {
    char *data;
    size_t length;
    size_t pos;
} JsonParser;

static char *read_file(const char *path, size_t *out_len) {
    FILE *f = fopen(path, "rb");
    if (!f) return NULL;
    fseek(f, 0, SEEK_END);
    long len = ftell(f);
    fseek(f, 0, SEEK_SET);
    if (len < 0 || len > MAX_BUFFER) { fclose(f); return NULL; }
    char *buf = malloc(len + 1);
    if (!buf) { fclose(f); return NULL; }
    size_t read = fread(buf, 1, len, f);
    fclose(f);
    if (read != (size_t)len) { free(buf); return NULL; }
    buf[len] = '\0';
    if (out_len) *out_len = len;
    return buf;
}

static void skip_whitespace(JsonParser *p) {
    while (p->pos < p->length && isspace((unsigned char)p->data[p->pos])) p->pos++;
}

static char *parse_string(JsonParser *p) {
    if (p->pos >= p->length || p->data[p->pos] != '"') return NULL;
    p->pos++;
    size_t start = p->pos;
    while (p->pos < p->length && p->data[p->pos] != '"') {
        if (p->data[p->pos] == '\\') p->pos += 2;
        else p->pos++;
    }
    if (p->pos >= p->length) return NULL;
    size_t len = p->pos - start;
    char *str = malloc(len + 1);
    memcpy(str, p->data + start, len);
    str[len] = '\0';
    p->pos++;
    return str;
}

static double parse_number(JsonParser *p) {
    size_t start = p->pos;
    bool has_dot = false;
    while (p->pos < p->length && (isdigit(p->data[p->pos]) || p->data[p->pos] == '-' || p->data[p->pos] == '+' || p->data[p->pos] == '.' || p->data[p->pos] == 'e' || p->data[p->pos] == 'E')) {
        if (p->data[p->pos] == '.') has_dot = true;
        p->pos++;
    }
    char *end;
    double val = strtod(p->data + start, &end);
    (void)end;
    return val;
}

static bool parse_bool(JsonParser *p) {
    if (strncmp(p->data + p->pos, "true", 4) == 0) { p->pos += 4; return true; }
    if (strncmp(p->data + p->pos, "false", 5) == 0) { p->pos += 5; return false; }
    return false;
}

static void skip_value(JsonParser *p) {
    skip_whitespace(p);
    if (p->pos >= p->length) return;
    char c = p->data[p->pos];
    if (c == '"') { parse_string(p); }
    else if (c == '[') {
        p->pos++;
        skip_whitespace(p);
        while (p->pos < p->length && p->data[p->pos] != ']') {
            skip_value(p);
            skip_whitespace(p);
            if (p->pos < p->length && p->data[p->pos] == ',') p->pos++;
            skip_whitespace(p);
        }
        if (p->pos < p->length) p->pos++;
    }
    else if (c == '{') {
        p->pos++;
        skip_whitespace(p);
        while (p->pos < p->length && p->data[p->pos] != '}') {
            parse_string(p);
            skip_whitespace(p);
            if (p->pos < p->length && p->data[p->pos] == ':') p->pos++;
            skip_value(p);
            skip_whitespace(p);
            if (p->pos < p->length && p->data[p->pos] == ',') p->pos++;
            skip_whitespace(p);
        }
        if (p->pos < p->length) p->pos++;
    }
    else if (c == 't' || c == 'f') { parse_bool(p); }
    else if (c == 'n') { p->pos += 4; }
    else { parse_number(p); }
}

static JsonType get_json_type(JsonParser *p) {
    skip_whitespace(p);
    if (p->pos >= p->length) return JSON_TYPE_NULL;
    char c = p->data[p->pos];
    if (c == '"') return JSON_TYPE_STRING;
    if (c == '[') return JSON_TYPE_ARRAY;
    if (c == '{') return JSON_TYPE_OBJECT;
    if (c == 't' || c == 'f') return JSON_TYPE_BOOLEAN;
    if (c == 'n') return JSON_TYPE_NULL;
    return JSON_TYPE_NUMBER;
}

static SchemaField *parse_schema_fields(JsonParser *p) {
    SchemaField *head = NULL, *tail = NULL;
    skip_whitespace(p);
    if (p->pos >= p->length || p->data[p->pos] != '{') return NULL;
    p->pos++;
    skip_whitespace(p);
    while (p->pos < p->length && p->data[p->pos] != '}') {
        char *key = parse_string(p);
        skip_whitespace(p);
        if (p->pos < p->length && p->data[p->pos] == ':') p->pos++;
        skip_whitespace(p);
        
        SchemaField *field = calloc(1, sizeof(SchemaField));
        field->name = key;
        field->type = JSON_TYPE_STRING;
        field->required = false;
        field->description = NULL;
        
        if (p->pos < p->length && p->data[p->pos] == '{') {
            p->pos++;
            skip_whitespace(p);
            while (p->pos < p->length && p->data[p->pos] != '}') {
                char *prop_key = parse_string(p);
                skip_whitespace(p);
                if (p->pos < p->length && p->data[p->pos] == ':') p->pos++;
                skip_whitespace(p);
                
                if (strcmp(prop_key, "type") == 0) {
                    char *type_str = parse_string(p);
                    if (strcmp(type_str, "integer") == 0) field->type = JSON_TYPE_INTEGER;
                    else if (strcmp(type_str, "number") == 0) field->type = JSON_TYPE_NUMBER;
                    else if (strcmp(type_str, "boolean") == 0) field->type = JSON_TYPE_BOOLEAN;
                    else if (strcmp(type_str, "array") == 0) field->type = JSON_TYPE_ARRAY;
                    else if (strcmp(type_str, "object") == 0) field->type = JSON_TYPE_OBJECT;
                    free(type_str);
                }
                else if (strcmp(prop_key, "description") == 0) {
                    field->description = parse_string(p);
                }
                else {
                    skip_value(p);
                }
                free(prop_key);
                skip_whitespace(p);
                if (p->pos < p->length && p->data[p->pos] == ',') p->pos++;
                skip_whitespace(p);
            }
            if (p->pos < p->length) p->pos++;
        } else {
            skip_value(p);
        }
        
        if (!head) head = field;
        else tail->next = field;
        tail = field;
        
        skip_whitespace(p);
        if (p->pos < p->length && p->data[p->pos] == ',') p->pos++;
        skip_whitespace(p);
    }
    if (p->pos < p->length) p->pos++;
    return head;
}

static char **parse_required_array(JsonParser *p, int *count) {
    *count = 0;
    char **arr = NULL;
    skip_whitespace(p);
    if (p->pos >= p->length || p->data[p->pos] != '[') return NULL;
    p->pos++;
    skip_whitespace(p);
    while (p->pos < p->length && p->data[p->pos] != ']') {
        char *str = parse_string(p);
        arr = realloc(arr, (*count + 1) * sizeof(char*));
        arr[*count] = str;
        (*count)++;
        skip_whitespace(p);
        if (p->pos < p->length && p->data[p->pos] == ',') p->pos++;
        skip_whitespace(p);
    }
    if (p->pos < p->length) p->pos++;
    return arr;
}

static Schema *load_schema(const char *path) {
    size_t len;
    char *data = read_file(path, &len);
    if (!data) return NULL;
    
    JsonParser parser = { .data = data, .length = len, .pos = 0 };
    skip_whitespace(&parser);
    if (parser.pos >= len || parser.data[parser.pos] != '{') { free(data); return NULL; }
    parser.pos++;
    skip_whitespace(&parser);
    
    Schema *schema = calloc(1, sizeof(Schema));
    schema->fields = NULL;
    schema->required = NULL;
    schema->required_count = 0;
    
    while (parser.pos < len && parser.data[parser.pos] != '}') {
        char *key = parse_string(&parser);
        skip_whitespace(&parser);
        if (parser.pos < len && parser.data[parser.pos] == ':') parser.pos++;
        skip_whitespace(&parser);
        
        if (strcmp(key, "properties") == 0) {
            schema->fields = parse_schema_fields(&parser);
        }
        else if (strcmp(key, "required") == 0) {
            schema->required = parse_required_array(&parser, &schema->required_count);
        }
        else {
            skip_value(&parser);
        }
        free(key);
        skip_whitespace(&parser);
        if (parser.pos < len && parser.data[parser.pos] == ',') parser.pos++;
        skip_whitespace(&parser);
    }
    free(data);
    return schema;
}

static void free_schema(Schema *schema) {
    SchemaField *f = schema->fields;
    while (f) {
        SchemaField *next = f->next;
        free(f->name);
        free(f->description);
        free(f);
        f = next;
    }
    for (int i = 0; i < schema->required_count; i++) free(schema->required[i]);
    free(schema->required);
    free(schema);
}

static bool validate_object(JsonParser *p, Schema *schema, char **error) {
    skip_whitespace(p);
    if (p->pos >= p->length || p->data[p->pos] != '{') {
        *error = strdup("Expected object");
        return false;
    }
    p->pos++;
    skip_whitespace(p);
    
    bool *seen = calloc(1, 0);
    int seen_count = 0;
    char **seen_names = NULL;
    
    while (p->pos < p->length && p->data[p->pos] != '}') {
        char *key = parse_string(p);
        if (!key) { *error = strdup("Expected string key"); return false; }
        
        seen_names = realloc(seen_names, (seen_count + 1) * sizeof(char*));
        seen_names[seen_count++] = key;
        
        skip_whitespace(p);
        if (p->pos < p->length && p->data[p->pos] == ':') p->pos++;
        skip_whitespace(p);
        
        SchemaField *field = schema->fields;
        bool found = false;
        while (field) {
            if (strcmp(field->name, key) == 0) {
                found = true;
                JsonType actual = get_json_type(p);
                if (field->type == JSON_TYPE_INTEGER && actual != JSON_TYPE_INTEGER && actual != JSON_TYPE_NUMBER) {
                    char msg[256];
                    snprintf(msg, sizeof(msg), "Field '%s': expected integer", key);
                    *error = strdup(msg);
                    free(key);
                    for (int i = 0; i < seen_count; i++) free(seen_names[i]);
                    free(seen_names);
                    return false;
                }
                if (field->type == JSON_TYPE_NUMBER && actual != JSON_TYPE_NUMBER && actual != JSON_TYPE_INTEGER) {
                    char msg[256];
                    snprintf(msg, sizeof(msg), "Field '%s': expected number", key);
                    *error = strdup(msg);
                    free(key);
                    for (int i = 0; i < seen_count; i++) free(seen_names[i]);
                    free(seen_names);
                    return false;
                }
                if (field->type == JSON_TYPE_BOOLEAN && actual != JSON_TYPE_BOOLEAN) {
                    char msg[256];
                    snprintf(msg, sizeof(msg), "Field '%s': expected boolean", key);
                    *error = strdup(msg);
                    free(key);
                    for (int i = 0; i < seen_count; i++) free(seen_names[i]);
                    free(seen_names);
                    return false;
                }
                if (field->type == JSON_TYPE_ARRAY && actual != JSON_TYPE_ARRAY) {
                    char msg[256];
                    snprintf(msg, sizeof(msg), "Field '%s': expected array", key);
                    *error = strdup(msg);
                    free(key);
                    for (int i = 0; i < seen_count; i++) free(seen_names[i]);
                    free(seen_names);
                    return false;
                }
                if (field->type == JSON_TYPE_OBJECT && actual != JSON_TYPE_OBJECT) {
                    char msg[256];
                    snprintf(msg, sizeof(msg), "Field '%s': expected object", key);
                    *error = strdup(msg);
                    free(key);
                    for (int i = 0; i < seen_count; i++) free(seen_names[i]);
                    free(seen_names);
                    return false;
                }
                if (field->type == JSON_TYPE_STRING && actual != JSON_TYPE_STRING) {
                    char msg[256];
                    snprintf(msg, sizeof(msg), "Field '%s': expected string", key);
                    *error = strdup(msg);
                    free(key);
                    for (int i = 0; i < seen_count; i++) free(seen_names[i]);
                    free(seen_names);
                    return false;
                }
                break;
            }
            field = field->next;
        }
        
        skip_value(p);
        skip_whitespace(p);
        if (p->pos < p->length && p->data[p->pos] == ',') p->pos++;
        skip_whitespace(p);
    }
    if (p->pos < p->length) p->pos++;
    
    for (int i = 0; i < schema->required_count; i++) {
        bool found = false;
        for (int j = 0; j < seen_count; j++) {
            if (strcmp(schema->required[i], seen_names[j]) == 0) { found = true; break; }
        }
        if (!found) {
            char msg[256];
            snprintf(msg, sizeof(msg), "Required field '%s' missing", schema->required[i]);
            *error = strdup(msg);
            for (int k = 0; k < seen_count; k++) free(seen_names[k]);
            free(seen_names);
            return false;
        }
    }
    
    for (int i = 0; i < seen_count; i++) free(seen_names[i]);
    free(seen_names);
    return true;
}

static bool validate_json(const char *input, Schema *schema, bool strict, char **error, char **output) {
    JsonParser parser = { .data = (char*)input, .length = strlen(input), .pos = 0 };
    skip_whitespace(&parser);
    
    if (parser.pos >= parser.length || parser.data[parser.pos] != '{') {
        *error = strdup("Input must be a JSON object");
        return false;
    }
    
    size_t start = parser.pos;
    if (!validate_object(&parser, schema, error)) return false;
    size_t end = parser.pos;
    
    skip_whitespace(&parser);
    if (strict && parser.pos < parser.length) {
        *error = strdup("Trailing data after JSON object");
        return false;
    }
    
    *output = malloc(end - start + 1);
    memcpy(*output, input + start, end - start);
    (*output)[end - start] = '\0';
    return true;
}

static void print_usage(const char *prog) {
    fprintf(stderr, "Usage: %s <json_input> --schema <schema_file> [options]\n", prog);
    fprintf(stderr, "Options:\n");
    fprintf(stderr, "  --schema, -s <file>   JSON schema file (required)\n");
    fprintf(stderr, "  --file, -f            Input is a file path\n");
    fprintf(stderr, "  --repair, -r          Attempt repair (default: true)\n");
    fprintf(stderr, "  --strict                Strict validation\n");
}

int main(int argc, char *argv[]) {
    if (argc < 2) { print_usage(argv[0]); return 1; }
    
    char *json_input = NULL;
    char *schema_path = NULL;
    bool input_is_file = false;
    bool repair = true;
    bool strict = false;
    
    for (int i = 1; i < argc; i++) {
        if (strcmp(argv[i], "--schema") == 0 || strcmp(argv[i], "-s") == 0) {
            if (++i >= argc) { fprintf(stderr, "Missing schema file\n"); return 1; }
            schema_path = argv[i];
        }
        else if (strcmp(argv[i], "--file") == 0 || strcmp(argv[i], "-f") == 0) {
            input_is_file = true;
        }
        else if (strcmp(argv[i], "--repair") == 0 || strcmp(argv[i], "-r") == 0) {
            repair = true;
        }
        else if (strcmp(argv[i], "--strict") == 0) {
            strict = true;
        }
        else if (argv[i][0] == '-') {
            fprintf(stderr, "Unknown option: %s\n", argv[i]);
            return 1;
        }
        else if (!json_input) {
            json_input = argv[i];
        }
    }
    
    if (!schema_path) { fprintf(stderr, "Schema file required (--schema)\n"); return 1; }
    if (!json_input) { fprintf(stderr, "JSON input required\n"); return 1; }
    
    Schema *schema = load_schema(schema_path);
    if (!schema) { fprintf(stderr, "Error loading schema\n"); return 1; }
    
    char *input_data;
    if (input_is_file) {
        size_t len;
        input_data = read_file(json_input, &len);
        if (!input_data) { fprintf(stderr, "Error reading input file\n"); free_schema(schema); return 1; }
    } else {
        input_data = strdup(json_input);
    }
    
    char *error = NULL;
    char *output = NULL;
    bool valid = validate_json(input_data, schema, strict, &error, &output);
    
    free(input_data);
    free_schema(schema);
    
    if (!valid) {
        fprintf(stderr, "Validation error: %s\n", error ? error : "Unknown");
        free(error);
        return 1;
    }
    
    printf("%s\n", output);
    free(output);
    free(error);
    return 0;
}
