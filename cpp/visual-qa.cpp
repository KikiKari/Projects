// abstraction-provenance: {"artifact_sha256": "fb7dfe541b43d0e2e39033192aa77856f30a94cb53680057c037f1c10e5cd3ef", "source_sha256": "022885dd1cc9ffce3391c5884aff0801c07f1a1b0c1a09c24385e6c697ba1a3b", "target_language": "cpp"}
// visual-qa.mjs — portiert nach cpp
// Quelle: javascript, Onboarding@main:scripts/visual-qa.mjs
// Erzeugt: 2026-12-21 durch ABSTRACTIONS_MANAGER.py

#include <curl/curl.h>
#include <nlohmann/json.hpp>

#include <algorithm>
#include <chrono>
#include <csignal>
#include <cstdint>
#include <filesystem>
#include <fstream>
#include <iostream>
#include <optional>
#include <string>
#include <thread>
#include <vector>

#include <arpa/inet.h>
#include <netinet/in.h>
#include <sys/socket.h>
#include <sys/types.h>
#include <sys/wait.h>
#include <unistd.h>

using json = nlohmann::json;
using namespace std::chrono_literals;

/**
 * Visual-QA-Tool der Sandbox — rendert eine laufende Seite in echten Browsern
 * bei mehreren Auflösungen und legt Screenshots ab, damit Claude das Ergebnis
 * SELBST betrachten kann, bevor es weiterverwendet wird.
 *
 * Warum echtes Chrome: Der Playwright-Bundle-Chromium hat keine proprietären
 * Codecs (H.264/AAC) → Videos bleiben schwarz. Google Chrome Stable
 * dekodiert die MP4-Hero-Videos korrekt.
 *
 * Nutzung:
 *   xvfb-run -a visual-qa [URL] [--engines chrome,firefox,webkit]
 *     [--out <dir>] [--click "<aria-name>"] [--wait <ms>] [--full]
 *
 * Auflösungen: Desktop 1920x1080 & 1366x768, Laptop 1440x900,
 *              Tablet 1024x768, Mobile 390x844 (iPhone-Klasse).
 */

struct Resolution {
    std::string name;
    int width;
    int height;
};

struct EngineProcess {
    pid_t pid = -1;
    int port = 0;
};

struct WebDriverSession {
    std::string baseUrl;
    std::string sessionId;
};

static size_t curlWrite(char* data, size_t size, size_t count, void* userdata) {
    auto* output = static_cast<std::string*>(userdata);
    output->append(data, size * count);
    return size * count;
}

static std::string httpRequest(const std::string& url,
                               const std::string& method,
                               const std::optional<json>& body = std::nullopt) {
    CURL* curl = curl_easy_init();
    if (!curl) {
        throw std::runtime_error("Konnte HTTP-Client nicht initialisieren");
    }

    std::string response;
    struct curl_slist* headers = nullptr;
    headers = curl_slist_append(headers, "Content-Type: application/json");

    curl_easy_setopt(curl, CURLOPT_URL, url.c_str());
    curl_easy_setopt(curl, CURLOPT_CUSTOMREQUEST, method.c_str());
    curl_easy_setopt(curl, CURLOPT_HTTPHEADER, headers);
    curl_easy_setopt(curl, CURLOPT_WRITEFUNCTION, curlWrite);
    curl_easy_setopt(curl, CURLOPT_WRITEDATA, &response);
    curl_easy_setopt(curl, CURLOPT_CONNECTTIMEOUT_MS, 1000L);
    curl_easy_setopt(curl, CURLOPT_TIMEOUT_MS, 65000L);

    std::string bodyText;
    if (body) {
        bodyText = body->dump();
        curl_easy_setopt(curl, CURLOPT_POSTFIELDS, bodyText.c_str());
    }

    const CURLcode result = curl_easy_perform(curl);
    long status = 0;
    curl_easy_getinfo(curl, CURLINFO_RESPONSE_CODE, &status);
    curl_slist_free_all(headers);
    curl_easy_cleanup(curl);

    if (result != CURLE_OK) {
        throw std::runtime_error(curl_easy_strerror(result));
    }

    json parsed;
    try {
        parsed = response.empty() ? json::object() : json::parse(response);
    } catch (...) {
        throw std::runtime_error("Ungültige Antwort vom WebDriver");
    }

    if (status >= 400 || (parsed.contains("value") && parsed["value"].is_object() &&
                          parsed["value"].contains("error"))) {
        std::string message = "WebDriver-Fehler";
        if (parsed.contains("value") && parsed["value"].is_object() &&
            parsed["value"].contains("message") && parsed["value"]["message"].is_string()) {
            message = parsed["value"]["message"].get<std::string>();
        } else if (parsed.contains("message") && parsed["message"].is_string()) {
            message = parsed["message"].get<std::string>();
        }
        throw std::runtime_error(message);
    }
    return response.empty() ? json::object() : parsed;
}

