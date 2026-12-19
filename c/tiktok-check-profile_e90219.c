// abstraction-provenance: {"artifact_sha256": "5182570bca685fa8bc669602ef8bbd88caaa3846dd7ea14867058cba524301bc", "source_sha256": "e90219318254f9b20057962724b153b7476a0511846415f2cc0a38bd9baa14f5", "target_language": "c"}
// tiktok-check-profile.js — portiert nach c
// Quelle: javascript, OpenClaw@gateway1:skills/tiktok-live/scripts/tiktok-check-profile.js
// Erzeugt: 2026-12-19 durch ABSTRACTIONS_MANAGER.py

#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <errno.h>
#include <time.h>
#include <unistd.h>
#include <sys/loadavg.h>
#include <math.h>

#define MAX_LINE 4096
#define MAX_URL_LEN 512
#define MAX_USERNAME_LEN 256
#define MAX_ERROR_MSG 1024

// Hilfsfunktion zum Entfernen führender '@'-Zeichen
static void normalize_username(char *username) {
    while (*username == '@') {
        username++;
    }
}

// Hilfsfunktion zum Formatieren der aktuellen Zeit als ISO 8601 String
static void get_iso_timestamp(char *buf, size_t size) {
    time_t now = time(NULL);
    struct tm *tm_info = gmtime(&now);
    strftime(buf, size, "%Y-%m-%dT%H:%M:%SZ", tm_info);
}

// Hilfsfunktion zum Drucken von JSON-Fehlermeldungen
static void print_json_error(const char *message) {
    char timestamp[64];
    get_iso_timestamp(timestamp, sizeof(timestamp));
    printf("{\n"
           "  \"error\": true,\n"
           "  \"message\": \"%s\",\n"
           "  \"timestamp\": \"%s\"\n"
           "}\n", message, timestamp);
}

// Hilfsfunktion zum Drucken des Ergebnis-JSON
static void print_json_result(const char *username, int is_live,
                              int live_icon, int live_badge, int live_border,
                              int live_link, int live_indicator) {
    char timestamp[64];
    get_iso_timestamp(timestamp, sizeof(timestamp));
    printf("{\n"
           "  \"username\": \"%s\",\n"
           "  \"isLive\": %s,\n"
           "  \"timestamp\": \"%s\",\n"
           "  \"indicators\": {\n"
           "    \"liveIcon\": %s,\n"
           "    \"liveBadge\": %s,\n"
           "    \"liveBorder\": %s,\n"
           "    \"liveLink\": %s,\n"
           "    \"liveIndicator\": %s\n"
           "  }\n"
           "}\n",
           username,
           is_live ? "true" : "false",
           timestamp,
           live_icon ? "true" : "false",
           live_badge ? "true" : "false",
           live_border ? "true" : "false",
           live_link ? "true" : "false",
           live_indicator ? "true" : "false");
}

// Simuliertes Laden einer Webseite (durch Aufruf von curl)
// Gibt 0 zurück bei Erfolg, -1 bei Fehler
static int fetch_page(const char *url, char *output, size_t output_size) {
    char cmd[MAX_LINE];
    FILE *fp;
    size_t len = 0;

    snprintf(cmd, sizeof(cmd),
             "curl -s -A 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36' '%s' 2>/dev/null",
             url);

    fp = popen(cmd, "r");
    if (!fp) {
        return -1;
    }

    while (fgets(output + len, output_size - len, fp) != NULL) {
        len += strlen(output + len);
        if (len >= output_size - 1) break;
    }

    pclose(fp);

    if (len == 0) {
        return -1;
    }

    output[len] = '\0';
    return 0;
}

// Prüft, ob ein String in einem HTML-Code enthalten ist (case-insensitive)
static int contains_str_ci(const char *haystack, const char *needle) {
    if (!haystack || !needle) return 0;
    size_t hlen = strlen(haystack);
    size_t nlen = strlen(needle);
    if (nlen > hlen) return 0;

    for (size_t i = 0; i <= hlen - nlen; i++) {
        int match = 1;
        for (size_t j = 0; j < nlen; j++) {
            char hc = haystack[i + j];
            char nc = needle[j];
            if (hc >= 'A' && hc <= 'Z') hc = hc - 'A' + 'a';
            if (nc >= 'A' && nc <= 'Z') nc = nc - 'A' + 'a';
            if (hc != nc) {
                match = 0;
                break;
            }
        }
        if (match) return 1;
    }
    return 0;
}

