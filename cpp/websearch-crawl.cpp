// abstraction-provenance: {"artifact_sha256": "7c83347453a1b7e316af8bedc12491f2a190e506ecc0013e279b042f83649474", "source_sha256": "bc6d9d9211dbadb3ff2a952919516a799d4d9c3806f6937fd3693a9cb500f662", "target_language": "cpp"}
// websearch-crawl.sh — portiert nach cpp
// Quelle: shell, OpenClaw@gateway1:scripts/websearch-crawl.sh
// auch in: OpenClaw@gateway2:scripts/websearch-crawl.sh
// Erzeugt: 2026-12-21 durch ABSTRACTIONS_MANAGER.py

#include <curl/curl.h>

#include <chrono>
#include <cstdlib>
#include <filesystem>
#include <fstream>
#include <iostream>
#include <optional>
#include <pwd.h>
#include <sstream>
#include <string>
#include <thread>

namespace {

size_t appendResponse(char* data, size_t size, size_t count, void* destination) {
    const size_t bytes = size * count;
    static_cast<std::string*>(destination)->append(data, bytes);
    return bytes;
}

std::string jsonEscape(const std::string& value) {
    std::string escaped;
    for (unsigned char ch : value) {
        switch (ch) {
            case '"': escaped += "\\\""; break;
            case '\\': escaped += "\\\\"; break;
            case '\b': escaped += "\\b"; break;
            case '\f': escaped += "\\f"; break;
            case '\n': escaped += "\\n"; break;
            case '\r': escaped += "\\r"; break;
            case '\t': escaped += "\\t"; break;
            default:
                if (ch < 0x20) {
                    const char hex[] = "0123456789abcdef";
                    escaped += "\\u00";
                    escaped += hex[ch >> 4];
                    escaped += hex[ch & 0x0f];
                } else {
                    escaped += static_cast<char>(ch);
                }
        }
    }
    return escaped;
}

std::string apiKeyFromEnvironmentOrFile() {
    const char* environmentKey = std::getenv("FIRECRAWL_API_KEY");
    if (environmentKey && *environmentKey) {
        return environmentKey;
    }

    const char* home = std::getenv("HOME");
    std::string homeDirectory;
    if (home) {
        homeDirectory = home;
    } else if (passwd* entry = getpwuid(getuid())) {
        homeDirectory = entry->pw_dir;
    }

    std::ifstream file(homeDirectory + "/.openclaw/openclaw.env");
    std::string line;
    std::string key;
    while (std::getline(file, line)) {
        if (line.find("OPENROUTER") == std::string::npos) {
            continue;
        }
        const auto firstQuote = line.find('"');
        if (firstQuote == std::string::npos) {
            continue;
        }
        const auto secondQuote = line.find('"', firstQuote + 1);
        if (secondQuote == std::string::npos) {
            continue;
        }
        if (!key.empty()) {
            key += '\n';
        }
        key += line.substr(firstQuote + 1, secondQuote - firstQuote - 1);
    }
    return key;
}

std::string performRequest(const std::string& url,
                           const std::string& apiKey,
                           const std::optional<std::string>& postBody = std::nullopt) {
    std::string response;
    CURL* curl = curl_easy_init();
    if (!curl) {
        return response;
    }

    const std::string authorization = "Authorization: Bearer " + apiKey;
    curl_slist* headers = nullptr;
    headers = curl_slist_append(headers, authorization.c_str());
    if (postBody) {
        headers = curl_slist_append(headers, "Content-Type: application/json");
    }

    curl_easy_setopt(curl, CURLOPT_URL, url.c_str());
    curl_easy_setopt(curl, CURLOPT_HTTPHEADER, headers);
    curl_easy_setopt(curl, CURLOPT_WRITEFUNCTION, appendResponse);
    curl_easy_setopt(curl, CURLOPT_WRITEDATA, &response);
    curl_easy_setopt(curl, CURLOPT_NOSIGNAL, 1L);

    if (postBody) {
        curl_easy_setopt(curl, CURLOPT_POST, 1L);
        curl_easy_setopt(curl, CURLOPT_POSTFIELDS, postBody->c_str());
        curl_easy_setopt(curl, CURLOPT_POSTFIELDSIZE, static_cast<long>(postBody->size()));
    }

    curl_easy_perform(curl);
    curl_slist_free_all(headers);
    curl_easy_cleanup(curl);
    return response;
}

void skipWhitespace(const std::string& json, std::size_t& position) {
    while (position < json.size() &&
           (json[position] == ' ' || json[position] == '\t' ||
            json[position] == '\n' || json[position] == '\r')) {
        ++position;
    }
}

std::optional<std::string> parseJsonString(const std::string& json,
                                           std::size_t& position) {
    if (position >= json.size() || json[position] != '"') {
        return std::nullopt;
    }

    ++position;
    std::string value;
    while (position < json.size()) {
        char ch = json[position++];
        if (ch == '"') {
            return value;
        }
        if (ch != '\\') {
            value += ch;
            continue;
        }
        if (position >= json.size()) {
            return std::nullopt;
        }
        char escaped = json[position++];
        switch (escaped) {
            case '"': value += '"'; break;
            case '\\': value += '\\'; break;
            case '/': value += '/'; break;
            case 'b': value += '\b'; break;
            case 'f': value += '\f'; break;
            case 'n': value += '\n'; break;
            case 'r': value += '\r'; break;
            case 't': value += '\t'; break;
            case 'u':
                if (position + 4 <= json.size()) {
                    value.append(json, position - 2, 6);
                    position += 4;
                } else {
                    return std::nullopt;
                }
                break;
            default:
                value += escaped;
                break;
        }
    }
    return std::nullopt;
}

void skipJsonValue(const std::string& json, std::size_t& position) {
    skipWhitespace(json, position);
    if (position >= json.size()) {
        return;
    }

    if (json[position] == '"') {
        parseJsonString(json, position);
        return;
    }

    if (json[position] == '{' || json[position] == '[') {
        const char opening = json[position++];
        const char closing = opening == '{' ? '}' : ']';
        while (position < json.size()) {
            skipWhitespace(json, position);
            if (position < json.size() && json[position] == closing) {
                ++position;
                return;
            }
            if (position < json.size() && json[position] == '"') {
                parseJsonString(json, position);
            } else if (position < json.size()) {
                ++position;
            }
        }
        return;
    }

    while (position < json.size() && json[position] != ',' &&
           json[position] != '}' && json[position] != ']' &&
           json[position] != ' ' && json[position] != '\t' &&
           json[position] != '\n' && json[position] != '\r') {
        ++position;
    }
}

std::optional<std::string> topLevelString(const std::string& json,
                                          const std::string& wantedKey) {
    std::size_t position = 0;
    skipWhitespace(json, position);
    if (position >= json.size() || json[position++] != '{') {
        return std::nullopt;
    }

    while (position < json.size()) {
        skipWhitespace(json, position);
        if (position >= json.size() || json[position] == '}') {
            return std::nullopt;
        }

        auto key = parseJsonString(json, position);
        if (!key) {
            return std::nullopt;
        }

        skipWhitespace(json, position);
        if (position >= json.size() || json[position++] != ':') {
            return std::nullopt;
        }
        skipWhitespace(json, position);

        if (*key == wantedKey && position < json.size() && json[position] == '"') {
            return parseJsonString(json, position);
        }

        skipJsonValue(json, position);
        skipWhitespace(json, position);
        if (position < json.size() && json[position] == ',') {
            ++position;
        }
    }
    return std::nullopt;
}

std::string prettyJson(const std::string& json) {
    std::string result;
    int depth = 0;
    bool inString = false;
    bool escaped = false;

    for (std::size_t i = 0; i < json.size(); ++i) {
        const char ch = json[i];
        if (inString) {
            result += ch;
            if (escaped) {
                escaped = false;
            } else if (ch == '\\') {
                escaped = true;
            } else if (ch == '"') {
                inString = false;
            }
            continue;
        }

        if (ch == '"') {
            inString = true;
            result += ch;
        } else if (ch == '{' || ch == '[') {
            result += ch;
            ++depth;
            result += '\n';
            result.append(static_cast<std::size_t>(depth) * 2, ' ');
        } else if (ch == '}' || ch == ']') {
            --depth;
            if (i > 0 && json[i - 1] != '{' && json[i - 1] != '[') {
                result += '\n';
                result.append(static_cast<std::size_t>(depth) * 2, ' ');
            }
            result += ch;
        } else if (ch == ',') {
            result += ",\n";
            result.append(static_cast<std::size_t>(depth) * 2, ' ');
        } else if (ch == ':') {
            result += ": ";
        } else if (ch != ' ' && ch != '\t' && ch != '\n' && ch != '\r') {
            result += ch;
        }
    }
    return result;
}

std::string currentDate() {
    const std::time_t now = std::time(nullptr);
    std::tm localTime{};
#ifdef _WIN32
    localtime_s(&localTime, &now);
#else
    localtime_r(&now, &localTime);
#endif
    char date[9];
    std::strftime(date, sizeof(date), "%Y%m%d", &localTime);
    return date;
}

}  // namespace