static json requestJson(const std::string& url,
                        const std::string& method,
                        const std::optional<json>& body = std::nullopt) {
    const std::string response = httpRequest(url, method, body);
    return response.empty() ? json::object() : json::parse(response);
}

static int reservePort() {
    const int sock = socket(AF_INET, SOCK_STREAM, 0);
    if (sock < 0) {
        throw std::runtime_error("Konnte keinen Port reservieren");
    }

    sockaddr_in address{};
    address.sin_family = AF_INET;
    address.sin_addr.s_addr = htonl(INADDR_LOOPBACK);
    address.sin_port = 0;

    if (bind(sock, reinterpret_cast<sockaddr*>(&address), sizeof(address)) < 0) {
        close(sock);
        throw std::runtime_error("Konnte keinen Port reservieren");
    }

    socklen_t length = sizeof(address);
    if (getsockname(sock, reinterpret_cast<sockaddr*>(&address), &length) < 0) {
        close(sock);
        throw std::runtime_error("Konnte keinen Port ermitteln");
    }

    const int port = ntohs(address.sin_port);
    close(sock);
    return port;
}

static EngineProcess launchDriver(const std::string& engine) {
    const int port = reservePort();
    const pid_t pid = fork();

    if (pid < 0) {
        throw std::runtime_error("Konnte WebDriver nicht starten");
    }

    if (pid == 0) {
        const std::string portText = std::to_string(port);
        if (engine == "chrome") {
            execlp("chromedriver", "chromedriver", "--port", portText.c_str(),
                   "--allowed-ips=127.0.0.1", static_cast<char*>(nullptr));
        } else if (engine == "firefox") {
            execlp("geckodriver", "geckodriver", "--host", "127.0.0.1",
                   "--port", portText.c_str(), static_cast<char*>(nullptr));
        } else {
            execlp("safaridriver", "safaridriver", "-p", portText.c_str(),
                   static_cast<char*>(nullptr));
        }
        _exit(127);
    }

    EngineProcess process{pid, port};
    const std::string statusUrl = "http://127.0.0.1:" + std::to_string(port) + "/status";

    for (int attempt = 0; attempt < 100; ++attempt) {
        int status = 0;
        if (waitpid(pid, &status, WNOHANG) == pid) {
            throw std::runtime_error("WebDriver-Prozess konnte nicht gestartet werden");
        }
        try {
            requestJson(statusUrl, "GET");
            return process;
        } catch (...) {
            std::this_thread::sleep_for(100ms);
        }
    }

    kill(pid, SIGTERM);
    waitpid(pid, nullptr, 0);
    throw std::runtime_error("Zeitüberschreitung beim Starten des WebDrivers");
}

static void stopDriver(EngineProcess& process) {
    if (process.pid > 0) {
        kill(process.pid, SIGTERM);
        waitpid(process.pid, nullptr, 0);
        process.pid = -1;
    }
}

