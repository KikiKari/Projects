// abstraction-provenance: {"artifact_sha256": "cd991153dae0f3158a030cd7bbf5460c8ab3d1193d72e98aa3be51826a78574b", "source_sha256": "b3927e58f98ddf4adc441f19026148878d720c096648cfaa83a51fcf8872356a", "target_language": "c"}
// tree_indexer_v2.py — portiert nach c
// Quelle: python, OpenClaw@gateway1:scripts/tree_indexer_v2.py
// Erzeugt: 2026-12-19 durch ABSTRACTIONS_MANAGER.py

#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <dirent.h>
#include <sys/stat.h>
#include <sys/types.h>
#include <time.h>
#include <unistd.h>
#include <sqlite3.h>
#include <errno.h>
#include <limits.h>
#include <md5.h>

#define MAX_PATH_LEN 4096
#define MAX_DEPTH 8

typedef struct {
    char file_id[17];
    char root_path[MAX_PATH_LEN];
    char relative_path[MAX_PATH_LEN];
    char name[256];
    char type[16]; // "file", "directory", "symlink"
    int depth;
    char parent_path[MAX_PATH_LEN];
    long long size_bytes;
    long long previous_size_bytes;
    long long size_change_bytes;
    double mtime_timestamp;
    char mtime_iso[64];
    double first_seen_timestamp;
    double last_seen_timestamp;
    char change_type[16]; // "NEW", "MODIFIED", "MOVED", "RENAMED", "UNCHANGED", "DELETED"
    char original_name[256];
    char original_path[MAX_PATH_LEN];
    char previous_path[MAX_PATH_LEN];
    char content_hash[33]; // MD5 hex string
    time_t created_at;
    time_t updated_at;
} TreeEntry;

typedef struct {
    int new_count;
    int modified_count;
    int moved_count;
    int unchanged_count;
    int deleted_count;
} Stats;

static char workspace_path[MAX_PATH_LEN] = "/home/openclaw/.openclaw/workspace";
static char db_path[MAX_PATH_LEN];

// Hilfsfunktion: Pfad zusammenfügen
static void join_path(char *dest, const char *a, const char *b) {
    snprintf(dest, MAX_PATH_LEN, "%s/%s", a, b);
    // Entferne doppelte Schrägstriche
    char *p = dest;
    while ((p = strstr(p, "//")) != NULL) {
        memmove(p, p + 1, strlen(p));
    }
}

// Hilfsfunktion: MD5-Hash aus String generieren (16 Zeichen)
static void generate_file_id(const char *path, char *out) {
    struct MD5Context ctx;
    unsigned char digest[16];
    MD5Init(&ctx);
    MD5Update(&ctx, (unsigned char *)path, strlen(path));
    MD5Final(digest, &ctx);
    
    for (int i = 0; i < 8; i++) {
        sprintf(out + i * 2, "%02x", digest[i]);
    }
    out[16] = '\0';
}

// Hilfsfunktion: ISO-Format aus Timestamp
static void timestamp_to_iso(double timestamp, char *out, size_t size) {
    time_t t = (time_t)timestamp;
    struct tm *tm_info = localtime(&t);
    strftime(out, size, "%Y-%m-%dT%H:%M:%S", tm_info);
}

// Hilfsfunktion: Aktuellen Timestamp als double
static double current_timestamp() {
    struct timeval tv;
    gettimeofday(&tv, NULL);
    return (double)tv.tv_sec + (double)tv.tv_usec / 1000000.0;
}

// Hilfsfunktion: Datei-Metadaten extrahieren
static void get_file_metadata(const char *full_path, long long *size, double *mtime, char *mtime_iso) {
    struct stat st;
    if (stat(full_path, &st) == 0) {
        *size = st.st_size;
        *mtime = (double)st.st_mtime;
        timestamp_to_iso(*mtime, mtime_iso, 64);
    } else {
        *size = 0;
        *mtime = 0;
        mtime_iso[0] = '\0';
    }
}

// Hilfsfunktion: Prüfen, ob ein Pfad ein Symlink ist
static int is_symlink(const char *path) {
    struct stat st;
    if (lstat(path, &st) == 0) {
        return S_ISLNK(st.st_mode);
    }
    return 0;
}

