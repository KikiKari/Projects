// abstraction-provenance: {"artifact_sha256": "8f315d2fc10bf46683e7dca8a6ee66843a467849fd187e1e6941fd0719637856", "source_sha256": "04afaeaf031d1de3a9c71606dba8c1d6ea78b3b575d8ecf94af9256d4dc3886d", "target_language": "c"}
// post-nodes-report.js — portiert nach c
// Quelle: javascript, OpenClaw@gateway1:scripts/post-nodes-report.js
// auch in: OpenClaw@gateway2:scripts/post-nodes-report.js
// Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>
#include <errno.h>

// Pfade
#define DASHBOARD_PATH "../dashboards/nodes-overview.md"
#define REPORT_LOG "../logs/nodes-report.log"

// Farbcodes
#define GREEN "\033[32m"
#define YELLOW "\033[33m"
#define RED "\033[31m"
#define RESET "\033[0m"

// Funktion zum Lesen einer Datei in einen String
char* read_file(const char* filename) {
    FILE* file = fopen(filename, "r");
    if (!file) {
        perror("Fehler beim Öffnen der Datei");
        return NULL;
    }

    // Positionieren ans Ende der Datei, um die Größe zu ermitteln
    if (fseek(file, 0, SEEK_END) != 0) {
        perror("Fehler beim Suchen in der Datei");
        fclose(file);
        return NULL;
    }

    long filesize = ftell(file);
    if (filesize < 0) {
        perror("Fehler beim Ermitteln der Dateigröße");
        fclose(file);
        return NULL;
    }

    // Zurück zum Anfang der Datei
    if (fseek(file, 0, SEEK_SET) != 0) {
        perror("Fehler beim Zurücksetzen des Dateizeigers");
        fclose(file);
        return NULL;
    }

    // Speicher für den Inhalt reservieren (+1 für das Nullterminator)
    char* content = malloc(filesize + 1);
    if (!content) {
        fprintf(stderr, "Speicher konnte nicht allokiert werden\n");
        fclose(file);
        return NULL;
    }

    // Dateiinhalt lesen
    size_t read_size = fread(content, 1, filesize, file);
    if (read_size != filesize) {
        fprintf(stderr, "Fehler beim Lesen der Datei\n");
        free(content);
        fclose(file);
        return NULL;
    }

    content[filesize] = '\0'; // Nullterminator hinzufügen
    fclose(file);
    return content;
}

// Funktion zum Escapen von Newlines im Text für Shell-Befehl
char* escape_newlines(const char* input) {
    if (!input) return NULL;

    size_t len = strlen(input);
    size_t escaped_len = 0;

    // Zählen der Zeichen, die escaped werden müssen
    for (size_t i = 0; i < len; ++i) {
        if (input[i] == '\n') {
            escaped_len += 2; // Für \\n
        } else {
            escaped_len++;
        }
    }

    char* escaped = malloc(escaped_len + 1);
    if (!escaped) {
        fprintf(stderr, "Speicher konnte nicht allokiert werden\n");
        return NULL;
    }

    size_t j = 0;
    for (size_t i = 0; i < len; ++i) {
        if (input[i] == '\n') {
            escaped[j++] = '\\';
            escaped[j++] = 'n';
        } else {
            escaped[j++] = input[i];
        }
    }
    escaped[j] = '\0';

    return escaped;
}

// Funktion zum Schreiben ins Log
void log_message(const char* message) {
    FILE* logfile = fopen(REPORT_LOG, "a");
    if (logfile) {
        time_t now = time(NULL);
        char timestamp[100];
        strftime(timestamp, sizeof(timestamp), "%Y-%m-%dT%H:%M:%SZ", gmtime(&now));
        fprintf(logfile, "[%s] %s\n", timestamp, message);
        fclose(logfile);
    } else {
        perror("Fehler beim Öffnen der Logdatei");
    }
}

void post_report() {
    char* content = read_file(DASHBOARD_PATH);
    if (!content) {
        printf("%s❌ Fehler beim Lesen der Dashboard-Datei:%s\n", RED, RESET);
        return;
    }

    // Newlines escapen
    char* escaped_content = escape_newlines(content);
    if (!escaped_content) {
        printf("%s❌ Fehler beim Escapen des Inhalts:%s\n", RED, RESET);
        free(content);
        return;
    }

    // Befehl zusammenstellen
    char command[8192]; // Großer Puffer für den Befehl
    int cmd_len = snprintf(command, sizeof(command),
                            "openclaw message send --target=main --message \"%s\"", 
                            escaped_content);

    if (cmd_len >= sizeof(command)) {
        printf("%s❌ Befehl ist zu lang:%s\n", RED, RESET);
        free(content);
        free(escaped_content);
        return;
    }

    // Befehl ausführen
    int result = system(command);
    if (result == 0) {
        printf("%s✅ Report erfolgreich im 'main'-Channel gepostet.%s\n", GREEN, RESET);
        log_message("Report posted.");
    } else {
        printf("%s❌ Fehler beim Senden der Nachricht:%s\n", RED, RESET);
        char error_msg[256];
        snprintf(error_msg, sizeof(error_msg), "Failed to post: Command exited with code %d", result);
        log_message(error_msg);
    }

    free(content);
    free(escaped_content);
}

int main() {
    printf("%s📤 Sende Nodes-Übersicht in 'main'...%s\n", YELLOW, RESET);
    post_report();
    return 0;
}
