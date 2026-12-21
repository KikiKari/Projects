// abstraction-provenance: {"artifact_sha256": "9373eda3976142672a89b50e51b8d4add131949534e7e145a9dd6735d8db231d", "source_sha256": "022885dd1cc9ffce3391c5884aff0801c07f1a1b0c1a09c24385e6c697ba1a3b", "target_language": "c"}
// visual-qa.mjs — portiert nach c
// Quelle: javascript, Onboarding@main:scripts/visual-qa.mjs
// Erzeugt: 2026-12-21 durch ABSTRACTIONS_MANAGER.py

#include <curl/curl.h>
#include <json-c/json.h>

#include <errno.h>
#include <fcntl.h>
#include <signal.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/stat.h>
#include <sys/types.h>
#include <sys/wait.h>
#include <time.h>
#include <unistd.h>

#define MAX_ENGINES 16
#define MAX_PATH_LEN 4096

typedef struct {
    char *data;
    size_t length;
} Buffer;

typedef struct {
    const char *name;
    int width;
    int height;
} Resolution;

static const Resolution resolutions[] = {
    {"desktop-1920", 1920, 1080},
    {"desktop-1366", 1366, 768},
    {"laptop-1440", 1440, 900},
    {"tablet-1024", 1024, 768},
    {"mobile-390", 390, 844}
};

static size_t receive_data(void *contents, size_t size, size_t count, void *user_data) {
    size_t amount = size * count;
    Buffer *buffer = (Buffer *)user_data;
    char *next = realloc(buffer->data, buffer->length + amount + 1);
    if (!next) {
        return 0;
    }
    buffer->data = next;
    memcpy(buffer->data + buffer->length, contents, amount);
    buffer->length += amount;
    buffer->data[buffer->length] = '\0';
    return amount;
}

static json_object *request(const char *base, const char *method, const char *path,
                            json_object *body, char *error, size_t error_size) {
    CURL *curl = curl_easy_init();
    if (!curl) {
        snprintf(error, error_size, "curl initialization failed");
        return NULL;
    }

    char url[MAX_PATH_LEN * 2];
    snprintf(url, sizeof(url), "%s%s", base, path);

    Buffer buffer = {0};
    struct curl_slist *headers = NULL;
    headers = curl_slist_append(headers, "Content-Type: application/json");
    curl_easy_setopt(curl, CURLOPT_URL, url);
    curl_easy_setopt(curl, CURLOPT_HTTPHEADER, headers);
    curl_easy_setopt(curl, CURLOPT_WRITEFUNCTION, receive_data);
    curl_easy_setopt(curl, CURLOPT_WRITEDATA, &buffer);
    curl_easy_setopt(curl, CURLOPT_TIMEOUT, 70L);
    curl_easy_setopt(curl, CURLOPT_NOSIGNAL, 1L);

    if (strcmp(method, "POST") == 0) {
        curl_easy_setopt(curl, CURLOPT_POST, 1L);
        if (body) {
            curl_easy_setopt(curl, CURLOPT_POSTFIELDS, json_object_to_json_string(body));
        } else {
            curl_easy_setopt(curl, CURLOPT_POSTFIELDS, "{}");
        }
    } else if (strcmp(method, "DELETE") == 0) {
        curl_easy_setopt(curl, CURLOPT_CUSTOMREQUEST, "DELETE");
    } else if (strcmp(method, "GET") != 0) {
        curl_easy_setopt(curl, CURLOPT_CUSTOMREQUEST, method);
        if (body) {
            curl_easy_setopt(curl, CURLOPT_POSTFIELDS, json_object_to_json_string(body));
        }
    }

    CURLcode result = curl_easy_perform(curl);
    long status = 0;
    curl_easy_getinfo(curl, CURLINFO_RESPONSE_CODE, &status);

    if (result != CURLE_OK) {
        snprintf(error, error_size, "%s", curl_easy_strerror(result));
        curl_slist_free_all(headers);
        curl_easy_cleanup(curl);
        free(buffer.data);
        return NULL;
    }

    json_object *response = buffer.data
        ? json_tokener_parse(buffer.data)
        : json_object_new_object();

    if (!response) {
        snprintf(error, error_size, "Invalid WebDriver response (HTTP %ld)", status);
    } else if (status >= 400) {
        json_object *value = NULL;
        json_object *message = NULL;
        const char *text = "WebDriver request failed";
        if (json_object_object_get_ex(response, "value", &value) &&
            json_object_object_get_ex(value, "message", &message)) {
            text = json_object_get_string(message);
        }
        snprintf(error, error_size, "%s", text);
        json_object_put(response);
        response = NULL;
    } else {
        error[0] = '\0';
    }

    curl_slist_free_all(headers);
    curl_easy_cleanup(curl);
    free(buffer.data);
    return response;
}