// Hilfsfunktion: Rekursives Scannen
static int scan_directory_recursive(const char *root_path, const char *current_path, int depth, TreeEntry **entries, int *count, int *capacity) {
    if (depth > MAX_DEPTH) return 0;
    
    DIR *dir = opendir(current_path);
    if (!dir) return 0;
    
    struct dirent *entry;
    while ((entry = readdir(dir)) != NULL) {
        if (strcmp(entry->d_name, ".") == 0 || strcmp(entry->d_name, "..") == 0) continue;
        
        char full_path[MAX_PATH_LEN];
        char rel_path[MAX_PATH_LEN];
        
        if (strcmp(current_path, root_path) == 0) {
            snprintf(full_path, MAX_PATH_LEN, "%s/%s", root_path, entry->d_name);
            snprintf(rel_path, MAX_PATH_LEN, "%s", entry->d_name);
        } else {
            snprintf(full_path, MAX_PATH_LEN, "%s/%s", current_path, entry->d_name);
            snprintf(rel_path, MAX_PATH_LEN, "%s/%s", current_path + strlen(root_path) + 1, entry->d_name);
        }
        
        // Prüfen, ob Symlink
        int is_symlink_flag = is_symlink(full_path);
        
        // Typ bestimmen
        char type[16];
        struct stat st;
        if (is_symlink_flag) {
            strncpy(type, "symlink", sizeof(type));
        } else if (stat(full_path, &st) == 0 && S_ISDIR(st.st_mode)) {
            strncpy(type, "directory", sizeof(type));
        } else {
            strncpy(type, "file", sizeof(type));
        }
        
        // Elternpfad bestimmen
        char parent_path[MAX_PATH_LEN];
        char *last_slash = strrchr(rel_path, '/');
        if (last_slash) {
            *last_slash = '\0';
            strncpy(parent_path, rel_path, sizeof(parent_path));
            *last_slash = '/';
        } else {
            parent_path[0] = '\0';
        }
        
        // Eintrag anlegen
        if (*count >= *capacity) {
            *capacity *= 2;
            *entries = realloc(*entries, *capacity * sizeof(TreeEntry));
        }
        
        TreeEntry *e = &(*entries)[*count];
        memset(e, 0, sizeof(TreeEntry));
        
        generate_file_id(rel_path, e->file_id);
        strncpy(e->root_path, root_path, sizeof(e->root_path) - 1);
        strncpy(e->relative_path, rel_path, sizeof(e->relative_path) - 1);
        strncpy(e->name, entry->d_name, sizeof(e->name) - 1);
        strncpy(e->type, type, sizeof(e->type) - 1);
        e->depth = depth;
        strncpy(e->parent_path, parent_path, sizeof(e->parent_path) - 1);
        
        get_file_metadata(full_path, &e->size_bytes, &e->mtime_timestamp, e->mtime_iso);
        
        (*count)++;
        
        // Rekursion für Verzeichnisse
        if (strcmp(type, "directory") == 0) {
            scan_directory_recursive(root_path, full_path, depth + 1, entries, count, capacity);
        }
    }
    
    closedir(dir);
    return 0;
}

// Hilfsfunktion: Verzeichnis detailliert scannen
static TreeEntry *scan_directory_detailed(const char *root_path, int *count) {
    TreeEntry *entries = malloc(1024 * sizeof(TreeEntry));
    *count = 0;
    int capacity = 1024;
    
    scan_directory_recursive(root_path, root_path, 0, &entries, count, &capacity);
    
    return entries;
}

// Hilfsfunktion: Datenbank verbinden
static sqlite3 *connect_db(const char *path) {
    sqlite3 *db = NULL;
    int rc = sqlite3_open(path, &db);
    if (rc != SQLITE_OK) {
        fprintf(stderr, "Fehler beim Öffnen der Datenbank: %s\n", sqlite3_errmsg(db));
        return NULL;
    }
    return db;
}