int main(int argc, char* argv[]) {
    if (argc < 2 || std::string(argv[1]).empty()) {
        std::cout << "Verwendung: " << argv[0] << " <URL> [OUTPUT_DIR]\n";
        return 1;
    }

    const std::string websiteUrl = argv[1];
    const std::string outputDirectory = argc >= 3 ? argv[2] : "./crawled";
    const std::string apiKey = apiKeyFromEnvironmentOrFile();

    std::error_code directoryError;
    std::filesystem::create_directories(outputDirectory, directoryError);
    std::cout << "Crawling " << websiteUrl << "...\n";

    if (curl_global_init(CURL_GLOBAL_DEFAULT) != CURLE_OK) {
        std::cout << "Fehler: Crawl konnte nicht gestartet werden\n";
        return 1;
    }

    const std::string crawlBody =
        "{\n    \"url\": \"" + jsonEscape(websiteUrl) +
        "\",\n    \"limit\": 100,\n    \"scrapeOptions\": {\"formats\": [\"markdown\"]}\n  }";

    const std::string crawlResponse =
        performRequest("https://api.firecrawl.dev/v1/crawl", apiKey, crawlBody);
    const auto crawlId = topLevelString(crawlResponse, "id");
    if (!crawlId || crawlId->empty()) {
        std::cout << "Fehler: Crawl konnte nicht gestartet werden\n";
        std::cout << prettyJson(crawlResponse) << '\n';
        curl_global_cleanup();
        return 1;
    }

    std::cout << "Crawl ID: " << *crawlId << '\n';

    while (true) {
        const std::string statusResponse = performRequest(
            "https://api.firecrawl.dev/v1/crawl/" + *crawlId, apiKey);
        const auto responseStatus = topLevelString(statusResponse, "status");
        const std::string status = responseStatus.value_or("unknown");
        std::cout << "Status: " << status << '\n';

        if (status == "completed") {
            const std::filesystem::path outputPath =
                std::filesystem::path(outputDirectory) /
                (currentDate() + "_crawl.json");
            std::ofstream output(outputPath);
            output << statusResponse << '\n';
            std::cout << "Gespeichert in " << outputDirectory << '\n';
            break;
        }
        if (status == "failed") {
            std::cout << "Crawl fehlgeschlagen\n";
            curl_global_cleanup();
            return 1;
        }

        std::this_thread::sleep_for(std::chrono::seconds(5));
    }

    curl_global_cleanup();
    return 0;
}
