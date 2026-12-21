// abstraction-provenance: {"artifact_sha256": "8f5b9121af13d36b1a98b04ef2d477ab28556bee50dcf6861fabba6cb8db72a4", "source_sha256": "6b7d2f5cf57c1b0b7f22fc38614434c95ac462a10906924764335939ac2e863a", "target_language": "c"}
// tree_indexer_v2.py — portiert nach c
// Quelle: python, OpenClaw@gateway2:scripts/tree_indexer_v2.py
// Erzeugt: 2026-12-21 durch ABSTRACTIONS_MANAGER.py

#include <sqlite3.h>
#include <openssl/md5.h>

#include <dirent.h>
#include <errno.h>
#include <inttypes.h>
#include <math.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/stat.h>
#include <time.h>
#include <unistd.h>

#define WORKSPACE "/workspace"
#define MAX_DEPTH 8

typedef struct {
    char *file_id;
    char *root_path;
    char *relative_path;
    char *name;
    char *type;
    int depth;
    char *parent_path;
    sqlite3_int64 size_bytes;
    double mtime_timestamp;
    char *mtime_iso;
} Entry;

typedef struct {
    Entry *items;
    size_t length;
    size_t capacity;
} EntryList;

typedef struct {
    int new_count;
    int modified;
    int unchanged;
    int moved;
    int deleted;
} Stats;

static sqlite3 *db = NULL;

static char *duplicate_string(const char *value) {
    if (!value) return NULL;
    size_t length = strlen(value);
    char *copy = malloc(length + 1);
    if (copy) memcpy(copy, value, length + 1);
    return copy;
}

static char *join_path(const char *left, const char *right) {
    size_t left_len = strlen(left);
    size_t right_len = strlen(right);
    int separator = left_len > 0 && left[left_len - 1] != '/';
    char *result = malloc(left_len + (size_t)separator + right_len + 1);
    if (!result) return NULL;
    memcpy(result, left, left_len);
    if (separator) result[left_len++] = '/';
    memcpy(result + left_len, right, right_len + 1);
    return result;
}

static char *make_file_id(const char *relative_path) {
    unsigned char digest[MD5_DIGEST_LENGTH];
    MD5((const unsigned char *)relative_path, strlen(relative_path), digest);

    char *result = malloc(17);
    if (!result) return NULL;

    for (int i = 0; i < 8; i++) {
        snprintf(result + i * 2, 3, "%02x", digest[i]);
    }
    result[16] = '\0';
    return result;
}

static char *format_mtime_iso(double timestamp) {
    time_t seconds = (time_t)timestamp;
    double fraction = timestamp - (double)seconds;
    long microseconds = lround(fraction * 1000000.0);

    if (microseconds >= 1000000) {
        seconds++;
        microseconds -= 1000000;
    } else if (microseconds < 0) {
        seconds--;
        microseconds += 1000000;
    }

    struct tm broken_down;
    if (!localtime_r(&seconds, &broken_down)) return NULL;

    char base[32];
    if (strftime(base, sizeof(base), "%Y-%m-%dT%H:%M:%S", &broken_down) == 0) {
        return NULL;
    }

    char result[64];
    if (microseconds != 0) {
        snprintf(result, sizeof(result), "%s.%06ld", base, microseconds);
    } else {
        snprintf(result, sizeof(result), "%s", base);
    }
    return duplicate_string(result);
}

static void append_entry(EntryList *list, Entry entry) {
    if (list->length == list->capacity) {
        size_t new_capacity = list->capacity ? list->capacity * 2 : 128;
        Entry *new_items = realloc(list->items, new_capacity * sizeof(*new_items));
        if (!new_items) return;
        list->items = new_items;
        list->capacity = new_capacity;
    }
    list->items[list->length++] = entry;
}

static char *path_basename(const char *path) {
    const char *last_slash = strrchr(path, '/');
    return duplicate_string(last_slash ? last_slash + 1 : path);
}

