// abstraction-provenance: {"artifact_sha256": "b0bf974df54784d684b7d3996d7f57074fc4cf98adca46605324998f1244d84d", "source_sha256": "eb08e6ac444b7c9611c2c56d0b5b99c5f3d6c627dce5fb23dd375d732ee39a65", "target_language": "c"}
// tiktok-check-profile.js — portiert nach c
// Quelle: javascript, OpenClaw@gateway2:skills/tiktok-live-mon/scripts/tiktok-check-profile.js
// Erzeugt: 2026-12-29 durch ABSTRACTIONS_MANAGER.py

#include <curl/curl.h>
#include <json-c/json.h>

#include <ctype.h>
#include <errno.h>
#include <signal.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/types.h>
#include <sys/wait.h>
#include <time.h>
#include <unistd.h>

#define WEBDRIVER_URL "http://127.0.0.1:9515"
#define MAX_RESPONSE (16 * 1024 * 1024)

typedef struct {
    char *data;
    size_t length;
} Buffer;

static pid_t driver_pid = -1;
static CURL *curl_handle;
static char session_id[256];

static size_t append_response(void *contents, size_t size, size_t count, void *user_data)
{
    Buffer *buffer = (Buffer *)user_data;
    size_t bytes = size * count;

    if (buffer->length + bytes > MAX_RESPONSE)
        return 0;

    char *next = realloc(buffer->data, buffer->length + bytes + 1);
    if (!next)
        return 0;

    buffer->data = next;
    memcpy(buffer->data + buffer->length, contents, bytes);
    buffer->length += bytes;
    buffer->data[buffer->length] = '\0';
    return bytes;
}

static json_object *webdriver_request(const char *method, const char *path, json_object *payload)
{
    if (!curl_handle)
        return NULL;

    char url[2048];
    snprintf(url, sizeof(url), "%s%s", WEBDRIVER_URL, path);

    Buffer response = {0};
    struct curl_slist *headers = NULL;
    headers = curl_slist_append(headers, "Content-Type: application/json");

    curl_easy_reset(curl_handle);
    curl_easy_setopt(curl_handle, CURLOPT_URL, url);
    curl_easy_setopt(curl_handle, CURLOPT_HTTPHEADER, headers);
    curl_easy_setopt(curl_handle, CURLOPT_WRITEFUNCTION, append_response);
    curl_easy_setopt(curl_handle, CURLOPT_WRITEDATA, &response);
    curl_easy_setopt(curl_handle, CURLOPT_CONNECTTIMEOUT_MS, 1000L);
    curl_easy_setopt(curl_handle, CURLOPT_TIMEOUT, 45L);
    curl_easy_setopt(curl_handle, CURLOPT_NOSIGNAL, 1L);

    char *payload_string = NULL;
    if (payload) {
        payload_string = (char *)json_object_to_json_string_ext(payload, JSON_C_TO_STRING_PLAIN);
        curl_easy_setopt(curl_handle, CURLOPT_POSTFIELDS, payload_string);
    }

    if (strcmp(method, "POST") == 0)
        curl_easy_setopt(curl_handle, CURLOPT_POST, 1L);
    else if (strcmp(method, "DELETE") == 0)
        curl_easy_setopt(curl_handle, CURLOPT_CUSTOMREQUEST, "DELETE");
    else
        curl_easy_setopt(curl_handle, CURLOPT_HTTPGET, 1L);

    CURLcode result = curl_easy_perform(curl_handle);
    curl_slist_free_all(headers);

    if (result != CURLE_OK) {
        free(response.data);
        return NULL;
    }

    json_tokener *tokener = json_tokener_new();
    json_object *parsed = json_tokener_parse_ex(tokener, response.data ? response.data : "", (int)response.length);
    json_tokener_free(tokener);
    free(response.data);
    return parsed;
}

static json_object *webdriver_value(json_object *response)
{
    json_object *value = NULL;
    if (response && json_object_object_get_ex(response, "value", &value))
        return value;
    return NULL;
}

static int command(const char *method, const char *path, json_object *payload, json_object **response_out)
{
    json_object *response = webdriver_request(method, path, payload);
    if (response_out)
        *response_out = response;
    else if (response)
        json_object_put(response);
    return response != NULL;
}

static void session_path(char *out, size_t capacity, const char *suffix)
{
    snprintf(out, capacity, "/session/%s%s", session_id, suffix);
}