static json_object *new_object(void) {
    return json_object_new_object();
}

static void add_string(json_object *object, const char *key, const char *value) {
    json_object_object_add(object, key, json_object_new_string(value ? value : ""));
}

static json_object *response_value(json_object *response) {
    json_object *value = NULL;
    if (response && json_object_object_get_ex(response, "value", &value)) {
        return value;
    }
    return NULL;
}

static void sleep_ms(int milliseconds) {
    if (milliseconds < 0) {
        milliseconds = 0;
    }
    struct timespec ts;
    ts.tv_sec = milliseconds / 1000;
    ts.tv_nsec = (long)(milliseconds % 1000) * 1000000L;
    nanosleep(&ts, NULL);
}

static int mkdir_recursive(const char *path) {
    char copy[MAX_PATH_LEN];
    if (strlen(path) >= sizeof(copy)) {
        return -1;
    }
    strcpy(copy, path);

    for (char *p = copy + 1; *p; p++) {
        if (*p == '/') {
            *p = '\0';
            if (mkdir(copy, 0777) != 0 && errno != EEXIST) {
                return -1;
            }
            *p = '/';
        }
    }
    if (mkdir(copy, 0777) != 0 && errno != EEXIST) {
        return -1;
    }
    return 0;
}

static char *trim(char *text) {
    while (*text == ' ' || *text == '\t' || *text == '\n' || *text == '\r') {
        text++;
    }
    size_t len = strlen(text);
    while (len > 0 &&
           (text[len - 1] == ' ' || text[len - 1] == '\t' ||
            text[len - 1] == '\n' || text[len - 1] == '\r')) {
        text[--len] = '\0';
    }
    return text;
}

static int decode_base64(const char *input, unsigned char **output, size_t *output_length) {
    static const signed char table[256] = {
        [0 ... 255] = -1,
        ['A'] = 0, ['B'] = 1, ['C'] = 2, ['D'] = 3, ['E'] = 4, ['F'] = 5,
        ['G'] = 6, ['H'] = 7, ['I'] = 8, ['J'] = 9, ['K'] = 10, ['L'] = 11,
        ['M'] = 12, ['N'] = 13, ['O'] = 14, ['P'] = 15, ['Q'] = 16, ['R'] = 17,
        ['S'] = 18, ['T'] = 19, ['U'] = 20, ['V'] = 21, ['W'] = 22, ['X'] = 23,
        ['Y'] = 24, ['Z'] = 25,
        ['a'] = 26, ['b'] = 27, ['c'] = 28, ['d'] = 29, ['e'] = 30, ['f'] = 31,
        ['g'] = 32, ['h'] = 33, ['i'] = 34, ['j'] = 35, ['k'] = 36, ['l'] = 37,
        ['m'] = 38, ['n'] = 39, ['o'] = 40, ['p'] = 41, ['q'] = 42, ['r'] = 43,
        ['s'] = 44, ['t'] = 45, ['u'] = 46, ['v'] = 47, ['w'] = 48, ['x'] = 49,
        ['y'] = 50, ['z'] = 51,
        ['0'] = 52, ['1'] = 53, ['2'] = 54, ['3'] = 55, ['4'] = 56,
        ['5'] = 57, ['6'] = 58, ['7'] = 59, ['8'] = 60, ['9'] = 61,
        ['+'] = 62, ['/'] = 63
    };

    size_t input_length = strlen(input);
    unsigned char *data = malloc(input_length * 3 / 4 + 4);
    if (!data) {
        return -1;
    }

    size_t out = 0;
    unsigned int bits = 0;
    int bit_count = 0;

    for (size_t i = 0; i < input_length; i++) {
        unsigned char c = (unsigned char)input[i];
        if (c == '=') {
            break;
        }
        if (c == '\n' || c == '\r' || c == ' ' || c == '\t') {
            continue;
        }
        if (table[c] < 0) {
            free(data);
            return -1;
        }
        bits = (bits << 6) | (unsigned int)table[c];
        bit_count += 6;
        if (bit_count >= 8) {
            bit_count -= 8;
            data[out++] = (unsigned char)((bits >> bit_count) & 0xff);
        }
    }

    *output = data;
    *output_length = out;
    return 0;
}