static std::optional<std::string> environmentValue(const char* first, const char* second) {
    const char* value = std::getenv(first);
    if (!value || !*value) {
        value = std::getenv(second);
    }
    if (!value || !*value) {
        return std::nullopt;
    }
    return std::string(value);
}

static std::string createSession(const std::string& engine,
                                 const EngineProcess& process,
                                 const std::optional<std::string>& proxy) {
    json capabilities;
    if (engine == "chrome") {
        std::vector<std::string> args = {
            "--autoplay-policy=no-user-gesture-required",
            "--no-sandbox"
        };

        if (proxy) {
            args.push_back("--proxy-server=" + *proxy);
            args.push_back("--proxy-bypass-list=localhost;127.0.0.1;::1");
            args.push_back("--ssl-version-max=tls1.2");
        }

        std::string chromePath = "/usr/bin/google-chrome-stable";
        if (!std::filesystem::exists(chromePath)) {
            chromePath = "/usr/bin/google-chrome";
        }

        capabilities = {
            {"browserName", "chrome"},
            {"goog:chromeOptions", {
                {"binary", chromePath},
                {"args", args}
            }}
        };
    } else if (engine == "firefox") {
        capabilities = {{"browserName", "firefox"}};
    } else {
        capabilities = {{"browserName", "safari"}};
    }

    const std::string base = "http://127.0.0.1:" + std::to_string(process.port);
    json response = requestJson(base + "/session", "POST",
                                json{{"capabilities", {{"alwaysMatch", capabilities}}}});

    std::string id;
    if (response.contains("value") && response["value"].is_object() &&
        response["value"].contains("sessionId")) {
        id = response["value"]["sessionId"].get<std::string>();
    } else if (response.contains("sessionId")) {
        id = response["sessionId"].get<std::string>();
    }

    if (id.empty()) {
        throw std::runtime_error("WebDriver hat keine Session-ID zurückgegeben");
    }
    return id;
}

static std::string sessionUrl(const WebDriverSession& session, const std::string& endpoint) {
    return session.baseUrl + "/session/" + session.sessionId + endpoint;
}

static json executeScript(const WebDriverSession& session,
                          const std::string& script,
                          const json& args = json::array()) {
    json response = requestJson(sessionUrl(session, "/execute/sync"), "POST",
                                json{{"script", script}, {"args", args}});
    return response.value("value", json());
}

static std::string base64Decode(const std::string& input) {
    static const std::string alphabet =
        "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/";
    std::string output;
    int value = 0;
    int bits = -8;

    for (unsigned char c : input) {
        if (c == '=') {
            break;
        }
        const auto position = alphabet.find(static_cast<char>(c));
        if (position == std::string::npos) {
            continue;
        }
        value = (value << 6) + static_cast<int>(position);
        bits += 6;
        if (bits >= 0) {
            output.push_back(static_cast<char>((value >> bits) & 0xFF));
            bits -= 8;
        }
    }
    return output;
}

static std::string padEnd(const std::string& value, size_t width) {
    if (value.size() >= width) {
        return value;
    }
    return value + std::string(width - value.size(), ' ');
}

static void waitForNetworkIdle(const WebDriverSession& session) {
    const auto deadline = std::chrono::steady_clock::now() + 60s;
    const std::string script =
        "const now=performance.now();"
        "const entries=performance.getEntriesByType('resource');"
        "let last=0;"
        "for(const e of entries) last=Math.max(last,e.responseEnd||e.startTime||0);"
        "return document.readyState==='complete' && now-last>=500;";

    while (std::chrono::steady_clock::now() < deadline) {
        try {
            if (executeScript(session, script).is_boolean() &&
                executeScript(session, script).get<bool>()) {
                return;
            }
        } catch (...) {
            // Navigation kann während des Wartens noch im Gange sein.
        }
        std::this_thread::sleep_for(100ms);
    }
}

static void setViewport(const WebDriverSession& session, int width, int height) {
    requestJson(sessionUrl(session, "/window/rect"), "POST",
                json{{"width", width}, {"height", height}});
}

