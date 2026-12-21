// abstraction-provenance: {"artifact_sha256": "06fe129f5f6c473bbd131c4378e4d1f159ffa4876b959dd7820b3072a31beeff", "source_sha256": "4f1a200d00a9dbd2b5a27f5f10302d5ebe3400d1f678d6b707c20e14d270c616", "target_language": "c"}
// update_docs_db.py — portiert nach c
// Quelle: python, OpenClaw@gateway1:scripts/update_docs_db.py
// Erzeugt: 2026-12-21 durch ABSTRACTIONS_MANAGER.py

#include <sqlite3.h>

#include <dirent.h>
#include <errno.h>
#include <limits.h>
#include <stdbool.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/stat.h>
#include <time.h>
#include <unistd.h>

#define WORKSPACE "/home/openclaw/.openclaw/workspace"
#define DB_PATH WORKSPACE "/db/docs.db"

typedef struct {
    char *name;
    char *path;
    char *category;
    char *description;
    char *type;
    bool has_symlink;
    char *symlink_path;
    char *last_update;
} Document;

typedef struct {
    Document *items;
    size_t length;
    size_t capacity;
} DocumentList;

static char *duplicate_string(const char *value)
{
    if (!value)
        value = "";
    size_t length = strlen(value);
    char *copy = malloc(length + 1);
    if (copy)
        memcpy(copy, value, length + 1);
    return copy;
}

static char *join_path(const char *directory, const char *name)
{
    size_t length = strlen(directory) + strlen(name) + 2;
    char *path = malloc(length);
    if (path)
        snprintf(path, length, "%s/%s", directory, name);
    return path;
}

static bool ends_with_md(const char *name)
{
    size_t length = strlen(name);
    return length >= 3 && strcmp(name + length - 3, ".md") == 0;
}

static char *read_symlink_target(const char *path)
{
    size_t capacity = 256;
    for (;;) {
        char *buffer = malloc(capacity + 1);
        if (!buffer)
            return NULL;

        ssize_t length = readlink(path, buffer, capacity);
        if (length < 0) {
            free(buffer);
            return NULL;
        }
        if ((size_t)length < capacity) {
            buffer[length] = '\0';
            return buffer;
        }

        free(buffer);
        if (capacity > SIZE_MAX / 2)
            return NULL;
        capacity *= 2;
    }
}

static char *get_description(const char *path)
{
    FILE *file = fopen(path, "r");
    if (!file)
        return duplicate_string("Dokumentation");

    char *line = NULL;
    size_t capacity = 0;
    ssize_t length = getline(&line, &capacity, file);
    fclose(file);

    if (length < 0) {
        free(line);
        return duplicate_string("Dokumentation");
    }

    while (length > 0 && (line[length - 1] == '\n' || line[length - 1] == '\r'))
        line[--length] = '\0';

    size_t start = 0;
    while (start < (size_t)length &&
           (line[start] == ' ' || line[start] == '\t' || line[start] == '\v' ||
            line[start] == '\f' || line[start] == '\r' || line[start] == '\n'))
        start++;

    size_t end = (size_t)length;
    while (end > start &&
           (line[end - 1] == ' ' || line[end - 1] == '\t' || line[end - 1] == '\v' ||
            line[end - 1] == '\f' || line[end - 1] == '\r' || line[end - 1] == '\n'))
        end--;

    if (start < end && line[start] == '#') {
        while (start < end && line[start] == '#')
            start++;
        while (start < end &&
               (line[start] == ' ' || line[start] == '\t' || line[start] == '\v' ||
                line[start] == '\f' || line[start] == '\r' || line[start] == '\n'))
            start++;
        while (end > start &&
               (line[end - 1] == ' ' || line[end - 1] == '\t' || line[end - 1] == '\v' ||
                line[end - 1] == '\f' || line[end - 1] == '\r' || line[end - 1] == '\n'))
            end--;
    } else if (end - start > 50) {
        end = start + 50;
        size_t position = start;
        size_t characters = 0;
        while (position < (size_t)length && characters < 50) {
            unsigned char c = (unsigned char)line[position];
            size_t character_length = c < 0x80 ? 1 : (c & 0xE0) == 0xC0 ? 2 :
                                      (c & 0xF0) == 0xE0 ? 3 :
                                      (c & 0xF8) == 0xF0 ? 4 : 1;
            if (position + character_length > (size_t)length)
                character_length = 1;
            position += character_length;
            characters++;
        }
        end = position;
    }

    size_t result_length = end - start;
    bool abbreviated = !(start < (size_t)length && line[start] == '#') &&
                       (size_t)length - start > 50;
    char *result = malloc(result_length + (abbreviated ? 4 : 0) + 1);
    if (result) {
        memcpy(result, line + start, result_length);
        if (abbreviated)
            memcpy(result + result_length, "...", 3);
        result[result_length + (abbreviated ? 3 : 0)] = '\0';
    }
    free(line);
    return result ? result : duplicate_string("Dokumentation");
}