static pid_t start_driver(const char *engine, int port) {
    pid_t pid = fork();
    if (pid != 0) {
        return pid;
    }

    int nullfd = open("/dev/null", O_RDWR);
    if (nullfd >= 0) {
        dup2(nullfd, STDOUT_FILENO);
        dup2(nullfd, STDERR_FILENO);
        close(nullfd);
    }

    char port_text[32];
    snprintf(port_text, sizeof(port_text), "%d", port);

    if (strcmp(engine, "chrome") == 0) {
        char argument[64];
        snprintf(argument, sizeof(argument), "--port=%d", port);
        execlp("chromedriver", "chromedriver", argument, "--allowed-ips=127.0.0.1", (char *)NULL);
    } else if (strcmp(engine, "firefox") == 0) {
        execlp("geckodriver", "geckodriver", "--host", "127.0.0.1",
               "--port", port_text, (char *)NULL);
    } else {
        execlp("safaridriver", "safaridriver", "-p", port_text, (char *)NULL);
    }

    _exit(127);
}

static int wait_for_driver(const char *base, pid_t pid) {
    for (int i = 0; i < 100; i++) {
        if (waitpid(pid, NULL, WNOHANG) == pid) {
            return 0;
        }
        char error[512];
        json_object *response = request(base, "GET", "/status", NULL, error, sizeof(error));
        if (response) {
            json_object_put(response);
            return 1;
        }
        sleep_ms(200);
    }
    return 0;
}

static json_object *create_session(const char *base, const char *engine,
                                   const char *proxy, char *error, size_t error_size) {
    json_object *root = new_object();
    json_object *caps = new_object();
    json_object *always = new_object();
    json_object *options = new_object();

    if (strcmp(engine, "chrome") == 0) {
        add_string(always, "browserName", "chrome");
        add_string(options, "binary", "/usr/bin/google-chrome-stable");

        json_object *args = json_object_new_array();
        json_object_array_add(args, json_object_new_string("--autoplay-policy=no-user-gesture-required"));
        json_object_array_add(args, json_object_new_string("--no-sandbox"));
        if (proxy && *proxy) {
            json_object_array_add(args, json_object_new_string("--ssl-version-max=tls1.2"));

            json_object *proxy_config = new_object();
            add_string(proxy_config, "proxyType", "manual");
            add_string(proxy_config, "httpProxy", proxy);
            add_string(proxy_config, "sslProxy", proxy);
            json_object *bypass = json_object_new_array();
            json_object_array_add(bypass, json_object_new_string("localhost"));
            json_object_array_add(bypass, json_object_new_string("127.0.0.1"));
            json_object_array_add(bypass, json_object_new_string("::1"));
            json_object_object_add(proxy_config, "noProxy", bypass);
            json_object_object_add(always, "proxy", proxy_config);
        }
        json_object_object_add(options, "args", args);
        json_object_object_add(always, "goog:chromeOptions", options);
    } else if (strcmp(engine, "firefox") == 0) {
        add_string(always, "browserName", "firefox");
    } else {
        add_string(always, "browserName", "safari");
    }

    json_object_object_add(caps, "alwaysMatch", always);
    json_object_object_add(root, "capabilities", caps);

    json_object *response = request(base, "POST", "/session", root, error, error_size);
    json_object_put(root);
    return response;
}