static char *path_parent(const char *path) {
    const char *last_slash = strrchr(path, '/');
    if (!last_slash) return duplicate_string("");
    size_t length = (size_t)(last_slash - path);
    if (length == 0) return duplicate_string("");
    char *parent = malloc(length + 1);
    if (!parent) return NULL;
    memcpy(parent, path, length);
    parent[length] = '\0';
    return parent;
}

static void scan_directory_recursive(const char *root_path,
                                     const char *relative_path,
                                     int depth,
                                     EntryList *entries) {
    if (depth > MAX_DEPTH) return;

    char *full_path = relative_path[0]
        ? join_path(root_path, relative_path)
        : duplicate_string(root_path);
    if (!full_path) return;

    struct stat stat_result;
    int stat_ok = stat(full_path, &stat_result) == 0;

    Entry entry;
    memset(&entry, 0, sizeof(entry));
    entry.file_id = make_file_id(relative_path);
    entry.root_path = duplicate_string(root_path);
    entry.relative_path = duplicate_string(relative_path);
    entry.name = path_basename(relative_path);
    entry.depth = depth;
    entry.parent_path = path_parent(relative_path);

    if (stat_ok && S_ISDIR(stat_result.st_mode)) {
        entry.type = duplicate_string("directory");
    } else {
        struct stat link_stat;
        if (lstat(full_path, &link_stat) == 0 && S_ISLNK(link_stat.st_mode)) {
            entry.type = duplicate_string("symlink");
        } else {
            entry.type = duplicate_string("file");
        }
    }

    if (stat_ok) {
        entry.size_bytes = (sqlite3_int64)stat_result.st_size;
        entry.mtime_timestamp = (double)stat_result.st_mtime;
#if defined(__APPLE__)
        entry.mtime_timestamp += (double)stat_result.st_mtimespec.tv_nsec / 1000000000.0;
#else
        entry.mtime_timestamp += (double)stat_result.st_mtim.tv_nsec / 1000000000.0;
#endif
        entry.mtime_iso = format_mtime_iso(entry.mtime_timestamp);
    } else {
        entry.size_bytes = 0;
        entry.mtime_timestamp = 0.0;
        entry.mtime_iso = NULL;
    }

    if (entry.file_id && entry.root_path && entry.relative_path && entry.name &&
        entry.type && entry.parent_path) {
        append_entry(entries, entry);
    } else {
        free(entry.file_id);
        free(entry.root_path);
        free(entry.relative_path);
        free(entry.name);
        free(entry.type);
        free(entry.parent_path);
        free(entry.mtime_iso);
    }

    /* Path.rglob does not recursively follow directory symlinks. */
    struct stat link_stat;
    if (!stat_ok || !S_ISDIR(stat_result.st_mode) ||
        (lstat(full_path, &link_stat) == 0 && S_ISLNK(link_stat.st_mode))) {
        free(full_path);
        return;
    }

    DIR *directory = opendir(full_path);
    if (!directory) {
        free(full_path);
        return;
    }

    struct dirent *item;
    while ((item = readdir(directory)) != NULL) {
        if (strcmp(item->d_name, ".") == 0 || strcmp(item->d_name, "..") == 0) {
            continue;
        }

        char *child_relative = relative_path[0]
            ? join_path(relative_path, item->d_name)
            : duplicate_string(item->d_name);
        if (!child_relative) continue;

        int child_depth = depth + 1;
        if (child_depth <= MAX_DEPTH) {
            scan_directory_recursive(root_path, child_relative, child_depth, entries);
        }
        free(child_relative);
    }

    closedir(directory);
    free(full_path);
}

static int execute_sql(const char *sql) {
    char *error_message = NULL;
    int result = sqlite3_exec(db, sql, NULL, NULL, &error_message);
    if (result != SQLITE_OK) {
        fprintf(stderr, "SQLite-Fehler: %s\n", error_message ? error_message : sqlite3_errmsg(db));
        sqlite3_free(error_message);
        return 0;
    }
    return 1;
}

