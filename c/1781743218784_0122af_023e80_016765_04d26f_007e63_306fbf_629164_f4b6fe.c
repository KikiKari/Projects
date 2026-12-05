// abstraction-provenance: {"artifact_sha256": "c5081cf26f4b95d2a675103596e09b21f84645bce55ca64b0eb4ab6e03503d2b", "source_sha256": "f4b6fe99a0d9c29fe972722d90e08bbd423325863d3a912c356f7f6d2a4488fb", "target_language": "c"}
// 1781743218784_0122af_023e80_016765_04d26f_007e63_306fbf_629164.js — portiert nach c
// Quelle: javascript, Projects@abstractions:javascript/1781743218784_0122af_023e80_016765_04d26f_007e63_306fbf_629164.js
// Erzeugt: 2026-12-05 durch ABSTRACTIONS_MANAGER.py

#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <errno.h>
#include <sys/types.h>
#include <sys/stat.h>

#if defined(_WIN32)
#  include <direct.h>
#  include <windows.h>
#  define MKDIR(p) _mkdir(p)
#else
#  include <unistd.h>
#  define MKDIR(p) mkdir((p), 0777)
#endif

/* Verzeichnistrenner erkennen (auf Windows zusätzlich '\\') */
static int is_sep(char c) {
#if defined(_WIN32)
    return c == '/' || c == '\\';
#else
    return c == '/';
#endif
}

/* entspricht grob path.dirname aus Node: uebergeordnetes Verzeichnis eines Pfades */
static int get_dirname(const char *filepath, char *out, size_t outsz) {
    size_t len = strlen(filepath);

    if (len == 0) {
        if (outsz < 2) return -1;
        strcpy(out, ".");
        return 0;
    }

    while (len > 1 && is_sep(filepath[len - 1])) len--;   /* abschliessende Separatoren strippen */
    while (len > 0 && !is_sep(filepath[len - 1])) len--; /* letzte Komponente entfernen */
    while (len > 1 && is_sep(filepath[len - 1])) len--; /* erneut abschliessende Separatoren */

    if (len == 0) {
        if (outsz < 2) return -1;
        strcpy(out, ".");
        return 0;
    }
    if (len >= outsz) len = outsz - 1;
    memcpy(out, filepath, len);
    out[len] = '\0';
    return 0;
}

/* Verzeichnis rekursiv anlegen, ignoriert bereits existierende Ebenen (mkdir -p) */
static int mkdir_p(const char *dir) {
    char tmp[4096];
    size_t len, i;

    if (dir == NULL || dir[0] == '\0') return 0;

    len = strlen(dir);
    if (len >= sizeof(tmp)) {
        errno = ENAMETOOLONG;
        return -1;
    }
    memcpy(tmp, dir, len + 1);

    /* einzelne Ebenen von links nach rechts anlegen */
    for (i = 1; i <= len; i++) {
        if ((is_sep(tmp[i]) && i > 0) || tmp[i] == '\0') {
            char saved = tmp[i];
            tmp[i] = '\0';
            if (tmp[0] != '\0' && MKDIR(tmp) != 0) {
                if (errno != EEXIST) {
                    tmp[i] = saved;
                    return -1;
                }
            }
            tmp[i] = saved;
        }
    }
    return 0;
}

int main(int argc, char *argv[]) {
    const char *output_path;
    char output_dir[4096];
    FILE *fp;

    /* Pruefe Anzahl Argumente */
    if (argc != 2) {
        fprintf(stderr, "Aufruf: %s <Ausgabedatei>\n", argv[0]);
        return 1;
    }

    output_path = argv[1];

    if (get_dirname(output_path, output_dir, sizeof(output_dir)) != 0) {
        fprintf(stderr, "Fehler beim Ermitteln des Ausgabeverzeichnisses\n");
        return 1;
    }

    /* Stelle sicher, dass das Ausgabeverzeichnis existiert */
    if (mkdir_p(output_dir) != 0) {
        fprintf(stderr, "Fehler beim Anlegen des Verzeichnisses %s: %s\n",
                output_dir, strerror(errno));
        return 1;
    }

    /* Versuche die HTML-Datei zu schreiben */
    fp = fopen(output_path, "wb");
    if (fp == NULL) {
        fprintf(stderr, "Fehler beim Schreiben der Datei %s\n", output_path);
        return 1;
    }

    fputs(html_content, fp);

    if (ferror(fp) || fclose(fp) != 0) {
        fprintf(stderr, "Fehler beim Schreiben der Datei %s\n", output_path);
        return 1;
    }

    return 0;
}
