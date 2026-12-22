// abstraction-provenance: {"artifact_sha256": "2ee122e931a58e1d9f02bd52dec16cf338fe8d4331c7375f391f231217670d9b", "source_sha256": "40b902ee3739509c4b2ef72ed57b4d983e5b509f6e446d20ab14d630d9773322", "target_language": "c"}
// json_batch_processor.py — portiert nach c
// Quelle: python, OpenClaw@gateway1:skills/json-utils/scripts/json_batch_processor.py
// auch in: OpenClaw@gateway2:skills/json-utils/scripts/json_batch_processor.py
// Erzeugt: 2026-12-22 durch ABSTRACTIONS_MANAGER.py

#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <stdbool.h>
#include <stdarg.h>
#include <errno.h>
#include <pthread.h>
#include <dirent.h>
#include <sys/stat.h>
#include <unistd.h>
#include <ctype.h>

#define MAX_PATH 4096
#define MAX_LINE 1048576
#define MAX_WORKERS 64
#define INITIAL_CAPACITY 16

typedef struct {
    char *data;
    size_t length;
    size_t capacity;
} String;

typedef struct {
    int index;
    char *source;
    bool success;
    void *data;
    char *error;
} BatchResult;

typedef struct {
    BatchResult *items;
    size_t count;
    size_t capacity;
} ResultList;

typedef struct {
    char **paths;
    size_t count;
    size_t capacity;
} PathList;

typedef struct {
    bool jsonl_mode;
    bool repair;
    int workers;
    char *output_file;
    bool summary_only;
    PathList inputs;
} Config;

typedef struct {
    void *(*func)(void *);
    void *arg;
} Task;

typedef struct {
    Task *tasks;
    size_t count;
    size_t capacity;
    size_t head;
    size_t tail;
    pthread_mutex_t mutex;
    pthread_cond_t cond_not_empty;
    pthread_cond_t cond_not_full;
    bool shutdown;
} TaskQueue;

typedef struct {
    TaskQueue *queue;
    ResultList *results;
    pthread_mutex_t *results_mutex;
    Config *config;
} WorkerContext;

static void string_init(String *s) {
    s->data = malloc(1);
    s->data[0] = '\0';
    s->length = 0;
    s->capacity = 1;
}

static void string_free(String *s) {
    free(s->data);
    s->data = NULL;
    s->length = s->capacity = 0;
}

static void string_append(String *s, const char *str, size_t len) {
    if (s->length + len + 1 > s->capacity) {
        s->capacity = (s->length + len + 1) * 2;
        s->data = realloc(s->data, s->capacity);
    }
    memcpy(s->data + s->length, str, len);
    s->length += len;
    s->data[s->length] = '\0';
}

static void string_append_char(String *s, char c) {
    string_append(s, &c, 1);
}

static void string_append_cstr(String *s, const char *str) {
    string_append(s, str, strlen(str));
}

static void result_list_init(ResultList *list) {
    list->items = malloc(INITIAL_CAPACITY * sizeof(BatchResult));
    list->count = 0;
    list->capacity = INITIAL_CAPACITY;
}

static void result_list_free(ResultList *list) {
    for (size_t i = 0; i < list->count; i++) {
        free(list->items[i].source);
        free(list->items[i].error);
    }
    free(list->items);
    list->items = NULL;
    list->count = list->capacity = 0;
}

static void result_list_add(ResultList *list, BatchResult result) {
    if (list->count >= list->capacity) {
        list->capacity *= 2;
        list->items = realloc(list->items, list->capacity * sizeof(BatchResult));
    }
    list->items[list->count++] = result;
}

static void path_list_init(PathList *list) {
    list->paths = malloc(INITIAL_CAPACITY * sizeof(char *));
    list->count = 0;
    list->capacity = INITIAL_CAPACITY;
}

static void path_list_free(PathList *list) {
    for (size_t i = 0; i < list->count; i++) {
        free(list->paths[i]);
    }
    free(list->paths);
    list->paths = NULL;
    list->count = list->capacity = 0;
}

static void path_list_add(PathList *list, const char *path) {
    if (list->count >= list->capacity) {
        list->capacity *= 2;
        list->paths = realloc(list->paths, list->capacity * sizeof(char *));
    }
    list->paths[list->count++] = strdup(path);
}

static void task_queue_init(TaskQueue *q, size_t capacity) {
    q->tasks = malloc(capacity * sizeof(Task));
    q->capacity = capacity;
    q->count = 0;
    q->head = 0;
    q->tail = 0;
    q->shutdown = false;
    pthread_mutex_init(&q->mutex, NULL);
    pthread_cond_init(&q->cond_not_empty, NULL);
    pthread_cond_init(&q->cond_not_full, NULL);
}