static int connect_database(void) {
    if (db) return 1;
    char *path = join_path(WORKSPACE, "db/tree.db");
    if (!path) return 0;

    int result = sqlite3_open(path, &db);
    free(path);
    if (result != SQLITE_OK) {
        fprintf(stderr, "Datenbank konnte nicht geöffnet werden: %s\n",
                db ? sqlite3_errmsg(db) : "Unbekannter Fehler");
        return 0;
    }
    return 1;
}

static int init_schema_v2(void) {
    if (!connect_database()) return 0;

    const char *schema =
        "CREATE TABLE IF NOT EXISTS tree_entries_v2 ("
        "id INTEGER PRIMARY KEY AUTOINCREMENT,"
        "file_id TEXT UNIQUE,"
        "root_path TEXT NOT NULL,"
        "relative_path TEXT NOT NULL,"
        "name TEXT NOT NULL,"
        "type TEXT CHECK(type IN ('file', 'directory', 'symlink')),"
        "depth INTEGER,"
        "parent_path TEXT,"
        "size_bytes INTEGER,"
        "previous_size_bytes INTEGER,"
        "size_change_bytes INTEGER,"
        "mtime_timestamp REAL,"
        "mtime_iso TEXT,"
        "first_seen_timestamp REAL,"
        "last_seen_timestamp REAL,"
        "change_type TEXT CHECK(change_type IN "
        "('NEW', 'MODIFIED', 'MOVED', 'RENAMED', 'UNCHANGED', 'DELETED')),"
        "original_name TEXT,"
        "original_path TEXT,"
        "previous_path TEXT,"
        "content_hash TEXT,"
        "created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,"
        "updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP"
        ");"
        "CREATE TABLE IF NOT EXISTS file_history ("
        "id INTEGER PRIMARY KEY AUTOINCREMENT,"
        "file_id TEXT NOT NULL,"
        "timestamp REAL NOT NULL,"
        "change_type TEXT NOT NULL,"
        "old_path TEXT,"
        "new_path TEXT,"
        "old_size INTEGER,"
        "new_size INTEGER,"
        "FOREIGN KEY (file_id) REFERENCES tree_entries_v2(file_id)"
        ");"
        "CREATE INDEX IF NOT EXISTS idx_file_id ON tree_entries_v2(file_id);"
        "CREATE INDEX IF NOT EXISTS idx_path ON tree_entries_v2(relative_path);"
        "CREATE INDEX IF NOT EXISTS idx_mtime ON tree_entries_v2(mtime_timestamp);"
        "CREATE INDEX IF NOT EXISTS idx_change_type ON tree_entries_v2(change_type);";

    if (!execute_sql(schema)) return 0;
    printf("✅ tree.db Schema v2 erstellt/aktualisiert\n");
    return 1;
}

static double current_timestamp(void) {
    struct timespec now;
    if (clock_gettime(CLOCK_REALTIME, &now) != 0) return (double)time(NULL);
    return (double)now.tv_sec + (double)now.tv_nsec / 1000000000.0;
}

static int bind_text_or_null(sqlite3_stmt *statement, int index, const char *value) {
    if (value) return sqlite3_bind_text(statement, index, value, -1, SQLITE_TRANSIENT) == SQLITE_OK;
    return sqlite3_bind_null(statement, index) == SQLITE_OK;
}

static void bind_entry(sqlite3_stmt *statement, const Entry *entry) {
    sqlite3_bind_text(statement, 1, entry->file_id, -1, SQLITE_TRANSIENT);
    sqlite3_bind_text(statement, 2, entry->root_path, -1, SQLITE_TRANSIENT);
    sqlite3_bind_text(statement, 3, entry->relative_path, -1, SQLITE_TRANSIENT);
    sqlite3_bind_text(statement, 4, entry->name, -1, SQLITE_TRANSIENT);
    sqlite3_bind_text(statement, 5, entry->type, -1, SQLITE_TRANSIENT);
    sqlite3_bind_int(statement, 6, entry->depth);
    sqlite3_bind_text(statement, 7, entry->parent_path, -1, SQLITE_TRANSIENT);
    sqlite3_bind_int64(statement, 8, entry->size_bytes);
    sqlite3_bind_double(statement, 9, entry->mtime_timestamp);
    bind_text_or_null(statement, 10, entry->mtime_iso);
}