// Hilfsfunktion: Schema initialisieren
static int init_schema_v2(sqlite3 *db) {
    const char *sql_entries = 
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
        "change_type TEXT CHECK(change_type IN ('NEW', 'MODIFIED', 'MOVED', 'RENAMED', 'UNCHANGED', 'DELETED')),"
        "original_name TEXT,"
        "original_path TEXT,"
        "previous_path TEXT,"
        "content_hash TEXT,"
        "created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,"
        "updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP"
        ");";
    
    const char *sql_history = 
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
        ");";
    
    const char *idx_file_id = "CREATE INDEX IF NOT EXISTS idx_file_id ON tree_entries_v2(file_id);";
    const char *idx_path = "CREATE INDEX IF NOT EXISTS idx_path ON tree_entries_v2(relative_path);";
    const char *idx_mtime = "CREATE INDEX IF NOT EXISTS idx_mtime ON tree_entries_v2(mtime_timestamp);";
    const char *idx_change = "CREATE INDEX IF NOT EXISTS idx_change_type ON tree_entries_v2(change_type);";
    
    char *err_msg = NULL;
    int rc;
    
    rc = sqlite3_exec(db, sql_entries, NULL, NULL, &err_msg);
    if (rc != SQLITE_OK) {
        fprintf(stderr, "Fehler beim Erstellen der Tabelle tree_entries_v2: %s\n", err_msg);
        sqlite3_free(err_msg);
        return -1;
    }
    
    rc = sqlite3_exec(db, sql_history, NULL, NULL, &err_msg);
    if (rc != SQLITE_OK) {
        fprintf(stderr, "Fehler beim Erstellen der Tabelle file_history: %s\n", err_msg);
        sqlite3_free(err_msg);
        return -1;
    }
    
    rc = sqlite3_exec(db, idx_file_id, NULL, NULL, &err_msg);
    if (rc != SQLITE_OK) {
        fprintf(stderr, "Fehler beim Erstellen des Index idx_file_id: %s\n", err_msg);
        sqlite3_free(err_msg);
        return -1;
    }
    
    rc = sqlite3_exec(db, idx_path, NULL, NULL, &err_msg);
    if (rc != SQLITE_OK) {
        fprintf(stderr, "Fehler beim Erstellen des Index idx_path: %s\n", err_msg);
        sqlite3_free(err_msg);
        return -1;
    }
    
    rc = sqlite3_exec(db, idx_mtime, NULL, NULL, &err_msg);
    if (rc != SQLITE_OK) {
        fprintf(stderr, "Fehler beim Erstellen des Index idx_mtime: %s\n", err_msg);
        sqlite3_free(err_msg);
        return -1;
    }
    
    rc = sqlite3_exec(db, idx_change, NULL, NULL, &err_msg);
    if (rc != SQLITE_OK) {
        fprintf(stderr, "Fehler beim Erstellen des Index idx_change_type: %s\n", err_msg);
        sqlite3_free(err_msg);
        return -1;
    }
    
    printf("✅ tree.db Schema v2 erstellt/aktualisiert\n");
    return 0;
}