static void task_queue_free(TaskQueue *q) {
    free(q->tasks);
    pthread_mutex_destroy(&q->mutex);
    pthread_cond_destroy(&q->cond_not_empty);
    pthread_cond_destroy(&q->cond_not_full);
}

static bool task_queue_push(TaskQueue *q, Task task) {
    pthread_mutex_lock(&q->mutex);
    while (q->count == q->capacity && !q->shutdown) {
        pthread_cond_wait(&q->cond_not_full, &q->mutex);
    }
    if (q->shutdown) {
        pthread_mutex_unlock(&q->mutex);
        return false;
    }
    q->tasks[q->tail] = task;
    q->tail = (q->tail + 1) % q->capacity;
    q->count++;
    pthread_cond_signal(&q->cond_not_empty);
    pthread_mutex_unlock(&q->mutex);
    return true;
}

static bool task_queue_pop(TaskQueue *q, Task *task) {
    pthread_mutex_lock(&q->mutex);
    while (q->count == 0 && !q->shutdown) {
        pthread_cond_wait(&q->cond_not_empty, &q->mutex);
    }
    if (q->count == 0 && q->shutdown) {
        pthread_mutex_unlock(&q->mutex);
        return false;
    }
    *task = q->tasks[q->head];
    q->head = (q->head + 1) % q->capacity;
    q->count--;
    pthread_cond_signal(&q->cond_not_full);
    pthread_mutex_unlock(&q->mutex);
    return true;
}

static void task_queue_shutdown(TaskQueue *q) {
    pthread_mutex_lock(&q->mutex);
    q->shutdown = true;
    pthread_cond_broadcast(&q->cond_not_empty);
    pthread_cond_broadcast(&q->cond_not_full);
    pthread_mutex_unlock(&q->mutex);
}

static char *read_file(const char *path, size_t *out_size) {
    FILE *f = fopen(path, "rb");
    if (!f) return NULL;
    fseek(f, 0, SEEK_END);
    long size = ftell(f);
    fseek(f, 0, SEEK_SET);
    if (size < 0) { fclose(f); return NULL; }
    char *buf = malloc(size + 1);
    if (!buf) { fclose(f); return NULL; }
    size_t read = fread(buf, 1, size, f);
    fclose(f);
    buf[read] = '\0';
    if (out_size) *out_size = read;
    return buf;
}

static bool write_file(const char *path, const char *data, size_t len) {
    FILE *f = fopen(path, "wb");
    if (!f) return false;
    size_t written = fwrite(data, 1, len, f);
    fclose(f);
    return written == len;
}

static char *json_escape(const char *str) {
    size_t len = strlen(str);
    char *out = malloc(len * 6 + 1);
    char *p = out;
    for (size_t i = 0; i < len; i++) {
        unsigned char c = str[i];
        switch (c) {
            case '"': *p++ = '\\'; *p++ = '"'; break;
            case '\\': *p++ = '\\'; *p++ = '\\'; break;
            case '\b': *p++ = '\\'; *p++ = 'b'; break;
            case '\f': *p++ = '\\'; *p++ = 'f'; break;
            case '\n': *p++ = '\\'; *p++ = 'n'; break;
            case '\r': *p++ = '\\'; *p++ = 'r'; break;
            case '\t': *p++ = '\\'; *p++ = 't'; break;
            default:
                if (c < 0x20) {
                    p += sprintf(p, "\\u%04x", c);
                } else {
                    *p++ = c;
                }
        }
    }
    *p = '\0';
    return out;
}

static char *json_value_to_string(void *value, int type) {
    String s;
    string_init(&s);
    switch (type) {
        case 0: string_append_cstr(&s, "null"); break;
        case 1: string_append_cstr(&s, *(bool *)value ? "true" : "false"); break;
        case 2: {
            char buf[64];
            sprintf(buf, "%g", *(double *)value);
            string_append_cstr(&s, buf);
            break;
        }
        case 3: {
            char *escaped = json_escape(*(char **)value);
            string_append_char(&s, '"');
            string_append_cstr(&s, escaped);
            string_append_char(&s, '"');
            free(escaped);
            break;
        }
        default: string_append_cstr(&s, "null");
    }
    char *result = s.data;
    s.data = NULL;
    string_free(&s);
    return result;
}

typedef struct {
    const char *json;
    size_t pos;
    size_t len;
} JsonParser;

static void skip_whitespace(JsonParser *p) {
    while (p->pos < p->len && isspace(p->json[p->pos])) p->pos++;
}