static int update_database(const EntryList *entries, Stats *stats) {
    if (!connect_database()) return 0;
    memset(stats, 0, sizeof(*stats));

    double now = current_timestamp();
    if (!execute_sql("UPDATE tree_entries_v2 SET change_type = NULL")) return 0;

    const char *select_existing_sql =
        "SELECT size_bytes, mtime_timestamp, relative_path "
        "FROM tree_entries_v2 WHERE file_id = ?";
    const char *update_existing_sql =
        "UPDATE tree_entries_v2 SET "
        "size_bytes = ?, previous_size_bytes = ?, size_change_bytes = ?, "
        "mtime_timestamp = ?, mtime_iso = ?, last_seen_timestamp = ?, "
        "change_type = ?, previous_path = ?, "
        "original_path = COALESCE(original_path, ?), "
        "updated_at = CURRENT_TIMESTAMP WHERE file_id = ?";
    const char *insert_sql =
        "INSERT INTO tree_entries_v2 "
        "(file_id, root_path, relative_path, name, type, depth, parent_path, "
        "size_bytes, previous_size_bytes, size_change_bytes, "
        "mtime_timestamp, mtime_iso, first_seen_timestamp, last_seen_timestamp, "
        "change_type, content_hash) "
        "VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)";
    const char *history_sql =
        "INSERT INTO file_history "
        "(file_id, timestamp, change_type, old_path, new_path, old_size, new_size) "
        "VALUES (?, ?, ?, ?, ?, ?, ?)";

    sqlite3_stmt *select_existing = NULL;
    sqlite3_stmt *update_existing = NULL;
    sqlite3_stmt *insert_statement = NULL;
    sqlite3_stmt *history_statement = NULL;

    if (sqlite3_prepare_v2(db, select_existing_sql, -1, &select_existing, NULL) != SQLITE_OK ||
        sqlite3_prepare_v2(db, update_existing_sql, -1, &update_existing, NULL) != SQLITE_OK ||
        sqlite3_prepare_v2(db, insert_sql, -1, &insert_statement, NULL) != SQLITE_OK ||
        sqlite3_prepare_v2(db, history_sql, -1, &history_statement, NULL) != SQLITE_OK) {
        fprintf(stderr, "SQLite-Fehler: %s\n", sqlite3_errmsg(db));
        sqlite3_finalize(select_existing);
        sqlite3_finalize(update_existing);
        sqlite3_finalize(insert_statement);
        sqlite3_finalize(history_statement);
        return 0;
    }

    for (size_t i = 0; i < entries->length; i++) {
        const Entry *entry = &entries->items[i];
        sqlite3_reset(select_existing);
        sqlite3_clear_bindings(select_existing);
        sqlite3_bind_text(select_existing, 1, entry->file_id, -1, SQLITE_TRANSIENT);

        int result = sqlite3_step(select_existing);
        if (result == SQLITE_ROW) {
            sqlite3_int64 old_size = sqlite3_column_type(select_existing, 0) == SQLITE_NULL
                ? 0 : sqlite3_column_int64(select_existing, 0);
            double old_mtime = sqlite3_column_type(select_existing, 1) == SQLITE_NULL
                ? 0.0 : sqlite3_column_double(select_existing, 1);
            const unsigned char *old_path_value = sqlite3_column_text(select_existing, 2);
            char *old_path = duplicate_string(old_path_value ? (const char *)old_path_value : "");

            const char *change_type;
            if (strcmp(old_path ? old_path : "", entry->relative_path) != 0) {
                change_type = "MOVED";
                stats->moved++;
            } else if (old_mtime != entry->mtime_timestamp || old_size != entry->size_bytes) {
                change_type = "MODIFIED";
                stats->modified++;
            } else {
                change_type = "UNCHANGED";
                stats->unchanged++;
            }

            sqlite3_reset(update_existing);
            sqlite3_clear_bindings(update_existing);
            sqlite3_bind_int64(update_existing, 1, entry->size_bytes);
            sqlite3_bind_int64(update_existing, 2, old_size);
            sqlite3_bind_int64(update_existing, 3, entry->size_bytes - old_size);
            sqlite3_bind_double(update_existing, 4, entry->mtime_timestamp);
            bind_text_or_null(update_existing, 5, entry->mtime_iso);
            sqlite3_bind_double(update_existing, 6, now);
            sqlite3_bind_text(update_existing, 7, change_type, -1, SQLITE_STATIC);
            if (strcmp(change_type, "MOVED") == 0) {
                bind_text_or_null(update_existing, 8, old_path);
                bind_text_or_null(update_existing, 9, old_path);
            } else {
                sqlite3_bind_null(update_existing, 8);
                sqlite3_bind_null(update_existing, 9);
            }
            sqlite3_bind_text(update_existing, 10, entry->file_id, -1, SQLITE_TRANSIENT);

            if (sqlite3_step(update_existing) != SQLITE_DONE) {
                fprintf(stderr, "SQLite-Fehler: %s\n", sqlite3_errmsg(db));
                free(old_path);
                goto failed;
            }

            if (strcmp(change_type, "MODIFIED") == 0 || strcmp(change_type, "MOVED") == 0) {
                sqlite3_reset(history_statement);
                sqlite3_clear_bindings(history_statement);
                sqlite3_bind_text(history_statement, 1, entry->file_id, -1, SQLITE_TRANSIENT);
                sqlite3_bind_double(history_statement, 2, now);
                sqlite3_bind_text(history_statement, 3, change_type, -1, SQLITE_STATIC);
                bind_text_or_null(history_statement, 4, old_path);
                sqlite3_bind_text(history_statement, 5, entry->relative_path, -1, SQLITE_TRANSIENT);
                sqlite3_bind_int64(history_statement, 6, old_size);
                sqlite3_bind_int64(history_statement, 7, entry->size_bytes);
                if (sqlite3_step(history_statement) != SQLITE_DONE) {
                    fprintf(stderr, "SQLite-Fehler: %s\n", sqlite3_errmsg(db));
                    free(old_path);
                    goto failed;
                }
            }
            free(old_path);
        } else if (result == SQLITE_DONE) {
            stats->new_count++;
            sqlite3_reset(insert_statement);
            sqlite3_clear_bindings(insert_statement);
            bind_entry(insert_statement, entry);
            sqlite3_bind_int64(insert_statement, 9, entry->size_bytes);
            sqlite3_bind_int64(insert_statement, 10, 0);
            sqlite3_bind_double(insert_statement, 11, entry->mtime_timestamp);
            bind_text_or_null(insert_statement, 12, entry->mtime_iso);
            sqlite3_bind_double(insert_statement, 13, now);
            sqlite3_bind_double(insert_statement, 14, now);
            sqlite3_bind_text(insert_statement, 15, "NEW", -1, SQLITE_STATIC);
            sqlite3_bind_null(insert_statement, 16);
            if (sqlite3_step(insert_statement) != SQLITE_DONE) {
                fprintf(stderr, "SQLite-Fehler: %s\n", sqlite3_errmsg(db));
                goto failed;
            }
        } else {
            fprintf(stderr, "SQLite-Fehler: %s\n", sqlite3_errmsg(db));
            goto failed;
        }
    }

    sqlite3_finalize(select_existing);
    sqlite3_finalize(update_existing);
    sqlite3_finalize(insert_statement);
    sqlite3_finalize(history_statement);

    const char *deleted_select_sql =
        "SELECT file_id FROM tree_entries_v2 "
        "WHERE change_type IS NULL OR last_seen_timestamp < ?";
    sqlite3_stmt *deleted_select = NULL;
    if (sqlite3_prepare_v2(db, deleted_select_sql, -1, &deleted_select, NULL) != SQLITE_OK) {
        fprintf(stderr, "SQLite-Fehler: %s\n", sqlite3_errmsg(db));
        return 0;
    }
    sqlite3_bind_double(deleted_select, 1, now - 3600.0);

    char **deleted_ids = NULL;
    size_t deleted_length = 0, deleted_capacity = 0;
    while (sqlite3_step(deleted_select) == SQLITE_ROW) {
        const unsigned char *id = sqlite3_column_text(deleted_select, 0);
        if (!id) continue;
        if (deleted_length == deleted_capacity) {
            size_t new_capacity = deleted_capacity ? deleted_capacity * 2 : 32;
            char **new_ids = realloc(deleted_ids, new_capacity * sizeof(*new_ids));
            if (!new_ids) break;
            deleted_ids = new_ids;
            deleted_capacity = new_capacity;
        }
        deleted_ids[deleted_length] = duplicate_string((const char *)id);
        if (deleted_ids[deleted_length]) deleted_length++;
    }
    sqlite3_finalize(deleted_select);

    sqlite3_stmt *mark_deleted = NULL;
    if (sqlite3_prepare_v2(db,
            "UPDATE tree_entries_v2 SET change_type = 'DELETED', "
            "updated_at = CURRENT_TIMESTAMP WHERE file_id = ?",
            -1, &mark_deleted, NULL) != SQLITE_OK) {
        fprintf(stderr, "SQLite-Fehler: %s\n", sqlite3_errmsg(db));
        for (size_t i = 0; i < deleted_length; i++) free(deleted_ids[i]);
        free(deleted_ids);
        return 0;
    }

    for (size_t i = 0; i < deleted_length; i++) {
        sqlite3_reset(mark_deleted);
        sqlite3_clear_bindings(mark_deleted);
        sqlite3_bind_text(mark_deleted, 1, deleted_ids[i], -1, SQLITE_TRANSIENT);
        sqlite3_step(mark_deleted);
        free(deleted_ids[i]);
    }
    stats->deleted = (int)deleted_length;
    free(deleted_ids);
    sqlite3_finalize(mark_deleted);

    if (!execute_sql("COMMIT")) return 0;
    return 1;

failed:
    sqlite3_finalize(select_existing);
    sqlite3_finalize(update_existing);
    sqlite3_finalize(insert_statement);
    sqlite3_finalize(history_statement);
    return 0;
}

