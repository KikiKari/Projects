// abstraction-provenance: {"artifact_sha256": "0786d0eacd1314a0d5fe74dc6a5d5c6bb0fca638334396b863fa715db84482d6", "source_sha256": "be15cd76b4061ca27fcb2bd887b2f5b61a487b9a9289549a5015cc720adf6e9e", "target_language": "c"}
// update_docs_db.py — portiert nach c
// Quelle: python, OpenClaw@gateway2:scripts/update_docs_db.py
// Erzeugt: 2026-12-21 durch ABSTRACTIONS_MANAGER.py

#include <dirent.h>
#include <errno.h>
#include <openssl/evp.h>
#include <sqlite3.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/stat.h>
#include <time.h>

#define WORKSPACE "/workspace"
#define DB_PATH "/workspace/db/docs.db"

typedef struct {
    char *path;
    char hash[33];
    double indexed;
    long long words;
} Document;

typedef struct {
    Document *items;
    size_t count;
    size_t capacity;
} DocumentList;

static void fail(const char *message)
{
    perror(message);
    exit(EXIT_FAILURE);
}

static void *xmalloc(size_t size)
{
    void *ptr = malloc(size ? size : 1);
    if (!ptr)
        fail("malloc");
    return ptr;
}

static char *xstrdup(const char *s)
{
    char *copy = strdup(s);
    if (!copy)
        fail("strdup");
    return copy;
}

static char *join_path(const char *a, const char *b)
{
    size_t alen = strlen(a);
    size_t blen = strlen(b);
    int slash = alen > 0 && a[alen - 1] != '/';
    char *result = xmalloc(alen + (size_t)slash + blen + 1);
    memcpy(result, a, alen);
    if (slash)
        result[alen++] = '/';
    memcpy(result + alen, b, blen + 1);
    return result;
}

static int excluded_component(const char *relative)
{
    const char *p = relative;
    while (*p) {
        const char *end = strchr(p, '/');
        size_t len = end ? (size_t)(end - p) : strlen(p);
        if ((len == 12 && memcmp(p, "node_modules", 12) == 0) ||
            (len == 4 && memcmp(p, ".git", 4) == 0) ||
            (len == 7 && memcmp(p, "backups", 7) == 0))
            return 1;
        if (!end)
            break;
        p = end + 1;
    }
    return 0;
}

static void append_document(DocumentList *list, const char *path,
                            const char *relative, double indexed);

static void scan_directory(DocumentList *list, const char *path,
                           const char *relative, double indexed)
{
    DIR *dir = opendir(path);
    if (!dir)
        return;

    struct dirent *entry;
    while ((entry = readdir(dir)) != NULL) {
        if (strcmp(entry->d_name, ".") == 0 || strcmp(entry->d_name, "..") == 0)
            continue;

        char *child_path = join_path(path, entry->d_name);
        char *child_relative = relative[0]
            ? join_path(relative, entry->d_name)
            : xstrdup(entry->d_name);

        if (!excluded_component(child_relative)) {
            struct stat st;
            if (lstat(child_path, &st) == 0 && S_ISDIR(st.st_mode)) {
                scan_directory(list, child_path, child_relative, indexed);
            } else if (lstat(child_path, &st) == 0 && S_ISREG(st.st_mode)) {
                size_t len = strlen(entry->d_name);
                if (len >= 3 && strcmp(entry->d_name + len - 3, ".md") == 0)
                    append_document(list, child_path, child_relative, indexed);
            }
        }

        free(child_path);
        free(child_relative);
    }
    closedir(dir);
}

static void file_hash(const char *path, char output[33])
{
    FILE *file = fopen(path, "rb");
    if (!file)
        fail("open markdown file");

    EVP_MD_CTX *ctx = EVP_MD_CTX_new();
    if (!ctx)
        fail("EVP_MD_CTX_new");
    if (EVP_DigestInit_ex(ctx, EVP_md5(), NULL) != 1)
        fail("EVP_DigestInit_ex");

    unsigned char buffer[8192];
    size_t n;
    while ((n = fread(buffer, 1, sizeof(buffer), file)) > 0) {
        if (EVP_DigestUpdate(ctx, buffer, n) != 1)
            fail("EVP_DigestUpdate");
    }
    if (ferror(file))
        fail("read markdown file");

    unsigned char digest[EVP_MAX_MD_SIZE];
    unsigned int digest_len = 0;
    if (EVP_DigestFinal_ex(ctx, digest, &digest_len) != 1)
        fail("EVP_DigestFinal_ex");

    EVP_MD_CTX_free(ctx);
    fclose(file);

    static const char hex[] = "0123456789abcdef";
    for (unsigned int i = 0; i < digest_len; ++i) {
        output[i * 2] = hex[digest[i] >> 4];
        output[i * 2 + 1] = hex[digest[i] & 15];
    }
    output[digest_len * 2] = '\0';
}