static int set_viewport(const char *base, const char *session, int width, int height,
                        char *error, size_t error_size) {
    char path[512];
    snprintf(path, sizeof(path), "/session/%s/window/rect", session);
    json_object *body = new_object();
    json_object_object_add(body, "width", json_object_new_int(width));
    json_object_object_add(body, "height", json_object_new_int(height));
    json_object *response = request(base, "POST", path, body, error, error_size);
    json_object_put(body);
    if (!response) {
        return 0;
    }
    json_object_put(response);
    return 1;
}

static int navigate(const char *base, const char *session, const char *url,
                    char *error, size_t error_size) {
    char path[512];
    snprintf(path, sizeof(path), "/session/%s/url", session);
    json_object *body = new_object();
    add_string(body, "url", url);
    json_object *response = request(base, "POST", path, body, error, error_size);
    json_object_put(body);
    if (!response) {
        return 0;
    }
    json_object_put(response);
    return 1;
}

static json_object *execute_script(const char *base, const char *session, const char *script,
                                   char *error, size_t error_size) {
    char path[512];
    snprintf(path, sizeof(path), "/session/%s/execute/sync", session);
    json_object *body = new_object();
    add_string(body, "script", script);
    json_object_object_add(body, "args", json_object_new_array());
    json_object *response = request(base, "POST", path, body, error, error_size);
    json_object_put(body);
    return response;
}

static int click_button(const char *base, const char *session, const char *name,
                        char *error, size_t error_size) {
    const char *script =
        "const wanted=arguments[0];"
        "const buttons=[...document.querySelectorAll('button,[role=\"button\"]')];"
        "const norm=s=>(s||'').replace(/\\s+/g,' ').trim();"
        "const b=buttons.find(e=>{"
        "const n=norm(e.getAttribute('aria-label'))||norm(e.innerText)||norm(e.getAttribute('title'));"
        "return n.toLowerCase().includes(wanted.toLowerCase());"
        "});"
        "if(!b) return false; b.click(); return true;";

    char path[512];
    snprintf(path, sizeof(path), "/session/%s/execute/sync", session);
    json_object *body = new_object();
    add_string(body, "script", script);
    json_object *args = json_object_new_array();
    json_object_array_add(args, json_object_new_string(name));
    json_object_object_add(body, "args", args);
    json_object *response = request(base, "POST", path, body, error, error_size);
    json_object_put(body);
    if (!response) {
        return 0;
    }

    json_object *value = response_value(response);
    int clicked = value && json_object_get_boolean(value);
    json_object_put(response);
    if (!clicked && error[0] == '\0') {
        snprintf(error, error_size, "button not found");
    }
    return clicked;
}

static char *get_phase(const char *base, const char *session) {
    char error[512];
    json_object *response = execute_script(
        base, session,
        "const e=document.querySelector('[data-pond-phase]');"
        "return e ? e.getAttribute('data-pond-phase') : null;",
        error, sizeof(error));
    if (!response) {
        return NULL;
    }

    json_object *value = response_value(response);
    char *phase = NULL;
    if (value && json_object_get_type(value) == json_type_string) {
        phase = strdup(json_object_get_string(value));
    }
    json_object_put(response);
    return phase;
}