static void write_json_string(FILE *file, const unsigned char *value) {
    fputc('"', file);
    if (value) {
        for (const unsigned char *p = value; *p; p++) {
            switch (*p) {
                case '"': fputs("\\\"", file); break;
                case '\\': fputs("\\\\", file); break;
                case '\b': fputs("\\b", file); break;
                case '\f': fputs("\\f", file); break;
                case '\n': fputs("\\n", file); break;
                case '\r': fputs("\\r", file); break;
                case '\t': fputs("\\t", file); break;
                default:
                    if (*p < 0x20) fprintf(file, "\\u%04x", *p);
                    else fputc(*p, file);
            }
        }
    }
    fputc('"', file);
}

static void write_json_value(FILE *file, sqlite3_stmt *statement, int column) {
    int type = sqlite3_column_type(statement, column);
    switch (type) {
        case SQLITE_NULL:
            fputs("null", file);
            break;
        case SQLITE_INTEGER:
            fprintf(file, "%" PRId64, (int64_t)sqlite3_column_int64(statement, column));
            break;
        case SQLITE_FLOAT:
            fprintf(file, "%.17g", sqlite3_column_double(statement, column));
            break;
        case SQLITE_TEXT:
            write_json_string(file, sqlite3_column_text(statement, column));
            break;
        case SQLITE_BLOB:
            write_json_string(file, sqlite3_column_text(statement, column));
            break;
        default:
            fputs("null", file);
            break;
    }
}