static void navigate(const WebDriverSession& session, const std::string& url) {
    requestJson(sessionUrl(session, "/timeouts"), "POST",
                json{{"pageLoad", 60000}});
    requestJson(sessionUrl(session, "/url"), "POST", json{{"url", url}});
    waitForNetworkIdle(session);
}

static void clickButtonByName(const WebDriverSession& session, const std::string& name) {
    const std::string script =
        "const wanted=String(arguments[0]).trim();"
        "const buttons=Array.from(document.querySelectorAll("
        "'button,[role=\"button\"],input[type=\"button\"],input[type=\"submit\"]'));"
        "const el=buttons.find(e=>{"
        "const label=e.getAttribute('aria-label')||e.getAttribute('title')||"
        "(e.innerText||e.value||'');"
        "return label.trim().includes(wanted);"
        "});"
        "if(!el) throw new Error('No button found with accessible name: '+wanted);"
        "el.click(); return true;";
    executeScript(session, script, json::array({name}));
}

static std::optional<std::string> getPhase(const WebDriverSession& session) {
    json value = executeScript(
        session,
        "const e=document.querySelector('[data-pond-phase]');"
        "return e ? e.getAttribute('data-pond-phase') : null;");
    if (value.is_null()) {
        return std::nullopt;
    }
    return value.get<std::string>();
}

static void takeScreenshot(const WebDriverSession& session,
                           const std::filesystem::path& file,
                           bool full,
                           int viewportWidth,
                           int viewportHeight) {
    if (full) {
        json dimensions = executeScript(
            session,
            "return {width:Math.max(document.documentElement.scrollWidth,"
            "document.body?document.body.scrollWidth:0),"
            "height:Math.max(document.documentElement.scrollHeight,"
            "document.body?document.body.scrollHeight:0)};");
        const int width = std::max(viewportWidth, dimensions.value("width", viewportWidth));
        const int height = std::max(viewportHeight, dimensions.value("height", viewportHeight));
        setViewport(session, width, height);
        std::this_thread::sleep_for(200ms);
    }

    json response = requestJson(sessionUrl(session, "/screenshot"), "GET");
    if (!response.contains("value") || !response["value"].is_string()) {
        throw std::runtime_error("WebDriver hat keinen Screenshot zurückgegeben");
    }

    const std::string image = base64Decode(response["value"].get<std::string>());
    std::ofstream output(file, std::ios::binary);
    if (!output) {
        throw std::runtime_error("Screenshot-Datei konnte nicht geschrieben werden: " + file.string());
    }
    output.write(image.data(), static_cast<std::streamsize>(image.size()));
    if (!output) {
        throw std::runtime_error("Screenshot-Datei konnte nicht geschrieben werden: " + file.string());
    }
}

static void closeSession(const WebDriverSession& session) {
    try {
        requestJson(sessionUrl(session, ""), "DELETE");
    } catch (...) {
    }
}