// Prüft auf rote/live-farbige Rahmen (vereinfacht)
static int has_live_border(const char *html) {
    // Einfache Prüfung auf rote Farben in CSS/HTML
    const char *red_patterns[] = {
        "255", "red", "rgb(254", "fe2c55", "#fe2c", "border-color", "outline-color",
        "box-shadow", "255", "254"
    };
    for (size_t i = 0; i < sizeof(red_patterns)/sizeof(red_patterns[0]); i++) {
        if (contains_str_ci(html, red_patterns[i])) {
            return 1;
        }
    }
    return 0;
}

// Prüft auf Live-Indikatoren im HTML
static int check_live_indicators(const char *html, const char *username,
                                 int *live_icon, int *live_badge,
                                 int *live_border, int *live_link,
                                 int *live_indicator) {
    *live_icon = *live_badge = *live_border = *live_link = *live_indicator = 0;

    // Method 1: data-e2e="live-icon"
    if (contains_str_ci(html, "data-e2e=\"live-icon\"")) {
        *live_icon = 1;
    }

    // Method 2: LIVE text/badge
    if (contains_str_ci(html, ">LIVE<") || contains_str_ci(html, ">Live<")) {
        *live_badge = 1;
    }

    // Method 3: Roter Rahmen (vereinfacht)
    if (has_live_border(html)) {
        *live_border = 1;
    }

    // Method 4: Live-Link
    char live_link_pattern[MAX_URL_LEN];
    snprintf(live_link_pattern, sizeof(live_link_pattern), "/@%s/live", username);
    if (contains_str_ci(html, live_link_pattern)) {
        *live_link = 1;
    }

    // Method 5: Live-Indicator Klasse
    if (contains_str_ci(html, "live-indicator") || contains_str_ci(html, "LiveBadge")) {
        *live_indicator = 1;
    }

    return (*live_icon || *live_badge || *live_border || *live_link || *live_indicator);
}

// Prüft die Node-Last
static int reject_busy_node(void) {
    const char *limit_str = getenv("TIKTOK_MAX_LOAD_PER_CPU");
    if (!limit_str) return 0;

    double limit = atof(limit_str);
    if (!isfinite(limit) || limit <= 0.0) return 0;

    double loadavg;
    int ret = getloadavg(&loadavg, 1);
    if (ret != 1) {
        fprintf(stderr, "NODE_BUSY getloadavg failed\n");
        return 75;
    }

    int cpu_count = sysconf(_SC_NPROCESSORS_ONLN);
    if (cpu_count < 1) cpu_count = 1;

    double normalized_load = loadavg / (double)cpu_count;
    if (normalized_load > limit) {
        fprintf(stderr, "NODE_BUSY normalizedLoad=%.2f limit=%.2f\n", normalized_load, limit);
        return 75;
    }

    return 0;
}

int main(int argc, char *argv[]) {
    if (argc < 2) {
        fprintf(stderr, "Usage: %s <username>\n", argv[0]);
        return 1;
    }

    char username[MAX_USERNAME_LEN];
    strncpy(username, argv[1], MAX_USERNAME_LEN - 1);
    username[MAX_USERNAME_LEN - 1] = '\0';

    normalize_username(username);

    if (strlen(username) == 0) {
        fprintf(stderr, "Username must not be empty\n");
        return 1;
    }

    int busy_exit = reject_busy_node();
    if (busy_exit != 0) {
        return busy_exit;
    }

    char url[MAX_URL_LEN];
    snprintf(url, sizeof(url), "https://www.tiktok.com/@%s", username);

    char html[65536];
    if (fetch_page(url, html, sizeof(html)) != 0) {
        print_json_error("Failed to fetch profile page");
        return 1;
    }

    int live_icon, live_badge, live_border, live_link, live_indicator;
    int is_live = check_live_indicators(html, username,
                                        &live_icon, &live_badge,
                                        &live_border, &live_link,
                                        &live_indicator);

    print_json_result(username, is_live,
                      live_icon, live_badge, live_border,
                      live_link, live_indicator);

    return is_live ? 0 : 1;
}
