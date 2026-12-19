// abstraction-provenance: {"artifact_sha256": "215a8796944d7785132b21f7fb8cdd19b42bf2ea1c1773ddde84b0291945e6f2", "source_sha256": "4dd897ff55d288e03d461490f231062fb264a48b353a80dc6b886e87fd068811", "target_language": "c"}
// tree_fallback.py — portiert nach c
// Quelle: python, OpenClaw@gateway2:db-maintainer/scripts/tree_fallback.py
// Erzeugt: 2026-12-19 durch ABSTRACTIONS_MANAGER.py

#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <dirent.h>
#include <sys/stat.h>
#include <time.h>
#include <errno.h>
#include <unistd.h>

#define WORKSPACE "/workspace"
#define DEPTH 6
#define MAX_PATH_LEN 4096
#define MAX_LINE_LEN 1024
#define MAX_ENTRIES 10000
#define MAX_LINES 100000

static const char *SKIP_DIRS[] = {".git", "node_modules", "__pycache__", "venv", ".cache", ".npm", ".local"};
static const int SKIP_COUNT = sizeof(SKIP_DIRS) / sizeof(SKIP_DIRS[0]);

static char out_path[MAX_PATH_LEN];
static char workspace_path[MAX_PATH_LEN];

// Struktur fuer Eintraege
typedef struct {
    char name[1024];
    int is_dir;
    int is_symlink;
} Entry;

// Globale Variablen fuer die Rekursion
static char **lines;
static int line_count = 0;

// Hilfsfunktion: Prueft, ob ein Verzeichnisname in SKIP ist
static int is_skip_dir(const char *name) {
    for (int i = 0; i < SKIP_COUNT; i++) {
        if (strcmp(name, SKIP_DIRS[i]) == 0) {
            return 1;
        }
    }
    return 0;
}

// Hilfsfunktion: Vergleichsfunktion fuer qsort
static int compare_entries(const void *a, const void *b) {
    const Entry *ea = (const Entry *)a;
    const Entry *eb = (const Entry *)b;
    
    // Zuerst nach Typ (Verzeichnisse vor Files), dann nach Name
    if (ea->is_dir != eb->is_dir) {
        return eb->is_dir - ea->is_dir;
    }
    return strcmp(ea->name, eb->name);
}

// Hilfsfunktion: Eintraege eines Verzeichnisses holen
static int get_entries(const char *path, Entry *entries, int max_entries) {
    DIR *dir = opendir(path);
    if (!dir) {
        return 0;
    }
    
    int count = 0;
    struct dirent *entry;
    while ((entry = readdir(dir)) != NULL && count < max_entries) {
        if (strcmp(entry->d_name, ".") == 0 || strcmp(entry->d_name, "..") == 0) {
            continue;
        }
        if (is_skip_dir(entry->d_name)) {
            continue;
        }
        
        strncpy(entries[count].name, entry->d_name, sizeof(entries[count].name) - 1);
        entries[count].name[sizeof(entries[count].name) - 1] = '\0';
        
        // Pruefen, ob es ein Verzeichnis oder Symlink ist
        char full_path[MAX_PATH_LEN];
        snprintf(full_path, sizeof(full_path), "%s/%s", path, entry->d_name);
        
        struct stat st;
        if (lstat(full_path, &st) == 0) {
            entries[count].is_dir = S_ISDIR(st.st_mode);
            entries[count].is_symlink = S_ISLNK(st.st_mode);
        } else {
            entries[count].is_dir = 0;
            entries[count].is_symlink = 0;
        }
        
        count++;
    }
    closedir(dir);
    
    // Sortieren
    qsort(entries, count, sizeof(Entry), compare_entries);
    
    return count;
}

// Rekursive Funktion zum Erzeugen der Baumstruktur
static void walk(const char *path, const char *prefix, int depth) {
    if (depth >= DEPTH) {
        return;
    }
    
    Entry entries[MAX_ENTRIES];
    int entry_count = get_entries(path, entries, MAX_ENTRIES);
    if (entry_count == 0) {
        return;
    }
    
    for (int i = 0; i < entry_count; i++) {
        Entry *e = &entries[i];
        int last = (i == entry_count - 1);
        const char *connector = last ? "└── " : "├── ";
        const char *suffix = e->is_dir ? "/" : "";
        
        // Zeile erzeugen
        char line[MAX_LINE_LEN];
        snprintf(line, sizeof(line), "%s%s%s%s", prefix, connector, e->name, suffix);
        
        if (line_count < MAX_LINES) {
            lines[line_count] = strdup(line);
            line_count++;
        }
        
        // Rekursion fuer Verzeichnisse (keine Symlinks)
        if (e->is_dir && !e->is_symlink) {
            char new_path[MAX_PATH_LEN];
            snprintf(new_path, sizeof(new_path), "%s/%s", path, e->name);
            
            char extension[16];
            snprintf(extension, sizeof(extension), "%s", last ? "    " : "│   ");
            
            walk(new_path, strcat(strdup(prefix), extension), depth + 1);
        }
    }
}

// Hilfsfunktion fuer Zeitformatierung
static void get_iso_timestamp(char *buffer, size_t size) {
    time_t now = time(NULL);
    struct tm *tm_info = localtime(&now);
    strftime(buffer, size, "%Y-%m-%dT%H:%M:%S", tm_info);
}

int main() {
    // Pfade initialisieren
    strncpy(workspace_path, WORKSPACE, sizeof(workspace_path) - 1);
    workspace_path[sizeof(workspace_path) - 1] = '\0';
    
    snprintf(out_path, sizeof(out_path), "%s/important/openclaw-tree.txt", WORKSPACE);
    
    // Zeilenarray initialisieren
    lines = malloc(MAX_LINES * sizeof(char *));
    if (!lines) {
        fprintf(stderr, "Fehler: Speicher allocation fehlgeschlagen\n");
        return 1;
    }
    
    // Erste Zeile: Workspace-Pfad
    lines[line_count] = strdup(workspace_path);
    line_count++;
    
    // Baum erzeugen
    walk(workspace_path, "", 0);
    
    // Header erzeugen
    char timestamp[64];
    get_iso_timestamp(timestamp, sizeof(timestamp));
    
    char header[1024];
    snprintf(header, sizeof(header),
        "# OpenClaw Workspace Tree\n"
        "# Generiert: %s\n"
        "# Fallback (tree binary nicht verfuegbar), Tiefe %d\n"
        "# Diese Datei wird automatisch von db-maintainer aktualisiert\n\n",
        timestamp, DEPTH);
    
    // Verzeichnis fuer Ausgabedatei erstellen
    char *last_slash = strrchr(out_path, '/');
    if (last_slash) {
        *last_slash = '\0';
        mkdir(out_path, 0755);
        *last_slash = '/';
    }
    
    // Datei schreiben
    FILE *fp = fopen(out_path, "w");
    if (!fp) {
        fprintf(stderr, "Fehler: Konnte Datei %s nicht schreiben: %s\n", out_path, strerror(errno));
        free(lines);
        return 1;
    }
    
    fprintf(fp, "%s", header);
    for (int i = 0; i < line_count; i++) {
        fprintf(fp, "%s\n", lines[i]);
        free(lines[i]);
    }
    fclose(fp);
    
    free(lines);
    
    printf("openclaw-tree.txt aktualisiert (Fallback): %s (%d Eintraege)\n", out_path, line_count);
    
    return 0;
}