static int is_unicode_whitespace(uint32_t cp)
{
    return (cp >= 0x0009 && cp <= 0x000d) ||
           (cp >= 0x001c && cp <= 0x0020) ||
           cp == 0x0085 || cp == 0x00a0 || cp == 0x1680 ||
           (cp >= 0x2000 && cp <= 0x200a) ||
           cp == 0x2028 || cp == 0x2029 || cp == 0x202f ||
           cp == 0x205f || cp == 0x3000;
}

static long long count_words(const char *path)
{
    FILE *file = fopen(path, "rb");
    if (!file)
        return 0;

    size_t length = 0, capacity = 8192;
    unsigned char *data = xmalloc(capacity);
    size_t n;
    while ((n = fread(data + length, 1, capacity - length, file)) > 0) {
        length += n;
        if (capacity - length < 4096) {
            if (capacity > SIZE_MAX / 2) {
                free(data);
                fclose(file);
                return 0;
            }
            capacity *= 2;
            unsigned char *next = realloc(data, capacity);
            if (!next) {
                free(data);
                fclose(file);
                return 0;
            }
            data = next;
        }
    }
    if (ferror(file)) {
        free(data);
        fclose(file);
        return 0;
    }
    fclose(file);

    long long words = 0;
    int in_word = 0;
    size_t i = 0;
    while (i < length) {
        uint32_t cp;
        size_t used = 1;
        unsigned char c = data[i];

        if (c < 0x80) {
            cp = c;
        } else if (c >= 0xc2 && c <= 0xdf && i + 1 < length &&
                   (data[i + 1] & 0xc0) == 0x80) {
            cp = ((uint32_t)(c & 0x1f) << 6) | (data[i + 1] & 0x3f);
            used = 2;
        } else if (c >= 0xe0 && c <= 0xef && i + 2 < length &&
                   (data[i + 1] & 0xc0) == 0x80 &&
                   (data[i + 2] & 0xc0) == 0x80 &&
                   !(c == 0xe0 && data[i + 1] < 0xa0) &&
                   !(c == 0xed && data[i + 1] >= 0xa0)) {
            cp = ((uint32_t)(c & 0x0f) << 12) |
                 ((uint32_t)(data[i + 1] & 0x3f) << 6) |
                 (data[i + 2] & 0x3f);
            used = 3;
        } else if (c >= 0xf0 && c <= 0xf4 && i + 3 < length &&
                   (data[i + 1] & 0xc0) == 0x80 &&
                   (data[i + 2] & 0xc0) == 0x80 &&
                   (data[i + 3] & 0xc0) == 0x80 &&
                   !(c == 0xf0 && data[i + 1] < 0x90) &&
                   !(c == 0xf4 && data[i + 1] >= 0x90)) {
            cp = ((uint32_t)(c & 0x07) << 18) |
                 ((uint32_t)(data[i + 1] & 0x3f) << 12) |
                 ((uint32_t)(data[i + 2] & 0x3f) << 6) |
                 (data[i + 3] & 0x3f);
            used = 4;
        } else {
            ++i;
            continue;
        }

        if (is_unicode_whitespace(cp)) {
            in_word = 0;
        } else if (!in_word) {
            ++words;
            in_word = 1;
        }
        i += used;
    }

    free(data);
    return words;
}

static void append_document(DocumentList *list, const char *path,
                            const char *relative, double indexed)
{
    if (list->count == list->capacity) {
        size_t new_capacity = list->capacity ? list->capacity * 2 : 32;
        Document *next = realloc(list->items, new_capacity * sizeof(*next));
        if (!next)
            fail("realloc");
        list->items = next;
        list->capacity = new_capacity;
    }

    Document *doc = &list->items[list->count++];
    doc->path = xstrdup(relative);
    file_hash(path, doc->hash);
    doc->indexed = indexed;
    doc->words = count_words(path);
}

static void check_sqlite(int rc, sqlite3 *db, const char *operation)
{
    if (rc != SQLITE_OK && rc != SQLITE_DONE && rc != SQLITE_ROW) {
        fprintf(stderr, "%s: %s\n", operation, db ? sqlite3_errmsg(db) : "SQLite error");
        exit(EXIT_FAILURE);
    }
}