static char *get_mtime(const char *path)
{
    struct stat info;
    if (stat(path, &info) != 0)
        return duplicate_string("2026-04-18");

    struct tm local;
    if (!localtime_r(&info.st_mtime, &local))
        return duplicate_string("2026-04-18");

    char formatted[16];
    if (strftime(formatted, sizeof(formatted), "%Y-%m-%d", &local) == 0)
        return duplicate_string("2026-04-18");
    return duplicate_string(formatted);
}

static bool append_document(DocumentList *list, const char *name, const char *path,
                            const char *category, const char *description,
                            const char *type, bool has_symlink,
                            const char *symlink_path, const char *mtime)
{
    if (list->length == list->capacity) {
        size_t new_capacity = list->capacity ? list->capacity * 2 : 32;
        Document *items = realloc(list->items, new_capacity * sizeof(*items));
        if (!items)
            return false;
        list->items = items;
        list->capacity = new_capacity;
    }

    Document document = {
        .name = duplicate_string(name),
        .path = duplicate_string(path),
        .category = duplicate_string(category),
        .description = duplicate_string(description),
        .type = duplicate_string(type),
        .has_symlink = has_symlink,
        .symlink_path = symlink_path ? duplicate_string(symlink_path) : NULL,
        .last_update = duplicate_string(mtime)
    };

    if (!document.name || !document.path || !document.category ||
        !document.description || !document.type || !document.last_update ||
        (symlink_path && !document.symlink_path)) {
        free(document.name);
        free(document.path);
        free(document.category);
        free(document.description);
        free(document.type);
        free(document.symlink_path);
        free(document.last_update);
        return false;
    }

    list->items[list->length++] = document;
    return true;
}

static void free_documents(DocumentList *list)
{
    for (size_t i = 0; i < list->length; i++) {
        Document *document = &list->items[i];
        free(document->name);
        free(document->path);
        free(document->category);
        free(document->description);
        free(document->type);
        free(document->symlink_path);
        free(document->last_update);
    }
    free(list->items);
    memset(list, 0, sizeof(*list));
}

static bool add_scanned_document(DocumentList *list, const char *directory,
                                 const char *name, const char *relative_path,
                                 const char *category, const char *type,
                                 bool inspect_symlink)
{
    char *full_path = join_path(directory, name);
    if (!full_path)
        return false;

    struct stat info;
    bool is_link = lstat(full_path, &info) == 0 && S_ISLNK(info.st_mode);
    char *description = get_description(full_path);
    char *mtime = get_mtime(full_path);
    char *target = inspect_symlink && is_link ? read_symlink_target(full_path) : NULL;

    char *actual_type = NULL;
    if (strcmp(type, "mcp-dynamic") == 0)
        actual_type = duplicate_string(is_link ? "symlink" : "guide");
    else if (strcmp(type, "websearch-dynamic") == 0)
        actual_type = duplicate_string(strstr(name, "GUIDE") ? "guide" : "config");
    else
        actual_type = duplicate_string(type);

    bool result = description && mtime && actual_type &&
                  append_document(list, name, relative_path, category, description,
                                  actual_type, inspect_symlink && is_link, target, mtime);

    free(full_path);
    free(description);
    free(mtime);
    free(target);
    free(actual_type);
    return result;
}

/* Scannt alle .md-Dateien im angegebenen Verzeichnis. */
static bool scan_directory(DocumentList *list, const char *directory,
                           const char *relative_path, const char *category,
                           const char *type, bool inspect_symlink,
                           bool root_directory)
{
    DIR *dir = opendir(directory);
    if (!dir)
        return true;

    struct dirent *entry;
    bool success = true;
    while ((entry = readdir(dir)) != NULL) {
        if (!ends_with_md(entry->d_name))
            continue;

        char *full_path = join_path(directory, entry->d_name);
        if (!full_path) {
            success = false;
            break;
        }

        if (root_directory) {
            struct stat info;
            bool is_link = lstat(full_path, &info) == 0 && S_ISLNK(info.st_mode);
            bool is_file = stat(full_path, &info) == 0 && S_ISREG(info.st_mode);
            if (is_link || !is_file) {
                free(full_path);
                continue;
            }
        }

        free(full_path);
        if (!add_scanned_document(list, directory, entry->d_name, relative_path,
                                  category, type, inspect_symlink)) {
            success = false;
            break;
        }
    }

    closedir(dir);
    return success;
}