static char *export_changes(int since_hours) {
    if (!connect_database()) return NULL;

    double since = current_timestamp() - ((double)since_hours * 3600.0);
    const char *query =
        "SELECT * FROM tree_entries_v2 "
        "WHERE change_type IN ('NEW', 'MODIFIED', 'MOVED', 'DELETED') "
        "AND last_seen_timestamp > ? "
        "ORDER BY last_seen_timestamp DESC";

    sqlite3_stmt *statement = NULL;
    if (sqlite3_prepare_v2(db, query, -1, &statement, NULL) != SQLITE_OK) {
        fprintf(stderr, "SQLite-Fehler: %s\n", sqlite3_errmsg(db));
        return NULL;
    }
    sqlite3_bind_double(statement, 1, since);

    char filename[128];
    snprintf(filename, sizeof(filename), "tree_changes_last_%dh.json", since_hours);
    char *export_file = join_path(WORKSPACE, filename);
    if (!export_file) {
        sqlite3_finalize(statement);
        return NULL;
    }

    FILE *file = fopen(export_file, "w");
    if (!file) {
        fprintf(stderr, "Datei konnte nicht geschrieben werden: %s\n", export_file);
        sqlite3_finalize(statement);
        free(export_file);
        return NULL;
    }

    fputs("[", file);
    int count = 0;
    int result;
    while ((result = sqlite3_step(statement)) == SQLITE_ROW) {
        if (count > 0) fputs(",", file);
        fputs("\n  {", file);
        int columns = sqlite3_column_count(statement);
        for (int column = 0; column < columns; column++) {
            if (column > 0) fputc(',', file);
            fputs("\n    ", file);
            write_json_string(file, (const unsigned char *)sqlite3_column_name(statement, column));
            fputs(": ", file);
            write_json_value(file, statement, column);
        }
        if (columns > 0) fputs("\n  ", file);
        fputc('}', file);
        count++;
    }
    if (result != SQLITE_DONE) {
        fprintf(stderr, "SQLite-Fehler: %s\n", sqlite3_errmsg(db));
    }
    if (count > 0) fputc('\n', file);
    fputs("]\n", file);

    fclose(file);
    sqlite3_finalize(statement);

    printf("✅ Änderungen exportiert: %s (%d Einträge)\n", export_file, count);
    return export_file;
}