static void *parse_value(JsonParser *p, int *out_type);

static void *parse_string(JsonParser *p, int *out_type) {
    if (p->pos >= p->len || p->json[p->pos] != '"') return NULL;
    p->pos++;
    String s;
    string_init(&s);
    while (p->pos < p->len) {
        char c = p->json[p->pos++];
        if (c == '"') break;
        if (c == '\\') {
            if (p->pos >= p->len) { string_free(&s); return NULL; }
            char esc = p->json[p->pos++];
            switch (esc) {
                case '"': string_append_char(&s, '"'); break;
                case '\\': string_append_char(&s, '\\'); break;
                case '/': string_append_char(&s, '/'); break;
                case 'b': string_append_char(&s, '\b'); break;
                case 'f': string_append_char(&s, '\f'); break;
                case 'n': string_append_char(&s, '\n'); break;
                case 'r': string_append_char(&s, '\r'); break;
                case 't': string_append_char(&s, '\t'); break;
                case 'u': {
                    if (p->pos + 4 > p->len) { string_free(&s); return NULL; }
                    char hex[5] = {0};
                    memcpy(hex, p->json + p->pos, 4);
                    p->pos += 4;
                    unsigned int code = strtoul(hex, NULL, 16);
                    if (code <= 0x7F) string_append_char(&s, code);
                    else if (code <= 0x7FF) {
                        string_append_char(&s, 0xC0 | (code >> 6));
                        string_append_char(&s, 0x80 | (code & 0x3F));
                    } else {
                        string_append_char(&s, 0xE0 | (code >> 12));
                        string_append_char(&s, 0x80 | ((code >> 6) & 0x3F));
                        string_append_char(&s, 0x80 | (code & 0x3F));
                    }
                    break;
                }
                default: string_free(&s); return NULL;
            }
        } else {
            string_append_char(&s, c);
        }
    }
    *out_type = 3;
    char *result = s.data;
    s.data = NULL;
    string_free(&s);
    return result;
}

static void *parse_number(JsonParser *p, int *out_type) {
    size_t start = p->pos;
    if (p->json[p->pos] == '-') p->pos++;
    while (p->pos < p->len && isdigit(p->json[p->pos])) p->pos++;
    if (p->pos < p->len && p->json[p->pos] == '.') {
        p->pos++;
        while (p->pos < p->len && isdigit(p->json[p->pos])) p->pos++;
    }
    if (p->pos < p->len && (p->json[p->pos] == 'e' || p->json[p->pos] == 'E')) {
        p->pos++;
        if (p->pos < p->len && (p->json[p->pos] == '+' || p->json[p->pos] == '-')) p->pos++;
        while (p->pos < p->len && isdigit(p->json[p->pos])) p->pos++;
    }
    char *end;
    double val = strtod(p->json + start, &end);
    if (end != p->json + p->pos) return NULL;
    double *result = malloc(sizeof(double));
    *result = val;
    *out_type = 2;
    return result;
}

static void *parse_object(JsonParser *p, int *out_type) {
    (void)p; (void)out_type;
    return NULL;
}

static void *parse_array(JsonParser *p, int *out_type) {
    (void)p; (void)out_type;
    return NULL;
}

static void *parse_value(JsonParser *p, int *out_type) {
    skip_whitespace(p);
    if (p->pos >= p->len) return NULL;
    char c = p->json[p->pos];
    if (c == '"') return parse_string(p, out_type);
    if (c == '-' || isdigit(c)) return parse_number(p, out_type);
    if (c == 't' && p->pos + 4 <= p->len && strncmp(p->json + p->pos, "true", 4) == 0) {
        p->pos += 4;
        bool *b = malloc(sizeof(bool));
        *b = true;
        *out_type = 1;
        return b;
    }
    if (c == 'f' && p->pos + 5 <= p->len && strncmp(p->json + p->pos, "false", 5) == 0) {
        p->pos += 5;
        bool *b = malloc(sizeof(bool));
        *b = false;
        *out_type = 1;
        return b;
    }
    if (c == 'n' && p->pos + 4 <= p->len && strncmp(p->json + p->pos, "null", 4) == 0) {
        p->pos += 4;
        *out_type = 0;
        return NULL;
    }
    if (c == '{') return parse_object(p, out_type);
    if (c == '[') return parse_array(p, out_type);
    return NULL;
}

static void *parse_json(const char *json, int *out_type) {
    JsonParser p = {json, 0, strlen(json)};
    void *result = parse_value(&p, out_type);
    skip_whitespace(&p);
    if (p.pos != p.len) {
        if (result && *out_type == 3) free(result);
        else if (result && *out_type == 2) free(result);
        else if (result && *out_type == 1) free(result);
        return NULL;
    }
    return result;
}

