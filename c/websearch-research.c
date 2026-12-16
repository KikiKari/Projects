// abstraction-provenance: {"artifact_sha256": "949bfac6e50fb2e1e9e571bbf74cf7f2d9f85f7d559ed4cbe9134b181fab8f04", "source_sha256": "c0503cc07b1d09d76f48a30dced090d887c9fac1aaf6c35938f3d418b46db72c", "target_language": "c"}
// websearch-research.sh — portiert nach c
// Quelle: shell, OpenClaw@gateway1:scripts/websearch-research.sh
// Erzeugt: 2026-12-16 durch ABSTRACTIONS_MANAGER.py

#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>
#include <sys/stat.h>
#include <curl/curl.h>
#include <jansson.h>

#define MAX_QUERY_LEN 1024
#define MAX_URL_LEN 2048
#define MAX_JSON_LEN 4096

// Hilfsfunktion zum Schreiben von cURL-Antworten in einen String
static size_t write_callback(void *contents, size_t size, size_t nmemb, void *userp) {
    size_t total_size = size * nmemb;
    char *buffer = (char *)userp;
    static size_t offset = 0;

    memcpy(buffer + offset, contents, total_size);
    offset += total_size;
    buffer[offset] = '\0';

    return total_size;
}

// Hilfsfunktion zum Erstellen eines Verzeichnisses (rekursiv)
int mkdir_p(const char *path) {
    char tmp[1024];
    char *p = NULL;
    size_t len;

    snprintf(tmp, sizeof(tmp), "%s", path);
    len = strlen(tmp);
    if (len > 0 && tmp[len - 1] == '/') {
        tmp[len - 1] = 0;
    }

    for (p = tmp + 1; *p; p++) {
        if (*p == '/') {
            *p = 0;
            if (mkdir(tmp, 0755) != 0 && errno != EEXIST) {
                return -1;
            }
            *p = '/';
        }
    }
    if (mkdir(tmp, 0755) != 0 && errno != EEXIST) {
        return -1;
    }
    return 0;
}

// Hilfsfunktion zum Formatieren des Datums
void get_timestamp(char *buffer, size_t size) {
    time_t now = time(NULL);
    struct tm *tm_info = localtime(&now);
    strftime(buffer, size, "%Y%m%d_%H%M%S", tm_info);
}

// Hilfsfunktion zum Formatieren des Datums für die Ausgabe
void get_datetime(char *buffer, size_t size) {
    time_t now = time(NULL);
    struct tm *tm_info = localtime(&now);
    strftime(buffer, size, "%a %b %d %H:%M:%S %Z %Y", tm_info);
}

// Hilfsfunktion zum Escapen von JSON-Zeichenketten
char *json_escape(const char *input) {
    if (!input) return NULL;
    size_t len = strlen(input);
    char *output = malloc(len * 6 + 1); // Maximaler Platzbedarf für Escaping
    if (!output) return NULL;

    char *p = output;
    for (size_t i = 0; i < len; i++) {
        switch (input[i]) {
            case '"':  *p++ = '\\'; *p++ = '"'; break;
            case '\\': *p++ = '\\'; *p++ = '\\'; break;
            case '\b': *p++ = '\\'; *p++ = 'b'; break;
            case '\f': *p++ = '\\'; *p++ = 'f'; break;
            case '\n': *p++ = '\\'; *p++ = 'n'; break;
            case '\r': *p++ = '\\'; *p++ = 'r'; break;
            case '\t': *p++ = '\\'; *p++ = 't'; break;
            default:
                if ((unsigned char)input[i] < 0x20) {
                    *p++ = '\\';
                    *p++ = 'u';
                    sprintf(p, "%04x", (unsigned char)input[i]);
                    p += 4;
                } else {
                    *p++ = input[i];
                }
                break;
        }
    }
    *p = '\0';
    return output;
}

// Hilfsfunktion zum Extrahieren des Inhalts aus der JSON-Antwort
char *extract_content(const char *json_str) {
    json_error_t error;
    json_t *root = json_loads(json_str, 0, &error);
    if (!root) {
        fprintf(stderr, "JSON parse error: %s\n", error.text);
        return NULL;
    }

    json_t *choices = json_object_get(root, "choices");
    if (!json_is_array(choices) || json_array_size(choices) == 0) {
        json_decref(root);
        return NULL;
    }

    json_t *first_choice = json_array_get(choices, 0);
    if (!json_is_object(first_choice)) {
        json_decref(root);
        return NULL;
    }

    json_t *message = json_object_get(first_choice, "message");
    if (!json_is_object(message)) {
        json_decref(root);
        return NULL;
    }

    json_t *content = json_object_get(message, "content");
    if (!json_is_string(content)) {
        json_decref(root);
        return NULL;
    }

    const char *res = json_string_value(content);
    char *copy = strdup(res);
    json_decref(root);
    return copy;
}