static bool scan_documentations(DocumentList *documents)
{
    if (!scan_directory(documents, WORKSPACE, "/", "main", "doc", false, true))
        return false;

    char path[PATH_MAX];
    snprintf(path, sizeof(path), "%s/websearch", WORKSPACE);
    if (!scan_directory(documents, path, "websearch/", "websearch",
                        "websearch-dynamic", true, false))
        return false;

    snprintf(path, sizeof(path), "%s/mcp", WORKSPACE);
    if (!scan_directory(documents, path, "mcp/", "mcp", "mcp-dynamic", true, false))
        return false;

    snprintf(path, sizeof(path), "%s/docs", WORKSPACE);
    DIR *docs_dir = opendir(path);
    if (docs_dir) {
        struct dirent *entry;
        while ((entry = readdir(docs_dir)) != NULL) {
            if (strcmp(entry->d_name, ".") == 0 || strcmp(entry->d_name, "..") == 0)
                continue;

            char *subdir = join_path(path, entry->d_name);
            if (!subdir) {
                closedir(docs_dir);
                return false;
            }

            struct stat info;
            bool is_directory = stat(subdir, &info) == 0 && S_ISDIR(info.st_mode);
            if (is_directory) {
                size_t relative_length = strlen(entry->d_name) + sizeof("docs//");
                char *relative = malloc(relative_length);
                if (!relative) {
                    free(subdir);
                    closedir(docs_dir);
                    return false;
                }
                snprintf(relative, relative_length, "docs/%s/", entry->d_name);
                bool success = scan_directory(documents, subdir, relative,
                                              entry->d_name, "doc", false, false);
                free(relative);
                if (!success) {
                    free(subdir);
                    closedir(docs_dir);
                    return false;
                }
            }
            free(subdir);
        }
        closedir(docs_dir);
    }

    const char *categories[] = {"cluster", "memory", "reports", "skills"};
    for (size_t i = 0; i < sizeof(categories) / sizeof(categories[0]); i++) {
        snprintf(path, sizeof(path), "%s/%s", WORKSPACE, categories[i]);
        char relative[64];
        snprintf(relative, sizeof(relative), "%s/", categories[i]);
        if (!scan_directory(documents, path, relative, categories[i], "doc", false, false))
            return false;
    }

    return true;
}

static bool update_database(const DocumentList *documents, size_t *inserted)
{
    sqlite3 *database = NULL;
    if (sqlite3_open(DB_PATH, &database) != SQLITE_OK) {
        fprintf(stderr, "SQLite-Fehler: %s\n", database ? sqlite3_errmsg(database) : "Öffnen fehlgeschlagen");
        if (database)
            sqlite3_close(database);
        return false;
    }

    char *error = NULL;
    if (sqlite3_exec(database, "DELETE FROM documents WHERE category != 'config'",
                     NULL, NULL, &error) != SQLITE_OK) {
        fprintf(stderr, "SQLite-Fehler: %s\n", error ? error : sqlite3_errmsg(database));
        sqlite3_free(error);
        sqlite3_close(database);
        return false;
    }

    const char *sql =
        "INSERT INTO documents "
        "(name, path, category, description, type, has_symlink, symlink_path, last_update) "
        "VALUES (?,?,?,?,?,?,?,?)";
    sqlite3_stmt *statement = NULL;
    if (sqlite3_prepare_v2(database, sql, -1, &statement, NULL) != SQLITE_OK) {
        fprintf(stderr, "SQLite-Fehler: %s\n", sqlite3_errmsg(database));
        sqlite3_close(database);
        return false;
    }

    size_t count = 0;
    for (size_t i = 0; i < documents->length; i++) {
        const Document *document = &documents->items[i];
        sqlite3_bind_text(statement, 1, document->name, -1, SQLITE_TRANSIENT);
        sqlite3_bind_text(statement, 2, document->path, -1, SQLITE_TRANSIENT);
        sqlite3_bind_text(statement, 3, document->category, -1, SQLITE_TRANSIENT);
        sqlite3_bind_text(statement, 4, document->description, -1, SQLITE_TRANSIENT);
        sqlite3_bind_text(statement, 5, document->type, -1, SQLITE_TRANSIENT);
        sqlite3_bind_int(statement, 6, document->has_symlink ? 1 : 0);
        if (document->symlink_path)
            sqlite3_bind_text(statement, 7, document->symlink_path, -1, SQLITE_TRANSIENT);
        else
            sqlite3_bind_null(statement, 7);
        sqlite3_bind_text(statement, 8, document->last_update, -1, SQLITE_TRANSIENT);

        if (sqlite3_step(statement) != SQLITE_DONE) {
            fprintf(stderr, "SQLite-Fehler: %s\n", sqlite3_errmsg(database));
            sqlite3_finalize(statement);
            sqlite3_close(database);
            return false;
        }
        sqlite3_reset(statement);
        sqlite3_clear_bindings(statement);
        count++;
    }

    sqlite3_finalize(statement);
    if (sqlite3_exec(database, "COMMIT", NULL, NULL, &error) != SQLITE_OK) {
        fprintf(stderr, "SQLite-Fehler: %s\n", error ? error : sqlite3_errmsg(database));
        sqlite3_free(error);
        sqlite3_close(database);
        return false;
    }

    sqlite3_close(database);
    *inserted = count;
    return true;
}