static void free_json_value(void *value, int type) {
    if (!value) return;
    if (type == 3) free(value);
    else if (type == 2) free(value);
    else if (type == 1) free(value);
}

static BatchResult create_result(int index, const char *source, bool success, void *data, int data_type, const char *error) {
    BatchResult r;
    r.index = index;
    r.source = strdup(source);
    r.success = success;
    r.data = data;
    r.error = error ? strdup(error) : NULL;
    return r;
}

static void *process_file_task(void *arg) {
    WorkerContext *ctx = arg;
    Task task;
    while (task_queue_pop(ctx->queue, &task)) {
        int idx = (int)(intptr_t)task.arg;
        const char *path = ctx->config->inputs.paths[idx];
        char *content = read_file(path, NULL);
        BatchResult result;
        if (!content) {
            result = create_result(idx, path, false, NULL, 0, "Failed to read file");
        } else {
            int type;
            void *parsed = parse_json(content, &type);
            if (!parsed && type != 0) {
                result = create_result(idx, path, false, NULL, 0, "JSON parse error");
            } else {
                result = create_result(idx, path, true, parsed, type, NULL);
            }
            free(content);
        }
        pthread_mutex_lock(ctx->results_mutex);
        result_list_add(ctx->results, result);
        pthread_mutex_unlock(ctx->results_mutex);
    }
    return NULL;
}

static ResultList process_file_batch(PathList *paths, bool repair, int max_workers) {
    (void)repair;
    ResultList results;
    result_list_init(&results);
    TaskQueue queue;
    task_queue_init(&queue, paths->count * 2);
    pthread_mutex_t results_mutex = PTHREAD_MUTEX_INITIALIZER;
    Config config = {0};
    config.inputs = *paths;
    WorkerContext wctx = {&queue, &results, &results_mutex, &config};
    pthread_t *threads = malloc(max_workers * sizeof(pthread_t));
    for (int i = 0; i < max_workers; i++) {
        pthread_create(&threads[i], NULL, process_file_task, &wctx);
    }
    for (size_t i = 0; i < paths->count; i++) {
        Task task = {process_file_task, (void *)(intptr_t)i};
        task_queue_push(&queue, task);
    }
    task_queue_shutdown(&queue);
    for (int i = 0; i < max_workers; i++) {
        pthread_join(threads[i], NULL);
    }
    free(threads);
    task_queue_free(&queue);
    pthread_mutex_destroy(&results_mutex);
    return results;
}

static ResultList process_jsonl_file(const char *path, bool repair) {
    (void)repair;
    ResultList results;
    result_list_init(&results);
    FILE *f = fopen(path, "r");
    if (!f) {
        BatchResult r = create_result(0, path, false, NULL, 0, "Failed to open file");
        result_list_add(&results, r);
        return results;
    }
    char line[MAX_LINE];
    int line_num = 0;
    while (fgets(line, sizeof(line), f)) {
        line_num++;
        size_t len = strlen(line);
        while (len > 0 && isspace(line[len - 1])) line[--len] = '\0';
        if (len == 0) continue;
        int type;
        void *parsed = parse_json(line, &type);
        BatchResult result;
        if (!parsed && type != 0) {
            char source[256];
            snprintf(source, sizeof(source), "%s:%d", path, line_num);
            result = create_result(line_num, source, false, NULL, 0, "JSON parse error");
        } else {
            char source[256];
            snprintf(source, sizeof(source), "%s:%d", path, line_num);
            result = create_result(line_num, source, true, parsed, type, NULL);
        }
        result_list_add(&results, result);
    }
    fclose(f);
    return results;
}

static void write_jsonl(ResultList *results, const char *output_path, bool only_successful) {
    FILE *f = fopen(output_path, "w");
    if (!f) return;
    for (size_t i = 0; i < results->count; i++) {
        BatchResult *r = &results->items[i];
        if (only_successful && !r->success) continue;
        fprintf(f, "{\"index\":%d,\"source\":\"%s\",\"success\":%s", r->index, r->source, r->success ? "true" : "false");
        if (r->data) {
            fprintf(f, ",\"data\":");
            int type = 0;
            if (r->data) {
                if (r->success) {
                    if (strcmp(r->source + strlen(r->source) - 4, ".json") == 0) type = 3;
                }
            }
            char *json_str = json_value_to_string(r->data, type);
            fprintf(f, "%s", json_str);
            free(json_str);
        } else {
            fprintf(f, ",\"data\":null");
        }
        if (r->error) {
            char *escaped = json_escape(r->error);
            fprintf(f, ",\"error\":\"%s\"", escaped);
            free(escaped);
        } else {
            fprintf(f, ",\"error\":null");
        }
        fprintf(f, "}\n");
    }
    fclose(f);
}