static int save_screenshot(const char *base, const char *session, const char *engine,
                           const char *file, int full, char *error, size_t error_size) {
    char path[512];
    json_object *response = NULL;

    if (full && strcmp(engine, "chrome") == 0) {
        snprintf(path, sizeof(path), "/session/%s/goog/cdp/execute", session);
        json_object *body = new_object();
        add_string(body, "cmd", "Page.captureScreenshot");
        json_object *params = new_object();
        json_object_object_add(params, "captureBeyondViewport", json_object_new_boolean(1));
        json_object_object_add(params, "fromSurface", json_object_new_boolean(1));
        json_object_object_add(body, "params", params);
        response = request(base, "POST", path, body, error, error_size);
        json_object_put(body);
    } else {
        if (full) {
            json_object *resize = execute_script(
                base, session,
                "const w=Math.max(document.documentElement.scrollWidth,document.body.scrollWidth,"
                "document.documentElement.clientWidth);"
                "const h=Math.max(document.documentElement.scrollHeight,document.body.scrollHeight,"
                "document.documentElement.clientHeight);"
                "window.resizeTo(w,h); return [w,h];",
                error, error_size);
            if (resize) {
                json_object_put(resize);
            }
        }
        snprintf(path, sizeof(path), "/session/%s/screenshot", session);
        response = request(base, "GET", path, NULL, error, error_size);
    }

    if (!response) {
        return 0;
    }

    json_object *value = response_value(response);
    json_object *data_object = NULL;
    const char *encoded = NULL;

    if (value && json_object_get_type(value) == json_type_string) {
        encoded = json_object_get_string(value);
    } else if (value && json_object_object_get_ex(value, "data", &data_object) &&
               json_object_get_type(data_object) == json_type_string) {
        encoded = json_object_get_string(data_object);
    }

    if (!encoded) {
        snprintf(error, error_size, "Screenshot data missing from WebDriver response");
        json_object_put(response);
        return 0;
    }

    unsigned char *image = NULL;
    size_t image_length = 0;
    if (decode_base64(encoded, &image, &image_length) != 0) {
        snprintf(error, error_size, "Could not decode screenshot");
        json_object_put(response);
        return 0;
    }

    FILE *output = fopen(file, "wb");
    if (!output) {
        snprintf(error, error_size, "%s", strerror(errno));
        free(image);
        json_object_put(response);
        return 0;
    }
    size_t written = fwrite(image, 1, image_length, output);
    fclose(output);
    free(image);
    json_object_put(response);

    if (written != image_length) {
        snprintf(error, error_size, "Could not write screenshot");
        return 0;
    }
    return 1;
}

static void close_session(const char *base, const char *session) {
    char path[512];
    char error[512];
    snprintf(path, sizeof(path), "/session/%s", session);
    json_object *response = request(base, "DELETE", path, NULL, error, sizeof(error));
    if (response) {
        json_object_put(response);
    }
}

static void usage_error(const char *engine, const char *message) {
    fprintf(stderr, "[%s] %s\n", engine, message);
}