static void ensure_schema(sqlite3 *db)
{
    const char *sql =
        "CREATE TABLE IF NOT EXISTS documents ("
        "path TEXT PRIMARY KEY, content_hash TEXT, last_indexed REAL, word_count INTEGER);"
        "CREATE TABLE IF NOT EXISTS tags ("
        "id INTEGER PRIMARY KEY AUTOINCREMENT, path TEXT, tag TEXT);";
    char *error = NULL;
    int rc = sqlite3_exec(db, sql, NULL, NULL, &error);
    if (rc != SQLITE_OK) {
        fprintf(stderr, "%s\n", error ? error : sqlite3_errmsg(db));
        sqlite3_free(error);
        exit(EXIT_FAILURE);
    }
}

static void update_database(const DocumentList *list)
{
    sqlite3 *db = NULL;
    check_sqlite(sqlite3_open(DB_PATH, &db), db, "sqlite3_open");
    ensure_schema(db);

    char *error = NULL;
    int rc = sqlite3_exec(db, "BEGIN; DELETE FROM documents;", NULL, NULL, &error);
    if (rc != SQLITE_OK) {
        fprintf(stderr, "%s\n", error ? error : sqlite3_errmsg(db));
        sqlite3_free(error);
        sqlite3_close(db);
        exit(EXIT_FAILURE);
    }

    sqlite3_stmt *stmt = NULL;
    check_sqlite(sqlite3_prepare_v2(db,
        "INSERT INTO documents (path, content_hash, last_indexed, word_count) "
        "VALUES (?, ?, ?, ?)", -1, &stmt, NULL), db, "prepare insert");

    for (size_t i = 0; i < list->count; ++i) {
        const Document *doc = &list->items[i];
        sqlite3_bind_text(stmt, 1, doc->path, -1, SQLITE_TRANSIENT);
        sqlite3_bind_text(stmt, 2, doc->hash, -1, SQLITE_TRANSIENT);
        sqlite3_bind_double(stmt, 3, doc->indexed);
        sqlite3_bind_int64(stmt, 4, doc->words);
        check_sqlite(sqlite3_step(stmt), db, "insert document");
        sqlite3_reset(stmt);
        sqlite3_clear_bindings(stmt);
    }

    sqlite3_finalize(stmt);
    check_sqlite(sqlite3_exec(db, "COMMIT", NULL, NULL, NULL), db, "commit");
    sqlite3_close(db);
}

static void write_json_string(FILE *file, const unsigned char *text, int length)
{
    fputc('"', file);
    for (int i = 0; i < length; ++i) {
        unsigned char c = text[i];
        switch (c) {
        case '"': fputs("\\\"", file); break;
        case '\\': fputs("\\\\", file); break;
        case '\b': fputs("\\b", file); break;
        case '\f': fputs("\\f", file); break;
        case '\n': fputs("\\n", file); break;
        case '\r': fputs("\\r", file); break;
        case '\t': fputs("\\t", file); break;
        default:
            if (c < 0x20)
                fprintf(file, "\\u%04x", c);
            else
                fputc(c, file);
        }
    }
    fputc('"', file);
}

static void write_csv_field(FILE *file, const unsigned char *text, int length)
{
    int quote = 0;
    for (int i = 0; i < length; ++i) {
        if (text[i] == ',' || text[i] == '"' || text[i] == '\r' || text[i] == '\n') {
            quote = 1;
            break;
        }
    }
    if (quote)
        fputc('"', file);
    for (int i = 0; i < length; ++i) {
        if (text[i] == '"')
            fputc('"', file);
        fputc(text[i], file);
    }
    if (quote)
        fputc('"', file);
}

static void write_sqlite_json_value(FILE *file, sqlite3_stmt *stmt, int column)
{
    int type = sqlite3_column_type(stmt, column);
    if (type == SQLITE_NULL) {
        fputs("null", file);
    } else if (type == SQLITE_INTEGER) {
        fprintf(file, "%lld", (long long)sqlite3_column_int64(stmt, column));
    } else if (type == SQLITE_FLOAT) {
        double value = sqlite3_column_double(stmt, column);
        if (value != value || value == 1.0 / 0.0 || value == -1.0 / 0.0)
            fputs("null", file);
        else
            fprintf(file, "%.17g", value);
    } else {
        const unsigned char *value = sqlite3_column_text(stmt, column);
        int length = sqlite3_column_bytes(stmt, column);
        write_json_string(file, value ? value : (const unsigned char *)"", length);
    }
}