int main(int argc, char* argv[]) {
    curl_global_init(CURL_GLOBAL_DEFAULT);

    std::vector<std::string> args;
    for (int i = 1; i < argc; ++i) {
        args.emplace_back(argv[i]);
    }

    std::vector<std::string> positional;
    for (const auto& arg : args) {
        if (arg.rfind("--", 0) != 0) {
            positional.push_back(arg);
        }
    }

    auto flag = [&args](const std::string& name, const std::string& defaultValue) {
        const std::string wanted = "--" + name;
        for (size_t i = 0; i < args.size(); ++i) {
            if (args[i] == wanted && i + 1 < args.size() &&
                args[i + 1].rfind("--", 0) != 0) {
                return args[i + 1];
            }
        }
        return defaultValue;
    };

    auto has = [&args](const std::string& name) {
        const std::string wanted = "--" + name;
        return std::find(args.begin(), args.end(), wanted) != args.end();
    };

    const std::string url = positional.empty() ? "http://localhost:3000" : positional[0];
    const std::filesystem::path outputDir = flag("out", "/tmp/visual-qa");

    int waitMilliseconds = 3500;
    try {
        waitMilliseconds = std::stoi(flag("wait", "3500"));
    } catch (...) {
        waitMilliseconds = 0;
    }

    const std::optional<std::string> clickName =
        has("click") ? std::optional<std::string>(flag("click", "")) : std::nullopt;
    const bool full = has("full");

    std::vector<std::string> engines;
    const std::string engineValue = flag("engines", "chrome");
    size_t start = 0;
    while (true) {
        const size_t comma = engineValue.find(',', start);
        std::string item = engineValue.substr(start, comma == std::string::npos
                                                         ? std::string::npos
                                                         : comma - start);
        const size_t first = item.find_first_not_of(" \t\n\r");
        const size_t last = item.find_last_not_of(" \t\n\r");
        if (first != std::string::npos) {
            engines.push_back(item.substr(first, last - first + 1));
        }
        if (comma == std::string::npos) {
            break;
        }
        start = comma + 1;
    }

    const std::vector<Resolution> resolutions = {
        {"desktop-1920", 1920, 1080},
        {"desktop-1366", 1366, 768},
        {"laptop-1440", 1440, 900},
        {"tablet-1024", 1024, 768},
        {"mobile-390", 390, 844}
    };

    const auto proxy = environmentValue("HTTPS_PROXY", "https_proxy");
    size_t screenshotCount = 0;

    try {
        std::filesystem::create_directories(outputDir);
    } catch (const std::exception& error) {
        std::cerr << error.what() << '\n';
        curl_global_cleanup();
        return 1;
    }

    for (const auto& engine : engines) {
        EngineProcess process;
        try {
            if (engine != "chrome" && engine != "firefox" && engine != "webkit") {
                throw std::runtime_error("Unbekannte Engine: " + engine);
            }
            process = launchDriver(engine);
        } catch (const std::exception& error) {
            std::cerr << "[" << engine << "] Start fehlgeschlagen: "
                      << error.what() << '\n';
            stopDriver(process);
            continue;
        }

        for (const auto& resolution : resolutions) {
            std::optional<WebDriverSession> session;
            try {
                const std::string base =
                    "http://127.0.0.1:" + std::to_string(process.port);
                session = WebDriverSession{
                    base,
                    createSession(engine, process, proxy)
                };

                setViewport(*session, resolution.width, resolution.height);
                navigate(*session, url);
                std::this_thread::sleep_for(
                    std::chrono::milliseconds(std::max(0, waitMilliseconds)));

                if (clickName) {
                    try {
                        clickButtonByName(*session, *clickName);
                        std::this_thread::sleep_for(2000ms);
                    } catch (const std::exception& error) {
                        std::cerr << "[" << engine << "/" << resolution.name
                                  << "] Klick '" << *clickName
                                  << "' fehlgeschlagen: " << error.what() << '\n';
                    }
                }

                const std::filesystem::path file =
                    outputDir / (engine + "-" + resolution.name + ".png");
                takeScreenshot(*session, file, full,
                               resolution.width, resolution.height);

                std::optional<std::string> phase;
                try {
                    phase = getPhase(*session);
                } catch (...) {
                }

                std::cout << "OK  " << padEnd(engine, 8) << " "
                          << padEnd(resolution.name, 13) << " phase="
                          << (phase ? *phase : "-") << "  " << file.string() << '\n';
                ++screenshotCount;
            } catch (const std::exception& error) {
                std::cerr << "ERR " << engine << "/" << resolution.name
                          << ": " << error.what() << '\n';
            }

            if (session) {
                closeSession(*session);
            }
        }

        stopDriver(process);
    }

    std::cout << "\n" << screenshotCount << " Screenshots in "
              << outputDir.string() << '\n';

    curl_global_cleanup();
    return 0;
}