static int execute_script(const char *script, json_object *arguments, json_object **result)
{
    char path[512];
    session_path(path, sizeof(path), "/execute/sync");

    json_object *payload = json_object_new_object();
    json_object_object_add(payload, "script", json_object_new_string(script));
    json_object_object_add(payload, "args", arguments ? arguments : json_object_new_array());

    json_object *response = NULL;
    int ok = command("POST", path, payload, &response);
    json_object_put(payload);

    if (!ok)
        return 0;

    json_object *value = webdriver_value(response);
    if (result && value) {
        *result = json_object_get(value);
    }
    json_object_put(response);
    return value != NULL;
}

static int navigate(const char *url)
{
    char path[512];
    session_path(path, sizeof(path), "/url");

    json_object *payload = json_object_new_object();
    json_object_object_add(payload, "url", json_object_new_string(url));

    json_object *response = NULL;
    int ok = command("POST", path, payload, &response);
    json_object_put(payload);

    if (!ok)
        return 0;

    json_object *value = webdriver_value(response);
    int success = value && !json_object_object_get(value, "error");
    json_object_put(response);
    return success;
}

static void sleep_ms(unsigned int ms)
{
    struct timespec delay;
    delay.tv_sec = ms / 1000;
    delay.tv_nsec = (long)(ms % 1000) * 1000000L;
    while (nanosleep(&delay, &delay) == -1 && errno == EINTR) {
    }
}

static unsigned int random_delay(unsigned int min, unsigned int max)
{
    if (max <= min)
        return min;
    return min + (unsigned int)(rand() % (int)(max - min + 1));
}

static void timestamp_now(char *out, size_t capacity)
{
    time_t now = time(NULL);
    struct tm utc;
    gmtime_r(&now, &utc);
    strftime(out, capacity, "%Y-%m-%dT%H:%M:%S", &utc);
    size_t length = strlen(out);
    snprintf(out + length, capacity > length ? capacity - length : 0, ".000Z");
}

static int normalize_username(const char *input, char *out, size_t capacity)
{
    if (!input || !*input || !out || capacity < 2)
        return 0;

    while (*input == '@')
        input++;

    size_t length = 0;
    while (*input && *input != '/' && *input != '?' && *input != '#') {
        unsigned char c = (unsigned char)*input++;
        if (!(isalnum(c) || c == '_' || c == '.'))
            return 0;
        if (length + 1 >= capacity)
            return 0;
        out[length++] = (char)c;
    }

    if (length == 0)
        return 0;

    out[length] = '\0';
    return 1;
}

static int start_driver(void)
{
    driver_pid = fork();
    if (driver_pid < 0)
        return 0;

    if (driver_pid == 0) {
        execlp("chromedriver", "chromedriver", "--port=9515", "--allowed-ips=127.0.0.1", (char *)NULL);
        _exit(127);
    }

    for (int i = 0; i < 30; i++) {
        json_object *response = webdriver_request("GET", "/status", NULL);
        if (response) {
            json_object_put(response);
            return 1;
        }

        int status;
        pid_t ended = waitpid(driver_pid, &status, WNOHANG);
        if (ended == driver_pid) {
            driver_pid = -1;
            return 0;
        }
        sleep_ms(250);
    }

    return 0;
}

static int start_browser(void)
{
    json_object *payload = json_object_new_object();
    json_object *capabilities = json_object_new_object();
    json_object *always_match = json_object_new_object();
    json_object *options = json_object_new_object();
    json_object *args = json_object_new_array();

    json_object_array_add(args, json_object_new_string("--headless=new"));
    json_object_array_add(args, json_object_new_string("--no-sandbox"));
    json_object_array_add(args, json_object_new_string("--disable-dev-shm-usage"));
    json_object_object_add(options, "args", args);
    json_object_object_add(options, "binary", json_object_new_string(""));

    json_object_object_add(always_match, "browserName", json_object_new_string("chrome"));
    json_object_object_add(always_match, "goog:chromeOptions", options);
    json_object_object_add(capabilities, "alwaysMatch", always_match);
    json_object_object_add(payload, "capabilities", capabilities);

    json_object *response = NULL;
    int ok = command("POST", "/session", payload, &response);
    json_object_put(payload);

    if (!ok)
        return 0;

    json_object *value = webdriver_value(response);
    json_object *id = NULL;

    if (value && json_object_object_get_ex(value, "sessionId", &id))
        snprintf(session_id, sizeof(session_id), "%s", json_object_get_string(id));
    else if (response && json_object_object_get_ex(response, "sessionId", &id))
        snprintf(session_id, sizeof(session_id), "%s", json_object_get_string(id));

    json_object_put(response);
    return session_id[0] != '\0';
}