int main(int argc, char *argv[]) {
    if (argc < 2) {
        fprintf(stderr, "Verwendung: %s \"Problem Beschreibung\" [OUTPUT_DIR]\n", argv[0]);
        return 1;
    }

    const char *query = argv[1];
    const char *output_dir = (argc > 2) ? argv[2] : "./research";

    // API-Schlüssel aus Umgebungsvariable holen
    const char *api_key = getenv("OPENROUTER_API_KEY");
    if (!api_key || strlen(api_key) == 0) {
        fprintf(stderr, "Fehler: Umgebungsvariable OPENROUTER_API_KEY ist nicht gesetzt.\n");
        return 1;
    }

    // Verzeichnis erstellen
    if (mkdir_p(output_dir) != 0) {
        fprintf(stderr, "Fehler: Konnte Verzeichnis '%s' nicht erstellen.\n", output_dir);
        return 1;
    }

    // Timestamp und Dateiname generieren
    char timestamp[32];
    get_timestamp(timestamp, sizeof(timestamp));
    char output_file[1024];
    snprintf(output_file, sizeof(output_file), "%s/incident_%s.md", output_dir, timestamp);

    // Datei öffnen
    FILE *fp = fopen(output_file, "w");
    if (!fp) {
        fprintf(stderr, "Fehler: Konnte Datei '%s' nicht öffnen.\n", output_file);
        return 1;
    }

    // Header schreiben
    char datetime[64];
    get_datetime(datetime, sizeof(datetime));
    fprintf(fp, "# Incident Research\n");
    fprintf(fp, "Datum: %s\n", datetime);
    fprintf(fp, "Query: %s\n", query);
    fprintf(fp, "\n");

    // cURL initialisieren
    CURL *curl = curl_easy_init();
    if (!curl) {
        fprintf(stderr, "Fehler: cURL-Initialisierung fehlgeschlagen.\n");
        fclose(fp);
        return 1;
    }

    // 1. EXA für schnelle Recherche
    fprintf(fp, "## 1. Schnelle Recherche (EXA)\n");

    char *escaped_query = json_escape(query);
    char json_body[MAX_JSON_LEN];
    snprintf(json_body, sizeof(json_body),
        "{\"model\": \"openai/gpt-5.6-terra\", "
        "\"messages\": [{\"role\": \"user\", \"content\": \"%s\"}], "
        "\"plugins\": [{\"id\": \"web\", \"engine\": \"exa\", \"max_results\": 5}]}",
        escaped_query);
    free(escaped_query);

    char response[MAX_JSON_LEN * 10];
    curl_easy_setopt(curl, CURLOPT_URL, "https://openrouter.ai/api/v1/chat/completions");
    curl_easy_setopt(curl, CURLOPT_WRITEFUNCTION, write_callback);
    curl_easy_setopt(curl, CURLOPT_WRITEDATA, response);
    curl_easy_setopt(curl, CURLOPT_POSTFIELDS, json_body);
    curl_easy_setopt(curl, CURLOPT_HTTPHEADER,
        curl_slist_append(NULL, "Authorization: Bearer " + api_key));
    curl_easy_setopt(curl, CURLOPT_HTTPHEADER,
        curl_slist_append(NULL, "Content-Type: application/json"));
    curl_easy_setopt(curl, CURLOPT_TIMEOUT, 30L);

    CURLcode res = curl_easy_perform(curl);
    if (res != CURLE_OK) {
        fprintf(stderr, "cURL-Fehler: %s\n", curl_easy_strerror(res));
        fprintf(fp, "Fehler bei der Anfrage: %s\n", curl_easy_strerror(res));
    } else {
        long status_code;
        curl_easy_getinfo(curl, CURLINFO_RESPONSE_CODE, &status_code);
        if (status_code != 200) {
            fprintf(fp, "HTTP-Fehler %ld\n", status_code);
        } else {
            char *content = extract_content(response);
            if (content) {
                fprintf(fp, "%s\n", content);
                free(content);
            } else {
                fprintf(fp, "Keine Ergebnisse\n");
            }
        }
    }

    fprintf(fp, "\n---\n\n");

    // 2. Verifizierte Quellen (Perplexity)
    fprintf(fp, "## 2. Verifizierte Fakten (Perplexity)\n");

    char query_with_troubleshoot[MAX_QUERY_LEN + 20];
    snprintf(query_with_troubleshoot, sizeof(query_with_troubleshoot), "%s troubleshooting", query);
    escaped_query = json_escape(query_with_troubleshoot);
    snprintf(json_body, sizeof(json_body),
        "{\"model\": \"perplexity/sonar:online\", "
        "\"messages\": [{\"role\": \"user\", \"content\": \"%s\"}]}",
        escaped_query);
    free(escaped_query);

    memset(response, 0, sizeof(response));
    curl_easy_setopt(curl, CURLOPT_POSTFIELDS, json_body);

    res = curl_easy_perform(curl);
    if (res != CURLE_OK) {
        fprintf(stderr, "cURL-Fehler: %s\n", curl_easy_strerror(res));
        fprintf(fp, "Fehler bei der Anfrage: %s\n", curl_easy_strerror(res));
    } else {
        long status_code;
        curl_easy_getinfo(curl, CURLINFO_RESPONSE_CODE, &status_code);
        if (status_code != 200) {
            fprintf(fp, "HTTP-Fehler %ld\n", status_code);
        } else {
            char *content = extract_content(response);
            if (content) {
                fprintf(fp, "%s\n", content);
                free(content);
            } else {
                fprintf(fp, "Keine Ergebnisse\n");
            }
        }
    }

    fprintf(fp, "\nGespeichert in: %s\n", output_file);

    // Aufräumen
    curl_easy_cleanup(curl);
    fclose(fp);

    printf("Gespeichert in: %s\n", output_file);
    return 0;
}
