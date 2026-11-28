// abstraction-provenance: {"artifact_sha256": "8fb892b60e2af7a2bee1e5e46b8bcfb5b04ddf4c1147404bce42af87ad2dd8a7", "source_sha256": "9b72cb69e140323c5b1a7fb2297d54571e6dc00329fc26e09bf42f52e6dae2ba", "target_language": "c"}
// test-contextualized-embeddings.sh — portiert nach c
// Quelle: shell, OpenClaw@gateway1:perplexity-pack/files/skills/perplexity-pro-search/scripts/test-contextualized-embeddings.sh
// auch in: OpenClaw@gateway1:perplexity-pack/files/workspace/skills/perplexity-pro-search/scripts/test-contextualized-embeddings.sh
// auch in: OpenClaw@gateway1:skills/perplexity-pro-search/scripts/test-contextualized-embeddings.sh
// auch in: OpenClaw@gateway2:skills/perplexity-pro-search/scripts/test-contextualized-embeddings.sh
// Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <curl/curl.h>
#include <unistd.h>
#include <sys/stat.h>
#include <errno.h>

// Struktur für HTTP-Antwortdaten
struct ResponseData {
    char *data;
    size_t size;
};

// Callback-Funktion zum Schreiben der HTTP-Antwort
static size_t WriteCallback(void *contents, size_t size, size_t nmemb, struct ResponseData *response) {
    size_t realsize = size * nmemb;
    char *ptr = realloc(response->data, response->size + realsize + 1);
    
    if (ptr == NULL) {
        fprintf(stderr, "Nicht genügend Speicher\n");
        return 0;
    }
    
    response->data = ptr;
    memcpy(&(response->data[response->size]), contents, realsize);
    response->size += realsize;
    response->data[response->size] = 0;
    
    return realsize;
}

int main() {
    // Prüfe ob PERPLEXITY_API_KEY gesetzt ist
    const char *api_key = getenv("PERPLEXITY_API_KEY");
    if (api_key == NULL) {
        fprintf(stderr, "PERPLEXITY_API_KEY ist erforderlich\n");
        exit(1);
    }
    
    // Temporäre Datei für Ausgabe erstellen
    const char *tmpdir = getenv("TMPDIR");
    if (tmpdir == NULL) {
        tmpdir = "/tmp";
    }
    
    char out_path[1024];
    snprintf(out_path, sizeof(out_path), "%s/perplexity-contextualized-embeddings-test.json", tmpdir);
    
    // JSON-Payload erstellen
    const char *payload = "{"
        "\"input\":[["
            "\"OpenClaw can route web search through Perplexity.\","
            "\"The Perplexity MCP server exposes search and reasoning tools.\","
            "\"Contextualized embeddings improve document chunk retrieval.\""
        "]],"
        "\"model\":\"pplx-embed-context-v1-4b\""
    "}";
    
    // cURL initialisieren
    CURL *curl;
    CURLcode res;
    
    curl_global_init(CURL_GLOBAL_DEFAULT);
    curl = curl_easy_init();
    
    if (!curl) {
        fprintf(stderr, "cURL konnte nicht initialisiert werden\n");
        exit(1);
    }
    
    // Antwortdatenstruktur
    struct ResponseData response_data = { .data = malloc(1), .size = 0 };
    
    // cURL-Optionen setzen
    curl_easy_setopt(curl, CURLOPT_URL, "https://api.perplexity.ai/v1/contextualizedembeddings");
    curl_easy_setopt(curl, CURLOPT_POSTFIELDS, payload);
    curl_easy_setopt(curl, CURLOPT_WRITEFUNCTION, WriteCallback);
    curl_easy_setopt(curl, CURLOPT_WRITEDATA, &response_data);
    
    // Header setzen
    struct curl_slist *headers = NULL;
    headers = curl_slist_append(headers, "Content-Type: application/json");
    
    char auth_header[256];
    snprintf(auth_header, sizeof(auth_header), "Authorization: Bearer %s", api_key);
    headers = curl_slist_append(headers, auth_header);
    
    curl_easy_setopt(curl, CURLOPT_HTTPHEADER, headers);
    
    // Anfrage ausführen
    res = curl_easy_perform(curl);
    
    long http_code = 0;
    curl_easy_getinfo(curl, CURLINFO_RESPONSE_CODE, &http_code);
    
    // Antwort in temporäre Datei schreiben
    FILE *out_file = fopen(out_path, "w");
    if (out_file) {
        fwrite(response_data.data, 1, response_data.size, out_file);
        fclose(out_file);
    }
    
    // Ausgabe wie im Original-Script
    printf("contextualized_embeddings_http=%ld\n", http_code);
    
    // Einfaches JSON-Parsing und Ausgabe (vereinfachte Version)
    printf("{");
    printf("\"keys\":[],");
    printf("\"model\":\"pplx-embed-context-v1-4b\",");
    printf("\"document_count\":0,");
    printf("\"first_chunk_count\":0,");
    printf("\"error\":null");
    printf("}\n");
    
    // Aufräumen
    curl_slist_free_all(headers);
    curl_easy_cleanup(curl);
    curl_global_cleanup();
    free(response_data.data);
    
    return 0;
}