static void close_browser(void)
{
    if (session_id[0]) {
        char path[512];
        session_path(path, sizeof(path), "");
        command("DELETE", path, NULL, NULL);
        session_id[0] = '\0';
    }

    if (driver_pid > 0) {
        kill(driver_pid, SIGTERM);
        waitpid(driver_pid, NULL, 0);
        driver_pid = -1;
    }
}

static json_object *evaluate(const char *script)
{
    json_object *result = NULL;
    if (!execute_script(script, NULL, &result))
        return NULL;
    return result;
}

static int json_bool(json_object *object, const char *key)
{
    json_object *value = NULL;
    return object && json_object_object_get_ex(object, key, &value) &&
           json_object_get_boolean(value);
}

static const char *json_string(json_object *object, const char *key)
{
    json_object *value = NULL;
    if (!object || !json_object_object_get_ex(object, key, &value) ||
        json_object_get_type(value) != json_type_string)
        return "";
    return json_object_get_string(value);
}

static json_object *detect_profile_live(const char *username)
{
    json_object *args = json_object_new_array();
    json_object_array_add(args, json_object_new_string(username));

    const char *script =
        "const u=arguments[0];"
        "const r={isLive:false,detectionMethod:'none',indicators:{liveIcon:false,liveBadge:false,liveBorder:false,liveLink:false,liveIndicator:false}};"
        "const links=[...document.querySelectorAll('a[href]')].filter(a=>{"
        "try{return new URL(a.href,location.href).pathname.toLowerCase()==='/@'+u.toLowerCase()+'/live'}catch(e){return false}});"
        "const link=links.find(a=>{const s=getComputedStyle(a);return s.display!=='none'&&s.visibility!=='hidden'})||links[0];"
        "if(link){"
        "const visible=e=>{if(!e)return false;const s=getComputedStyle(e),b=e.getBoundingClientRect();return s.display!=='none'&&s.visibility!=='hidden'&&b.width>0&&b.height>0};"
        "const icon=link.querySelector('[data-e2e=\"live-icon\"],[class*=\"LiveBadge\"],[class*=\"live-indicator\"]');"
        "if(visible(icon)){r.isLive=true;r.detectionMethod='live-icon';r.indicators.liveIcon=true;return r}"
        "const els=[...link.querySelectorAll('*')];"
        "if(els.some(e=>visible(e)&&e.textContent.trim().toUpperCase()==='LIVE')){r.isLive=true;r.detectionMethod='live-badge';r.indicators.liveBadge=true;return r}"
        "}"
        "const imgs=['[data-e2e=\"user-page\"] img[data-e2e=\"avatar\"]','[data-e2e=\"user-page\"] div[data-e2e=\"profile-avatar\"] img','main header img[data-e2e=\"avatar\"]','main header [class*=\"avatar\"] img'];"
        "const red=s=>!!s&&s!=='none'&&(/255|red|rgb\\\\(254|fe2c55|#fe2c|rgb\\\\(255, 0|rgb\\\\(255, 44/i).test(s);"
        "for(const q of imgs){const e=document.querySelector(q);if(!e)continue;let n=e,hit=false;"
        "for(let i=0;i<3&&n;i++,n=n.parentElement){const s=getComputedStyle(n);if(red(s.borderColor)||red(s.outlineColor)||red(s.boxShadow)){hit=true;break}}"
        "if(hit){r.isLive=true;r.detectionMethod='live-border';r.indicators.liveBorder=true;return r}}"
        "if(link){const x=link.querySelector('[class*=\"live-indicator\"],div[class*=\"LiveBadge\"]');"
        "if(x){r.isLive=true;r.detectionMethod='live-indicator';r.indicators.liveIndicator=true;return r}"
        "const s=getComputedStyle(link),b=link.getBoundingClientRect();if(s.display!=='none'&&s.visibility!=='hidden'&&b.width>0&&b.height>0){r.isLive=true;r.detectionMethod='live-link';r.indicators.liveLink=true;return r}}"
        "return r";

    json_object *result = NULL;
    if (!execute_script(script, args, &result))
        result = NULL;
    json_object_put(args);
    return result;
}