// Hilfsfunktion: Eintrag in DB einfügen oder aktualisieren
static int update_database(sqlite3 *db, TreeEntry *entries, int count, Stats *stats) {
    double now = current_timestamp();
    char now_iso[64];
    timestamp_to_iso(now, now_iso, sizeof(now_iso));
    
    // Alle Einträge als "potentiell gelöscht" markieren
    char *err_msg = NULL;
    int rc = sqlite3_exec(db, "UPDATE tree_entries_v2 SET change_type = NULL", NULL, NULL, &err_msg);
    if (rc != SQLITE_OK) {
        fprintf(stderr, "Fehler beim Setzen aller change_type auf NULL: %s\n", err_msg);
        sqlite3_free(err_msg);
        return -1;
    }
    
    // Prepare Statements
    sqlite3_stmt *stmt_select = NULL;
    sqlite3_stmt *stmt_update = NULL;
    sqlite3_stmt *stmt_insert = NULL;
    sqlite3_stmt *stmt_history = NULL;
    sqlite3_stmt *stmt_mark_deleted = NULL;
    
    const char *sql_select = "SELECT * FROM tree_entries_v2 WHERE file_id = ?";
    const char *sql_update = 
        "UPDATE tree_entries_v2 SET "
        "size_bytes = ?, "
        "previous_size_bytes = ?, "
        "size_change_bytes = ?, "
        "mtime_timestamp = ?, "
        "mtime_iso = ?, "
        "last_seen_timestamp = ?, "
        "change_type = ?, "
        "previous_path = ?, "
        "original_path = COALESCE(original_path, ?), "
        "updated_at = CURRENT_TIMESTAMP "
        "WHERE file_id = ?";
    
    const char *sql_insert = 
        "INSERT INTO tree_entries_v2 "
        "(file_id, root_path, relative_path, name, type, depth, parent_path, "
        "size_bytes, previous_size_bytes, size_change_bytes, "
        "mtime_timestamp, mtime_iso, first_seen_timestamp, last_seen_timestamp, "
        "change_type, content_hash) "
        "VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)";
    
    const char *sql_history = 
        "INSERT INTO file_history "
        "(file_id, timestamp, change_type, old_path, new_path, old_size, new_size) "
        "VALUES (?, ?, ?, ?, ?, ?, ?)";
    
    const char *sql_mark_deleted = 
        "UPDATE tree_entries_v2 SET change_type = 'DELETED', updated_at = CURRENT_TIMESTAMP WHERE file_id = ?";
    
    rc = sqlite3_prepare_v2(db, sql_select, -1, &stmt_select, NULL);
    if (rc != SQLITE_OK) {
        fprintf(stderr, "Fehler beim Vorbereiten des SELECT-Statements: %s\n", sqlite3_errmsg(db));
        return -1;
    }
    
    rc = sqlite3_prepare_v2(db, sql_update, -1, &stmt_update, NULL);
    if (rc != SQLITE_OK) {
        fprintf(stderr, "Fehler beim Vorbereiten des UPDATE-Statements: %s\n", sqlite3_errmsg(db));
        sqlite3_finalize(stmt_select);
        return -1;
    }
    
    rc = sqlite3_prepare_v2(db, sql_insert, -1, &stmt_insert, NULL);
    if (rc != SQLITE_OK) {
        fprintf(stderr, "Fehler beim Vorbereiten des INSERT-Statements: %s\n", sqlite3_errmsg(db));
        sqlite3_finalize(stmt_select);
        sqlite3_finalize(stmt_update);
        return -1;
    }
    
    rc = sqlite3_prepare_v2(db, sql_history, -1, &stmt_history, NULL);
    if (rc != SQLITE_OK) {
        fprintf(stderr, "Fehler beim Vorbereiten des HISTORY-Statements: %s\n", sqlite3_errmsg(db));
        sqlite3_finalize(stmt_select);
        sqlite3_finalize(stmt_update);
        sqlite3_finalize(stmt_insert);
        return -1;
    }
    
    rc = sqlite3_prepare_v2(db, sql_mark_deleted, -1, &stmt_mark_deleted, NULL);
    if (rc != SQLITE_OK) {
        fprintf(stderr, "Fehler beim Vorbereiten des DELETE-Statements: %s\n", sqlite3_errmsg(db));
        sqlite3_finalize(stmt_select);
        sqlite3_finalize(stmt_update);
        sqlite3_finalize(stmt_insert);
        sqlite3_finalize(stmt_history);
        return -1;
    }
    
    // Stats initialisieren
    memset(stats, 0, sizeof(Stats));
    
    for (int i = 0; i < count; i++) {
        TreeEntry *e = &entries[i];
        
        // SELECT ausführen
        sqlite3_reset(stmt_select);
        sqlite3_clear_bindings(stmt_select);
        sqlite3_bind_text(stmt_select, 1, e->file_id, -1, SQLITE_STATIC);
        
        int step = sqlite3_step(stmt_select);
        if (step == SQLITE_ROW) {
            // Eintrag existiert bereits
            const char *old_path = (const char *)sqlite3_column_text(stmt_select, 3);
            double old_mtime = sqlite3_column_double(stmt_select, 10);
            long long old_size = sqlite3_column_int64(stmt_select, 8);
            
            long long size_change = e->size_bytes - old_size;
            const char *change_type = NULL;
            
            if (strcmp(old_path, e->relative_path) != 0) {
                change_type = "MOVED";
                stats->moved_count++;
            } else if (old_mtime != e->mtime_timestamp || old_size != e->size_bytes) {
                change_type = "MODIFIED";
                stats->modified_count++;
            } else {
                change_type = "UNCHANGED";
                stats->unchanged_count++;
            }
            
            // UPDATE ausführen
            sqlite3_reset(stmt_update);
            sqlite3_clear_bindings(stmt_update);
            sqlite3_bind_int64(stmt_update, 1, e->size_bytes);
            sqlite3_bind_int64(stmt_update, 2, old_size);
            sqlite3_bind_int64(stmt_update, 3, size_change);
            sqlite3_bind_double(stmt_update, 4, e->mtime_timestamp);
            sqlite3_bind_text(stmt_update, 5, e->mtime_iso, -1, SQLITE_STATIC);
            sqlite3_bind_double(stmt_update, 6, now);
            sqlite3_bind_text(stmt_update, 7, change_type, -1, SQLITE_STATIC);
            sqlite3_bind_text(stmt_update, 8, strcmp(change_type, "MOVED") == 0 ? old_path : NULL, -1, SQLITE_STATIC);
            sqlite3_bind_text(stmt_update, 9, strcmp(change_type, "MOVED") == 0 ? old_path : NULL, -1, SQLITE_STATIC);
            sqlite3_bind_text(stmt_update, 10, e->file_id, -1, SQLITE_STATIC);
            
            sqlite3_step(stmt_update);
            
            // Historie loggen
            if (strcmp(change_type, "MODIFIED") == 0 || strcmp(change_type, "MOVED") == 0) {
                sqlite3_reset(stmt_history);
                sqlite3_clear_bindings(stmt_history);
                sqlite3_bind_text(stmt_history, 1, e->file_id, -1, SQLITE_STATIC);
                sqlite3_bind_double(stmt_history, 2, now);
                sqlite3_bind_text(stmt_history, 3, change_type, -1, SQLITE_STATIC);
                sqlite3_bind_text(stmt_history, 4, old_path, -1, SQLITE_STATIC);
                sqlite3_bind_text(stmt_history, 5, e->relative_path, -1, SQLITE_STATIC);
                sqlite3_bind_int64(stmt_history, 6, old_size);
                sqlite3_bind_int64(stmt_history, 7, e->size_bytes);
                
                sqlite3_step(stmt_history);
            }
        } else {
            // Neue Datei
            stats->new_count++;
            
            sqlite3_reset(stmt_insert);
            sqlite3_clear_bindings(stmt_insert);
            sqlite3_bind_text(stmt_insert, 1, e->file_id, -1, SQLITE_STATIC);
            sqlite3_bind_text(stmt_insert, 2, e->root_path, -1, SQLITE_STATIC);
            sqlite3_bind_text(stmt_insert, 3, e->relative_path, -1, SQLITE_STATIC);
            sqlite3_bind_text(stmt_insert, 4, e->name, -1, SQLITE_STATIC);
            sqlite3_bind_text(stmt_insert, 5, e->type, -1, SQLITE_STATIC);
            sqlite3_bind_int(stmt_insert, 6, e->depth);
            sqlite3_bind_text(stmt_insert, 7, e->parent_path, -1, SQLITE_STATIC);
            sqlite3_bind_int64(stmt_insert, 8, e->size_bytes);
            sqlite3_bind_int64(stmt_insert, 9, e->size_bytes);
            sqlite3_bind_int64(stmt_insert, 10, 0);
            sqlite3_bind_double(stmt_insert, 11, e->mtime_timestamp);
            sqlite3_bind_text(stmt_insert, 12, e->mtime_iso, -1, SQLITE_STATIC);
            sqlite3_bind_double(stmt_insert, 13, now);
            sqlite3_bind_double(stmt_insert, 14, now);
            sqlite3_bind_text(stmt_insert, 15, "NEW", -1, SQLITE_STATIC);
            sqlite3_bind_text(stmt_insert, 16, NULL, -1, SQLITE_STATIC);
            
            sqlite3_step(stmt_insert);
        }
    }
    
    // Markiere nicht aktualisierte Einträge als DELETED
    double cutoff = now - 3600.0;
    char sql_mark_deleted_stmt[512];
    snprintf(sql_mark_deleted_stmt, sizeof(sql_mark_deleted_stmt),
        "SELECT file_id FROM tree_entries_v2 WHERE change_type IS NULL OR last_seen_timestamp < %f", cutoff);
    
    sqlite3_stmt *stmt_mark = NULL;
    rc = sqlite3_prepare_v2(db, sql_mark_deleted_stmt, -1, &stmt_mark, NULL);
    if (rc == SQLITE_OK) {
        while (sqlite3_step(stmt_mark) == SQLITE_ROW) {
            const char *file_id = (const char *)sqlite3_column_text(stmt_mark, 0);
            
            sqlite3_reset(stmt_mark_deleted);
            sqlite3_clear_bindings(stmt_mark_deleted);
            sqlite3_bind_text(stmt_mark_deleted, 1, file_id, -1, SQLITE_STATIC);
            sqlite3_step(stmt_mark_deleted);
            
            stats->deleted_count++;
        }
        sqlite3_finalize(stmt_mark);
    }
    
    // Statements aufräumen
    sqlite3_finalize(stmt_select);
    sqlite3_finalize(stmt_update);
    sqlite3_finalize(stmt_insert);
    sqlite3_finalize(stmt_history);
    sqlite3_finalize(stmt_mark_deleted);
    
    return 0;
}