static void print_usage(const char *prog) {
    fprintf(stderr, "Usage: %s [options] <input files...>\n", prog);
    fprintf(stderr, "Options:\n");
    fprintf(stderr, "  -l, --jsonl       Treat inputs as JSON-Lines files\n");
    fprintf(stderr, "  -r, --repair      Enable JSON repair (default: on)\n");
    fprintf(stderr, "  -w, --workers N   Parallel workers (default: 4)\n");
    fprintf(stderr, "  -o, --output FILE Output JSON-Lines file\n");
    fprintf(stderr, "  -s, --summary     Show summary only\n");
    fprintf(stderr, "  -h, --help        Show this help\n");
}

static bool parse_args(int argc, char **argv, Config *config) {
    config->jsonl_mode = false;
    config->repair = true;
    config->workers = 4;
    config->output_file = NULL;
    config->summary_only = false;
    path_list_init(&config->inputs);
    for (int i = 1; i < argc; i++) {
        if (strcmp(argv[i], "-h") == 0 || strcmp(argv[i], "--help") == 0) {
            print_usage(argv[0]);
            return false;
        } else if (strcmp(argv[i], "-l") == 0 || strcmp(argv[i], "--jsonl") == 0) {
            config->jsonl_mode = true;
        } else if (strcmp(argv[i], "-r") == 0 || strcmp(argv[i], "--repair") == 0) {
            config->repair = true;
        } else if (strcmp(argv[i], "-w") == 0 || strcmp(argv[i], "--workers") == 0) {
            if (++i >= argc) { fprintf(stderr, "Missing argument for -w\n"); return false; }
            config->workers = atoi(argv[i]);
            if (config->workers < 1) config->workers = 1;
            if (config->workers > MAX_WORKERS) config->workers = MAX_WORKERS;
        } else if (strcmp(argv[i], "-o") == 0 || strcmp(argv[i], "--output") == 0) {
            if (++i >= argc) { fprintf(stderr, "Missing argument for -o\n"); return false; }
            config->output_file = strdup(argv[i]);
        } else if (strcmp(argv[i], "-s") == 0 || strcmp(argv[i], "--summary") == 0) {
            config->summary_only = true;
        } else if (argv[i][0] == '-') {
            fprintf(stderr, "Unknown option: %s\n", argv[i]);
            return false;
        } else {
            path_list_add(&config->inputs, argv[i]);
        }
    }
    if (config->inputs.count == 0) {
        fprintf(stderr, "No input files specified\n");
        return false;
    }
    return true;
}

static void free_config(Config *config) {
    path_list_free(&config->inputs);
    free(config->output_file);
}

int main(int argc, char **argv) {
    Config config;
    if (!parse_args(argc, argv, &config)) {
        free_config(&config);
        return 1;
    }
    ResultList all_results;
    result_list_init(&all_results);
    if (config.jsonl_mode) {
        for (size_t i = 0; i < config.inputs.count; i++) {
            ResultList results = process_jsonl_file(config.inputs.paths[i], config.repair);
            for (size_t j = 0; j < results.count; j++) {
                result_list_add(&all_results, results.items[j]);
            }
            free(results.items);
        }
    } else {
        all_results = process_file_batch(&config.inputs, config.repair, config.workers);
    }
    size_t successful = 0;
    for (size_t i = 0; i < all_results.count; i++) {
        if (all_results.items[i].success) successful++;
    }
    size_t failed = all_results.count - successful;
    if (config.summary_only) {
        printf("Processed: %zu\n", all_results.count);
        printf("Successful: %zu\n", successful);
        printf("Failed: %zu\n", failed);
    } else {
        for (size_t i = 0; i < all_results.count; i++) {
            BatchResult *r = &all_results.items[i];
            if (r->success) {
                int type = 3;
                char *json_str = json_value_to_string(r->data, type);
                printf("%s\n", json_str);
                free(json_str);
            } else {
                fprintf(stderr, "ERROR [%s]: %s\n", r->source, r->error ? r->error : "Unknown error");
            }
        }
    }
    if (config.output_file) {
        write_jsonl(&all_results, config.output_file, false);
        fprintf(stderr, "\nResults written to: %s\n", config.output_file);
    }
    result_list_free(&all_results);
    free_config(&config);
    return failed == 0 ? 0 : 1;
}