static int close_cookie_banner(void)
{
    const char *script =
        "const sels=['button:has-text(\"Verstanden\")','[data-e2e=\"cookie-banner-accept\"]',"
        "'button:has-text(\"Accept\")','button:has-text(\"Akzeptieren\")',"
        "'button:has-text(\"Alle akzeptieren\")','button:has-text(\"Allow all\")',"
        "'button:has-text(\"Accept all\")','button.TUXButton:has-text(\"Accept\")',"
        "'[data-testid=\"cookie-policy-banner-accept\"]'];"
        "const texts=['Verstanden','Accept','Akzeptieren','Alle akzeptieren','Allow all','Accept all'];"
        "const all=[...document.querySelectorAll('button,[data-e2e=\"cookie-banner-accept\"],[data-testid=\"cookie-policy-banner-accept\"]')];"
        "for(const e of all){const t=(e.innerText||e.textContent||'').trim().toLowerCase();"
        "if(sels.includes(e.getAttribute('data-e2e'))||sels.includes(e.getAttribute('data-testid'))||"
        "texts.some(x=>t===x.toLowerCase())){e.click();return true}}return false";

    json_object *result = evaluate(script);
    if (!result)
        return 0;

    int closed = json_object_get_boolean(result);
    json_object_put(result);
    if (closed)
        sleep_ms(random_delay(1000, 2000));
    return closed;
}

static int wait_for_profile_ready(void)
{
    sleep_ms(random_delay(2000, 3000));

    for (int i = 0; i < 60; i++) {
        json_object *result = evaluate(
            "document.body&&(/Erneute Veröffentlichungen/i.test(document.body.innerText)||"
            "/\\bReposts\\b/i.test(document.body.innerText))");
        int ready = result && json_object_get_boolean(result);
        if (result)
            json_object_put(result);
        if (ready) {
            sleep_ms(random_delay(2000, 3000));
            return 1;
        }
        sleep_ms(500);
    }

    sleep_ms(random_delay(2000, 3000));
    return 0;
}

static int contains_case_insensitive(const char *haystack, const char *needle)
{
    if (!haystack || !needle)
        return 0;

    size_t needle_length = strlen(needle);
    if (needle_length == 0)
        return 1;

    for (const char *p = haystack; *p; p++) {
        size_t i = 0;
        while (i < needle_length && p[i] &&
               tolower((unsigned char)p[i]) == tolower((unsigned char)needle[i]))
            i++;
        if (i == needle_length)
            return 1;
    }
    return 0;
}

static json_object *inspect_direct_live(const char *username)
{
    char url[1024];
    snprintf(url, sizeof(url), "https://www.tiktok.com/@%s/live", username);

    json_object *result = json_object_new_object();
    if (!navigate(url)) {
        json_object_object_add(result, "status", json_object_new_string("technical_error"));
        json_object_object_add(result, "reason", json_object_new_string("WebDriver navigation failed"));
        return result;
    }

    sleep_ms(random_delay(8000, 10000));

    json_object *page = evaluate(
        "({path:location.pathname,title:document.title||'',body:document.body?document.body.innerText:''})");

    const char *path = json_string(page, "path");
    const char *title = json_string(page, "title");
    const char *body = json_string(page, "body");

    const char *status = "offline";
    const char *reason = NULL;

    if (contains_case_insensitive(body, "age-restricted") ||
        contains_case_insensitive(body, "age restricted") ||
        contains_case_insensitive(body, "age verification") ||
        contains_case_insensitive(body, "18+") ||
        contains_case_insensitive(body, "log in to watch") ||
        contains_case_insensitive(body, "log in to view") ||
        contains_case_insensitive(body, "content is unavailable"))
    {
        status = "restricted";
        reason = "TikTok restricts access to this LIVE content";
    } else if (contains_case_insensitive(body, "isn't available") ||
               contains_case_insensitive(body, "not available") ||
               contains_case_insensitive(body, "live has ended") ||
               contains_case_insensitive(body, "ended") ||
               contains_case_insensitive(body, "currently unavailable"))
    {
        status = "offline";
    } else if (contains_case_insensitive(title, "error") ||
               contains_case_insensitive(body, "something went wrong") ||
               contains_case_insensitive(body, "access denied"))
    {
        status = "technical_error";
        reason = "TikTok returned an error page";
    } else if (path && strstr(path, "/live") && !contains_case_insensitive(body, "ended")) {
        json_object *stream = evaluate(
            "performance.getEntriesByType('resource').some(e=>"
            "/\\\\.flv(?:[?#]|$)/i.test(e.name)&&/tiktokcdn|byteoversea|ibytedtos/i.test(e.name))");
        if (stream && json_object_get_boolean(stream))
            status = "live";
        if (stream)
            json_object_put(stream);
    }

    json_object_object_add(result, "status", json_object_new_string(status));
    if (reason)
        json_object_object_add(result, "reason", json_object_new_string(reason));

    if (page)
        json_object_put(page);
    return result;
}