// Hilfsfunktion: Änderungen exportieren
static int export_changes(sqlite3 *db, int since_hours) {
    double since = current_timestamp() - (since_hours * 3600.0);
    
    char sql[1024];
    snprintf(sql, sizeof(sql),
        "SELECT * FROM tree_entries_v2 "
        "WHERE change_type IN ('NEW', 'MODIFIED', 'MOVED', 'DELETED') "
        "AND last_seen_timestamp > %f "
        "ORDER BY last_seen_timestamp DESC", since);
    
    sqlite3_stmt *stmt = NULL;
    int rc = sqlite3_prepare_v2(db, sql, -1, &stmt, NULL);
    if (rc != SQLITE_OK) {
        fprintf(stderr, "Fehler beim Vorbereiten des Export-Statements: %s\n", sqlite3_errmsg(db));
        return -1;
    }
    
    // Export-Datei öffnen
    char export_path[MAX_PATH_LEN];
    snprintf(export_path, sizeof(export_path), "%s/tree_changes_last_%dh.json", workspace_path, since_hours);
    FILE *fp = fopen(export_path, "w");
    if (!fp) {
        fprintf(stderr, "Fehler beim Öffnen der Export-Datei: %s\n", strerror(errno));
        sqlite3_finalize(stmt);
        return -1;
    }
    
    fprintf(fp, "[\n");
    int first = 1;
    while (sqlite3_step(stmt) == SQLITE_ROW) {
        if (!first) fprintf(fp, ",\n");
        first = 0;
        
        fprintf(fp, "  {\n");
        fprintf(fp, "    \"file_id\": \"%s\",\n", sqlite3_column_text(stmt, 1));
        fprintf(fp, "    \"root_path\": \"%s\",\n", sqlite3_column_text(stmt, 2));
        fprintf(fp, "    \"relative_path\": \"%s\",\n", sqlite3_column_text(stmt, 3));
        fprintf(fp, "    \"name\": \"%s\",\n", sqlite3_column_text(stmt, 4));
        fprintf(fp, "    \"type\": \"%s\",\n", sqlite3_column_text(stmt, 5));
        fprintf(fp, "    \"depth\": %d,\n", sqlite3_column_int(stmt, 6));
        fprintf(fp, "    \"parent_path\": \"%s\",\n", sqlite3_column_text(stmt, 7));
        fprintf(fp, "    \"size_bytes\": %lld,\n", sqlite3_column_int64(stmt, 8));
        fprintf(fp, "    \"previous_size_bytes\": %lld,\n", sqlite3_column_int64(stmt, 9));
        fprintf(fp, "    \"size_change_bytes\": %lld,\n", sqlite3_column_int64(stmt, 10));
        fprintf(fp, "    \"mtime_timestamp\": %f,\n", sqlite3_column_double(stmt, 11));
        fprintf(fp, "    \"mtime_iso\": \"%s\",\n", sqlite3_column_text(stmt, 12));
        fprintf(fp, "    \"first_seen_timestamp\": %f,\n", sqlite3_column_double(stmt, 13));
        fprintf(fp, "    \"last_seen_timestamp\": %f,\n", sqlite3_column_double(stmt, 14));
        fprintf(fp, "    \"change_type\": \"%s\",\n", sqlite3_column_text(stmt, 15));
        fprintf(fp, "    \"original_name\": \"%s\",\n", sqlite3_column_text(stmt, 16) ? sqlite3_column_text(stmt, 16) : "");
        fprintf(fp, "    \"original_path\": \"%s\",\n", sqlite3_column_text(stmt, 17) ? sqlite3_column_text(stmt, 17) : "");
        fprintf(fp, "    \"previous_path\": \"%s\",\n", sqlite3_column_text(stmt, 18) ? sqlite3_column_text(stmt, 18) : "");
        fprintf(fp, "    \"content_hash\": \"%s\",\n", sqlite3_column_text(stmt, 19) ? sqlite3_column_text(stmt, 19) : "");
        fprintf(fp, "    \"created_at\": \"%s\",\n", sqlite3_column_text(stmt, 20) ? sqlite3_column_text(stmt, 20) : "");
        fprintf(fp, "    \"updated_at\": \"%s\"\n", sqlite3_column_text(stmt, 21) ? sqlite3_column_text(stmt, 21) : "");
        fprintf(fp, "  }");
    }
    fprintf(fp, "\n]\n");
    
    fclose(fp);
    sqlite3_finalize(stmt);
    
    printf("✅ Änderungen exportiert: %s\n", export_path);
    return 0;
}