static void write_json_string(FILE *file, const unsigned char *text, size_t length)
{
    fputc('"', file);
    for (size_t i = 0; i < length; i++) {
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

static void write_json_value(FILE *file, sqlite3_stmt *statement, int column)
{
    int type = sqlite3_column_type(statement, column);
    if (type == SQLITE_NULL) {
        fputs("null", file);
    } else if (type == SQLITE_INTEGER) {
        fprintf(file, "%lld", (long long)sqlite3_column_int64(statement, column));
    } else if (type == SQLITE_FLOAT) {
        fprintf(file, "%.15g", sqlite3_column_double(statement, column));
    } else {
        const unsigned char *text = sqlite3_column_text(statement, column);
        int length = sqlite3_column_bytes(statement, column);
        if (type == SQLITE_BLOB) {
            fputc('"', file);
            fputs("b'", file);
            for (int i = 0; i < length; i++) {
                unsigned char c = sqlite3_column_blob(statement, column)[i];
                if (c == '\\' || c == '\'')
                    fputc('\\', file);
                if (c >= 32 && c < 127)
                    fputc(c, file);
                else
                    fprintf(file, "\\x%02x", c);
            }
            fputs("'", file);
            fputc('"', file);
        } else {
            write_json_string(file, text ? text : (const unsigned char *)"",
                              text ? (size_t)length : 0);
        }
    }
}

static void write_csv_field(FILE *file, sqlite3_stmt *statement, int column)
{
    int type = sqlite3_column_type(statement, column);
    if (type == SQLITE_NULL)
        return;

    const unsigned char *text;
    int length;
    char number[64];

    if (type == SQLITE_INTEGER) {
        snprintf(number, sizeof(number), "%lld",
                 (long long)sqlite3_column_int64(statement, column));
        text = (const unsigned char *)number;
        length = (int)strlen(number);
    } else if (type == SQLITE_FLOAT) {
        snprintf(number, sizeof(number), "%.15g", sqlite3_column_double(statement, column));
        text = (const unsigned char *)number;
        length = (int)strlen(number);
    } else if (type == SQLITE_BLOB) {
        const unsigned char *blob = sqlite3_column_blob(statement, column);
        int blob_length = sqlite3_column_bytes(statement, column);
        fputc('"', file);
        fputs("b'", file);
        for (int i = 0; i < blob_length; i++) {
            unsigned char c = blob[i];
            if (c == '\\' || c == '\'')
                fputc('\\', file);
            if (c >= 32 && c < 127)
                fputc(c, file);
            else
                fprintf(file, "\\x%02x", c);
        }
        fputs("'", file);
        fputc('"', file);
        return;
    } else {
        text = sqlite3_column_text(statement, column);
        length = sqlite3_column_bytes(statement, column);
    }

    bool quote = false;
    for (int i = 0; i < length; i++) {
        if (text[i] == ',' || text[i] == '"' || text[i] == '\n' || text[i] == '\r') {
            quote = true;
            break;
        }
    }

    if (quote)
        fputc('"', file);
    for (int i = 0; i < length; i++) {
        if (text[i] == '"')
            fputc('"', file);
        fputc(text[i], file);
    }
    if (quote)
        fputc('"', file);
}

static bool export_table(sqlite3 *database, const char *table)
{
    char sql[128];
    snprintf(sql, sizeof(sql), "SELECT * FROM %s", table);

    sqlite3_stmt *statement = NULL;
    if (sqlite3_prepare_v2(database, sql, -1, &statement, NULL) != SQLITE_OK) {
        fprintf(stderr, "SQLite-Fehler: %s\n", sqlite3_errmsg(database));
        return false;
    }

    char json_path[PATH_MAX];
    char csv_path[PATH_MAX];
    snprintf(json_path, sizeof(json_path), "%s/db_%s.json", WORKSPACE, table);
    snprintf(csv_path, sizeof(csv_path), "%s/db_%s.csv", WORKSPACE, table);

    FILE *json = fopen(json_path, "w");
    FILE *csv = fopen(csv_path, "w");
    if (!json || !csv) {
        fprintf(stderr, "Datei konnte nicht erstellt werden: %s\n", strerror(errno));
        if (json)
            fclose(json);
        if (csv)
            fclose(csv);
        sqlite3_finalize(statement);
        return false;
    }

    int columns = sqlite3_column_count(statement);
    for (int column = 0; column < columns; column++) {
        if (column)
            fputc(',', csv);
        const char *name = sqlite3_column_name(statement, column);
        bool quote = strpbrk(name, ",\"\r\n") != NULL;
        if (quote)
            fputc('"', csv);
        for (const char *p = name; *p; p++) {
            if (*p == '"')
                fputc('"', csv);
            fputc(*p, csv);
        }
        if (quote)
            fputc('"', csv);
    }
    fputs("\r\n", csv);
    fputs("[\n", json);

    bool first_row = true;
    int result;
    while ((result = sqlite3_step(statement)) == SQLITE_ROW) {
        if (!first_row)
            fputs(",\n", json);
        first_row = false;
        fputs("  {\n", json);

        for (int column = 0; column < columns; column++) {
            fputs("    ", json);
            write_json_string(json, (const unsigned char *)sqlite3_column_name(statement, column),
                              strlen(sqlite3_column_name(statement, column)));
            fputs(": ", json);
            write_json_value(json, statement, column);
            fputs(column + 1 == columns ? "\n" : ",\n", json);

            if (column)
                fputc(',', csv);
            write_csv_field(csv, statement, column);
        }
        fputs("  }", json);
        fputs("\r\n", csv);
    }

    fputs("\n]\n", json);
    bool success = result == SQLITE_DONE && !ferror(json) && !ferror(csv);
    if (!success && result != SQLITE_DONE)
        fprintf(stderr, "SQLite-Fehler: %s\n", sqlite3_errmsg(database));

    fclose(json);
    fclose(csv);
    sqlite3_finalize(statement);

    if (success) {
        printf("✅ %s\n", json_path);
        printf("✅ %s\n", csv_path);
    }
    return success;
}

static bool export_all(void)
{
    sqlite3 *database = NULL;
    if (sqlite3_open(DB_PATH, &database) != SQLITE_OK) {
        fprintf(stderr, "SQLite-Fehler: %s\n", database ? sqlite3_errmsg(database) : "Öffnen fehlgeschlagen");
        if (database)
            sqlite3_close(database);
        return false;
    }

    const char *tables[] = {"documents", "skills", "symlinks"};
    bool success = true;
    for (size_t i = 0; i < sizeof(tables) / sizeof(tables[0]); i++) {
        if (!export_table(database, tables[i])) {
            success = false;
            break;
        }
    }

    sqlite3_close(database);
    return success;
}

int main(void)
{
    printf("============================================================\n");
    printf("DOCS.DB UPDATER\n");
    printf("============================================================\n");

    printf("\n--- Scanne Dokumentationen ---\n");
    DocumentList documents = {0};
    if (!scan_documentations(&documents)) {
        fprintf(stderr, "Fehler beim Scannen der Dokumentationen.\n");
        free_documents(&documents);
        return 1;
    }
    printf("Gefunden: %zu Dokumente\n", documents.length);

    printf("\n--- Aktualisiere docs.db ---\n");
    size_t inserted = 0;
    if (!update_database(&documents, &inserted)) {
        free_documents(&documents);
        return 1;
    }
    printf("✅ %zu Dokumente in docs.db aktualisiert\n", inserted);
    free_documents(&documents);

    printf("\n--- Erstelle Exporte ---\n");
    if (!export_all())
        return 1;

    printf("\n============================================================\n");
    printf("DOCS.DB AKTUALISIERT\n");
    printf("============================================================\n");
    return 0;
}