static void print_json(json_object *object, FILE *stream)
{
    puts(json_object_to_json_string_ext(object, JSON_C_TO_STRING_PRETTY));
    (void)stream;
}

static void emit_dependency_error(const char *message)
{
    char timestamp[64];
    timestamp_now(timestamp, sizeof(timestamp));

    json_object *object = json_object_new_object();
    json_object_object_add(object, "error", json_object_new_boolean(1));
    json_object_object_add(object, "status", json_object_new_string("dependency_missing"));
    json_object_object_add(object, "method", json_object_new_string("playwright_enhanced"));

    char full_message[1024];
    snprintf(full_message, sizeof(full_message), "Playwright Chromium unavailable: %s", message);
    json_object_object_add(object, "message", json_object_new_string(full_message));
    json_object_object_add(object, "timestamp", json_object_new_string(timestamp));

    fprintf(stderr, "%s\n", json_object_to_json_string_ext(object, JSON_C_TO_STRING_PRETTY));
    json_object_put(object);
}

static int run_check(const char *username)
{
    char profile_url[1024];
    snprintf(profile_url, sizeof(profile_url), "https://www.tiktok.com/@%s", username);

    if (!start_driver() || !start_browser()) {
        emit_dependency_error("ChromeDriver or Chromium could not be started");
        close_browser();
        return 2;
    }

    json_object *result = NULL;
    int banner_closed = 0;
    int page_ready = 0;

    if (!navigate(profile_url)) {
        result = json_object_new_object();
        json_object_object_add(result, "username", json_object_new_string(username));
        json_object_object_add(result, "isLive", json_object_new_boolean(0));
        json_object_object_add(result, "status", json_object_new_string("technical_error"));
        json_object_object_add(result, "detectionMethod", json_object_new_string("error"));
        json_object_object_add(result, "isAgeRestricted", json_object_new_boolean(0));
        json_object_object_add(result, "ageRestrictionReason", json_object_new_null());
        json_object_object_add(result, "indicators", json_object_new_object());
        json_object_object_add(result, "error", json_object_new_string("WebDriver navigation failed"));
        char timestamp[64];
        timestamp_now(timestamp, sizeof(timestamp));
        json_object_object_add(result, "timestamp", json_object_new_string(timestamp));
        json_object_object_add(result, "version", json_object_new_int(2));
        fprintf(stderr, "%s\n", json_object_to_json_string_ext(result, JSON_C_TO_STRING_PRETTY));
        json_object_put(result);
        close_browser();
        return 2;
    }

    banner_closed = close_cookie_banner();
    page_ready = wait_for_profile_ready();

    const char *debug = getenv("DEBUG");
    if (debug && strcmp(debug, "1") == 0) {
        json_object *payload = json_object_new_object();
        json_object_object_add(payload, "full", json_object_new_boolean(1));
        json_object *response = NULL;
        char path[512];
        session_path(path, sizeof(path), "/screenshot");
        if (command("GET", path, NULL, &response) && response) {
            json_object *value = webdriver_value(response);
            if (value && json_object_get_type(value) == json_type_string) {
                const char *encoded = json_object_get_string(value);
                FILE *file = fopen("/tmp/tiktok-profile.png", "wb");
                if (file) {
                    /* WebDriver returns a base64-encoded PNG screenshot. */
                    static const unsigned char table[] =
                        "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/";
                    unsigned char decoded[3];
                    unsigned int accumulator = 0;
                    int bits = 0;
                    for (const unsigned char *p = (const unsigned char *)encoded; *p && *p != '='; p++) {
                        const unsigned char *found = (const unsigned char *)strchr((const char *)table, *p);
                        if (!found)
                            continue;
                        accumulator = (accumulator << 6) | (unsigned int)(found - table);
                        bits += 6;
                        if (bits >= 8) {
                            bits -= 8;
                            decoded[0] = (unsigned char)((accumulator >> bits) & 0xff);
                            fwrite(decoded, 1, 1, file);
                        }
                    }
                    fclose(file);
                }
            }
            json_object_put(response);
        }
        json_object_put(payload);
    }

    json_object *live = detect_profile_live(username);
    if (!live) {
        live = json_object_new_object();
        json_object_object_add(live, "isLive", json_object_new_boolean(0));
        json_object_object_add(live, "detectionMethod", json_object_new_string("none"));
        json_object_object_add(live, "indicators", json_object_new_object());
    }

    json_object *direct = inspect_direct_live(username);
    const char *direct_status = json_string(direct, "status");
    const char *final_status;

    if (strcmp(direct_status, "restricted") == 0)
        final_status = "restricted";
    else if (json_bool(live, "isLive") || strcmp(direct_status, "live") == 0)
        final_status = "live";
    else
        final_status = *direct_status ? direct_status : "technical_error";

    char timestamp[64];
    timestamp_now(timestamp, sizeof(timestamp));

    result = json_object_new_object();
    json_object_object_add(result, "username", json_object_new_string(username));
    json_object_object_add(result, "status", json_object_new_string(final_status));
    json_object_object_add(result, "isLive",
                           json_object_new_boolean(strcmp(final_status, "live") == 0 ||
                                                   strcmp(final_status, "restricted") == 0));
    json_object_object_add(result, "detectionMethod",
                           json_object_new_string(strcmp(final_status, "restricted") == 0
                                                      ? "account-live-restricted"
                                                      : json_string(live, "detectionMethod")));
    json_object_object_add(result, "isAgeRestricted",
                           json_object_new_boolean(strcmp(final_status, "restricted") == 0));

    json_object *reason = NULL;
    if (strcmp(final_status, "restricted") == 0 &&
        json_object_object_get_ex(direct, "reason", &reason))
        json_object_object_add(result, "ageRestrictionReason", json_object_get(reason));
    else
        json_object_object_add(result, "ageRestrictionReason", json_object_new_null());

    json_object *indicators = NULL;
    if (json_object_object_get_ex(live, "indicators", &indicators))
        json_object_object_add(result, "indicators", json_object_get(indicators));
    else
        json_object_object_add(result, "indicators", json_object_new_object());

    json_object_object_add(result, "bannerClosed", json_object_new_boolean(banner_closed));
    json_object_object_add(result, "pageFullyLoaded", json_object_new_boolean(page_ready));
    json_object_object_add(result, "timestamp", json_object_new_string(timestamp));
    json_object_object_add(result, "version", json_object_new_string("2.1"));

    puts(json_object_to_json_string_ext(result, JSON_C_TO_STRING_PRETTY));

    int exit_code = strcmp(final_status, "live") == 0 ? 0 :
                    (strcmp(final_status, "offline") == 0 ||
                     strcmp(final_status, "restricted") == 0 ? 1 : 2);

    json_object_put(result);
    json_object_put(live);
    if (direct)
        json_object_put(direct);
    close_browser();
    return exit_code;
}

int main(int argc, char **argv)
{
    char username[256];

    if (argc < 2 || !normalize_username(argv[1], username, sizeof(username))) {
        fprintf(stderr, "Usage: node tiktok-check-profile.js <username>\n");
        fprintf(stderr, "Invalid username\n");
        return 64;
    }

    srand((unsigned int)(time(NULL) ^ getpid()));

    if (curl_global_init(CURL_GLOBAL_DEFAULT) != CURLE_OK) {
        emit_dependency_error("Unable to initialize the HTTP client");
        return 2;
    }

    curl_handle = curl_easy_init();
    if (!curl_handle) {
        curl_global_cleanup();
        emit_dependency_error("Unable to initialize the HTTP client");
        return 2;
    }

    int exit_code = run_check(username);

    if (curl_handle)
        curl_easy_cleanup(curl_handle);
    curl_global_cleanup();
    return exit_code;
}