int main() {
    printf("============================================================\n");
    printf("TREE INDEXER v2 - Erweitertes Tracking\n");
    printf("============================================================\n");
    
    // DB-Pfad setzen
    snprintf(db_path, sizeof(db_path), "%s/db/tree.db", workspace_path);
    
    // Verzeichnisstruktur sicherstellen
    mkdir(workspace_path, 0755);
    char db_dir[MAX_PATH_LEN];
    snprintf(db_dir, sizeof(db_dir), "%s/db", workspace_path);
    mkdir(db_dir, 0755);
    
    // Datenbank verbinden
    sqlite3 *db = connect_db(db_path);
    if (!db) {
        fprintf(stderr, "Fehler beim Verbinden mit der Datenbank.\n");
        return 1;
    }
    
    // Schema initialisieren
    if (init_schema_v2(db) != 0) {
        fprintf(stderr, "Fehler beim Initialisieren des Schemas.\n");
        sqlite3_close(db);
        return 1;
    }
    
    printf("\n--- Scanning Workspace ---\n");
    int count = 0;
    TreeEntry *entries = scan_directory_detailed("/home/openclaw/.openclaw/workspace/", &count);
    printf("Gefunden: %d Einträge\n", count);
    
    printf("\n--- Aktualisiere Datenbank ---\n");
    Stats stats;
    if (update_database(db, entries, count, &stats) != 0) {
        fprintf(stderr, "Fehler beim Aktualisieren der Datenbank.\n");
        free(entries);
        sqlite3_close(db);
        return 1;
    }
    
    printf("Statistiken:\n");
    printf("  NEU:        %d\n", stats.new_count);
    printf("  MODIFIED:   %d\n", stats.modified_count);
    printf("  MOVED:      %d\n", stats.moved_count);
    printf("  UNCHANGED:  %d\n", stats.unchanged_count);
    printf("  DELETED:    %d\n", stats.deleted_count);
    
    printf("\n--- Exportiere Änderungen (24h) ---\n");
    export_changes(db, 24);
    
    printf("\n============================================================\n");
    printf("TREE INDEXING ABGESCHLOSSEN\n");
    printf("============================================================\n");
    
    free(entries);
    sqlite3_close(db);
    return 0;
}
