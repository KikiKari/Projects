// abstraction-provenance: {"artifact_sha256": "b61b08c4252d51c00d9ff3aa9d9f0da3ef95ca3ae151e917a16814ccc498a86d", "source_sha256": "6f66c07c1005324965801e3b3d48d0e6df30dbf75fd152d3f9f15bc945fd0c3a", "target_language": "c"}
// 1781743218784_0122af_023e80_016765_04d26f_417c63_ee843a.tcl — portiert nach c
// Quelle: tcl, Projects@abstractions:tcl/1781743218784_0122af_023e80_016765_04d26f_417c63_ee843a.tcl
// Erzeugt: 2026-12-28 durch ABSTRACTIONS_MANAGER.py

#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <errno.h>

#define MAX_LINE_LEN 4096
#define MAX_FILE_SIZE (1024 * 1024 * 10) // 10 MB

int main(int argc, char *argv[]) {
    if (argc != 2) {
        fprintf(stderr, "Aufruf: %s <Ausgabedatei>\n", argv[0]);
        return 1;
    }

    // Read the script file (argv[0]) to extract embedded HTML
    FILE *scriptFile = fopen(argv[0], "r");
    if (!scriptFile) {
        fprintf(stderr, "Fehler: Konnte Skriptdatei %s nicht öffnen.\n", argv[0]);
        return 1;
    }

    char *scriptText = malloc(MAX_FILE_SIZE);
    if (!scriptText) {
        fprintf(stderr, "Fehler: Speicherzuweisung fehlgeschlagen.\n");
        fclose(scriptFile);
        return 1;
    }

    size_t scriptLen = 0;
    int c;
    while ((c = fgetc(scriptFile)) != EOF && scriptLen < MAX_FILE_SIZE - 1) {
        scriptText[scriptLen++] = (char)c;
    }
    scriptText[scriptLen] = '\0';
    fclose(scriptFile);

    // Extract HTML lines
    char *htmlLines[MAX_FILE_SIZE / 100]; // Simple array of pointers
    int htmlLineCount = 0;
    int inHtml = 0;

    char *lineStart = scriptText;
    char *lineEnd = NULL;
    while ((lineEnd = strchr(lineStart, '\n')) != NULL) {
        *lineEnd = '\0';
        size_t lineLen = lineEnd - lineStart;

        if (!inHtml) {
            if (strncmp(lineStart, "#|<!DOCTYPE html>", 18) == 0) {
                inHtml = 1;
                htmlLines[htmlLineCount++] = lineStart + 2;
            }
        } else {
            if (strcmp(lineStart, "#|</html>") == 0) {
                htmlLines[htmlLineCount++] = lineStart + 2;
                break;
            } else {
                htmlLines[htmlLineCount++] = lineStart + 2;
            }
        }
        lineStart = lineEnd + 1;
    }

    // Reconstruct HTML content
    char *htmlContent = malloc(MAX_FILE_SIZE);
    if (!htmlContent) {
        fprintf(stderr, "Fehler: Speicherzuweisung fehlgeschlagen.\n");
        free(scriptText);
        return 1;
    }
    htmlContent[0] = '\0';

    for (int i = 0; i < htmlLineCount; i++) {
        size_t len = strlen(htmlLines[i]);
        if (htmlLineCount > 1 && i < htmlLineCount - 1) {
            // Add newline after each line except the last one
            strncat(htmlContent, htmlLines[i], MAX_FILE_SIZE - strlen(htmlContent) - 1);
            strncat(htmlContent, "\n", MAX_FILE_SIZE - strlen(htmlContent) - 1);
        } else {
            strncat(htmlContent, htmlLines[i], MAX_FILE_SIZE - strlen(htmlContent) - 1);
        }
    }

    // Write to output file
    FILE *outputFile = fopen(argv[1], "w");
    if (!outputFile) {
        fprintf(stderr, "Fehler beim Schreiben der Datei %s: %s\n", argv[1], strerror(errno));
        free(scriptText);
        free(htmlContent);
        return 1;
    }

    if (fprintf(outputFile, "%s", htmlContent) < 0) {
        fprintf(stderr, "Fehler beim Schreiben der Datei %s: %s\n", argv[1], strerror(errno));
        fclose(outputFile);
        free(scriptText);
        free(htmlContent);
        return 1;
    }

    fclose(outputFile);
    free(scriptText);
    free(htmlContent);

    return 0;
}