static void write_sqlite_csv_value(FILE *file, sqlite3_stmt *stmt, int column)
{
    int type = sqlite3_column_type(stmt, column);
    if (type == SQLITE_NULL)
        return;
    if (type == SQLITE_INTEGER) {
        fprintf(file, "%lld", (long long)sqlite3_column_int64(stmt, column));
    } else if (type == SQLITE_FLOAT) {
        fprintf(file, "%.17g", sqlite3_column_double(stmt, column));
    } else {
        const unsigned char *value = sqlite3_column_text(stmt, column);
        int length = sqlite3_column_bytes(stmt, column);
        write_csv_field(file, value ? value : (const unsigned char *)"", length);
    }
}

static void export_table(const char *table)
{
    sqlite3 *db = NULL;
    int rc = sqlite3_open(DB_PATH, &db);
    if (rc != SQLITE_OK) {
        fprintf(stderr, "sqlite3_open: %s\n", db ? sqlite3_errmsg(db) : "SQLite error");
        if (db)
            sqlite3_close(db);
        exit(EXIT_FAILURE);
    }

    char query[128];
    snprintf(query, sizeof(query), "SELECT * FROM %s", table);
    sqlite3_stmt *stmt = NULL;
    check_sqlite(sqlite3_prepare_v2(db, query, -1, &stmt, NULL), db, "prepare export");

    char json_name[128], csv_name[128];
    snprintf(json_name, sizeof(json_name), WORKSPACE "/db_%s.json", table);
    snprintf(csv_name, sizeof(csv_name), WORKSPACE "/db_%s.csv", table);
    FILE *json = fopen(json_name, "w");
    if (!json)
        fail("open JSON export");

    fputs("[", json);
    int columns = sqlite3_column_count(stmt);
    int row_count = 0;
    while ((rc = sqlite3_step(stmt)) == SQLITE_ROW) {
        fputs(row_count ? ",\n  {\n" : "\n  {\n", json);
        for (int col = 0; col < columns; ++col) {
            if (col)
                fputs(",\n", json);
            fputs("    ", json);
            write_json_string(json,
                (const unsigned char *)sqlite3_column_name(stmt, col),
                (int)strlen(sqlite3_column_name(stmt, col)));
            fputs(": ", json);
            write_sqlite_json_value(json, stmt, col);
        }
        fputs("\n  }", json);
        ++row_count;
    }
    if (rc != SQLITE_DONE)
        check_sqlite(rc, db, "read export");
    if (row_count)
        fputc('\n', json);
    fputs("]", json);
    if (fclose(json) != 0)
        fail("write JSON export");
    sqlite3_finalize(stmt);

    check_sqlite(sqlite3_prepare_v2(db, query, -1, &stmt, NULL), db, "prepare CSV export");
    FILE *csv = fopen(csv_name, "w");
    if (!csv)
        fail("open CSV export");

    rc = sqlite3_step(stmt);
    if (rc == SQLITE_ROW) {
        for (int col = 0; col < columns; ++col) {
            if (col)
                fputc(',', csv);
            const char *name = sqlite3_column_name(stmt, col);
            write_csv_field(csv, (const unsigned char *)name, (int)strlen(name));
        }
        fputs("\r\n", csv);

        do {
            for (int col = 0; col < columns; ++col) {
                if (col)
                    fputc(',', csv);
                write_sqlite_csv_value(csv, stmt, col);
            }
            fputs("\r\n", csv);
            rc = sqlite3_step(stmt);
        } while (rc == SQLITE_ROW);

        if (rc != SQLITE_DONE)
            check_sqlite(rc, db, "read CSV export");
    } else if (rc == SQLITE_DONE) {
        fputs("\r\n", csv);
    } else {
        check_sqlite(rc, db, "read CSV export");
    }

    if (fclose(csv) != 0)
        fail("write CSV export");
    sqlite3_finalize(stmt);
    sqlite3_close(db);
}

int main(void)
{
    puts("============================================================");
    puts("DOCS.DB UPDATER");
    puts("============================================================");

    DocumentList documents = {0};
    double indexed = (double)time(NULL);
    scan_directory(&documents, WORKSPACE, "", indexed);

    printf("Gefunden: %zu Dokumente\n", documents.count);
    update_database(&documents);
    printf("✅ %zu Dokumente in docs.db aktualisiert\n", documents.count);
    export_table("documents");
    export_table("tags");
    puts("✅ Exporte aktualisiert");
    putchar('\n');
    puts("============================================================");
    puts("DOCS.DB AKTUALISIERT");
    puts("============================================================");

    for (size_t i = 0; i < documents.count; ++i)
        free(documents.items[i].path);
    free(documents.items);
    return 0;
}