int main(int argc, char **argv) {
    const char *url = "http://localhost:3000";
    const char *out = "/tmp/visual-qa";
    const char *click = NULL;
    const char *engines_option = "chrome";
    int wait_time = 3500;
    int full = 0;

    char *positional[MAX_ENGINES];
    int positional_count = 0;

    for (int i = 1; i < argc; i++) {
        if (strncmp(argv[i], "--", 2) != 0) {
            if (positional_count < MAX_ENGINES) {
                positional[positional_count++] = argv[i];
            }
            continue;
        }

        if (strcmp(argv[i], "--full") == 0) {
            full = 1;
            continue;
        }

        const char *value = NULL;
        if (i + 1 < argc && strncmp(argv[i + 1], "--", 2) != 0) {
            value = argv[++i];
        }
        if (strcmp(argv[i - (value ? 1 : 0)], "--out") == 0 && value) {
            out = value;
        } else if (strcmp(argv[i - (value ? 1 : 0)], "--wait") == 0 && value) {
            char *end = NULL;
            long parsed = strtol(value, &end, 10);
            if (end != value) {
                wait_time = (int)parsed;
            } else {
                wait_time = 0;
            }
        } else if (strcmp(argv[i - (value ? 1 : 0)], "--click") == 0 && value) {
            click = value;
        } else if (strcmp(argv[i - (value ? 1 : 0)], "--engines") == 0 && value) {
            engines_option = value;
        }
    }

    if (positional_count > 0) {
        url = positional[0];
    }

    if (mkdir_recursive(out) != 0) {
        fprintf(stderr, "Could not create output directory %s: %s\n", out, strerror(errno));
        return 1;
    }

    char *engines_copy = strdup(engines_option);
    if (!engines_copy) {
        return 1;
    }

    char *engines[MAX_ENGINES];
    int engine_count = 0;
    char *saveptr = NULL;
    for (char *token = strtok_r(engines_copy, ",", &saveptr);
         token && engine_count < MAX_ENGINES;
         token = strtok_r(NULL, ",", &saveptr)) {
        engines[engine_count++] = strdup(trim(token));
    }

    curl_global_init(CURL_GLOBAL_DEFAULT);
    const char *proxy = getenv("HTTPS_PROXY");
    if (!proxy || !*proxy) {
        proxy = getenv("https_proxy");
    }
    if (proxy && !*proxy) {
        proxy = NULL;
    }

    int screenshot_count = 0;
    int next_port = 9515;

    for (int e = 0; e < engine_count; e++) {
        const char *engine = engines[e];
        if (strcmp(engine, "chrome") != 0 &&
            strcmp(engine, "firefox") != 0 &&
            strcmp(engine, "webkit") != 0) {
            char message[256];
            snprintf(message, sizeof(message), "Unbekannte Engine: %s", engine);
            usage_error(engine, message);
            continue;
        }

        int port = next_port++;
        pid_t driver_pid = start_driver(engine, port);
        if (driver_pid < 0) {
            usage_error(engine, "Could not start WebDriver");
            continue;
        }

        char base[128];
        snprintf(base, sizeof(base), "http://127.0.0.1:%d", port);

        if (!wait_for_driver(base, driver_pid)) {
            usage_error(engine, "Start fehlgeschlagen: WebDriver did not become ready");
            kill(driver_pid, SIGTERM);
            waitpid(driver_pid, NULL, 0);
            continue;
        }

        char error[1024] = {0};
        json_object *session_response =
            create_session(base, engine, proxy, error, sizeof(error));

        if (!session_response) {
            fprintf(stderr, "[%s] Start fehlgeschlagen: %s\n", engine,
                    error[0] ? error : "could not create browser session");
            kill(driver_pid, SIGTERM);
            waitpid(driver_pid, NULL, 0);
            continue;
        }

        json_object *value = response_value(session_response);
        json_object *session_id_object = NULL;
        const char *session_id = NULL;
        if (value) {
            json_object_object_get_ex(value, "sessionId", &session_id_object);
        }
        if (!session_id_object) {
            json_object_object_get_ex(session_response, "sessionId", &session_id_object);
        }
        if (session_id_object) {
            session_id = json_object_get_string(session_id_object);
        }

        char session_buffer[256];
        if (session_id) {
            snprintf(session_buffer, sizeof(session_buffer), "%s", session_id);
        } else {
            snprintf(error, sizeof(error), "WebDriver did not return a session ID");
            fprintf(stderr, "[%s] Start fehlgeschlagen: %s\n", engine, error);
            json_object_put(session_response);
            kill(driver_pid, SIGTERM);
            waitpid(driver_pid, NULL, 0);
            continue;
        }
        json_object_put(session_response);

        for (size_t r = 0; r < sizeof(resolutions) / sizeof(resolutions[0]); r++) {
            const Resolution *res = &resolutions[r];
            char location[512];
            snprintf(location, sizeof(location), "%s/%s-%s.png", out, engine, res->name);

            if (!set_viewport(base, session_buffer, res->width, res->height,
                              error, sizeof(error))) {
                fprintf(stderr, "ERR %s/%s: %s\n", engine, res->name, error);
                continue;
            }

            if (!navigate(base, session_buffer, url, error, sizeof(error))) {
                fprintf(stderr, "ERR %s/%s: %s\n", engine, res->name, error);
                continue;
            }

            sleep_ms(wait_time);

            if (click) {
                char click_error[1024] = {0};
                if (!click_button(base, session_buffer, click, click_error, sizeof(click_error))) {
                    fprintf(stderr, "[%s/%s] Klick '%s' fehlgeschlagen: %s\n",
                            engine, res->name, click, click_error);
                } else {
                    sleep_ms(2000);
                }
            }

            if (!save_screenshot(base, session_buffer, engine, location, full,
                                 error, sizeof(error))) {
                fprintf(stderr, "ERR %s/%s: %s\n", engine, res->name, error);
                continue;
            }

            char *phase = get_phase(base, session_buffer);
            printf("OK  %-8s %-13s phase=%s  %s\n",
                   engine, res->name, phase ? phase : "-", location);
            free(phase);
            screenshot_count++;
        }

        close_session(base, session_buffer);
        kill(driver_pid, SIGTERM);
        waitpid(driver_pid, NULL, 0);
    }

    printf("\n%d Screenshots in %s\n", screenshot_count, out);

    for (int i = 0; i < engine_count; i++) {
        free(engines[i]);
    }
    free(engines_copy);
    curl_global_cleanup();
    return 0;
}