static void free_entries(EntryList *entries) {
    for (size_t i = 0; i < entries->length; i++) {
        free(entries->items[i].file_id);
        free(entries->items[i].root_path);
        free(entries->items[i].relative_path);
        free(entries->items[i].name);
        free(entries->items[i].type);
        free(entries->items[i].parent_path);
        free(entries->items[i].mtime_iso);
    }
    free(entries->items);
}

int main(void) {
    printf("============================================================\n");
    printf("TREE INDEXER v2 - Erweitertes Tracking\n");
    printf("============================================================\n");

    if (!init_schema_v2()) {
        if (db) sqlite3_close(db);
        return 1;
    }

    printf("\n--- Scanning Workspace ---\n");
    EntryList entries = {0};
    scan_directory_recursive(WORKSPACE, "", 0, &entries);
    printf("Gefunden: %zu Einträge\n", entries.length);

    printf("\n--- Aktualisiere Datenbank ---\n");
    Stats stats;
    if (!execute_sql("BEGIN") || !update_database(&entries, &stats)) {
        execute_sql("ROLLBACK");
        free_entries(&entries);
        if (db) sqlite3_close(db);
        return 1;
    }

    printf("Statistiken:\n");
    printf("  NEU:        %d\n", stats.new_count);
    printf("  MODIFIED:   %d\n", stats.modified);
    printf("  MOVED:      %d\n", stats.moved);
    printf("  UNCHANGED:  %d\n", stats.unchanged);
    printf("  DELETED:    %d\n", stats.deleted);

    printf("\n--- Exportiere Änderungen (24h) ---\n");
    char *export_file = export_changes(24);
    free(export_file);

    printf("\n============================================================\n");
    printf("TREE INDEXING ABGESCHLOSSEN\n");
    printf("============================================================\n");

    free_entries(&entries);
    if (db) sqlite3_close(db);
    return 0;
}
