// abstraction-provenance: {"artifact_sha256": "d2599f970d7be73c8b41defebfc51b49a3c4e2588deb1ce0c8155744cb31c06f", "source_sha256": "7ac46577dfb6ea1fb119478c7aab547910e5cce2c4868cc6361d70c8a9d6891f", "target_language": "cpp"}
// websearch-research.sh — portiert nach cpp
// Quelle: shell, OpenClaw@gateway2:scripts/websearch-research.sh
// Erzeugt: 2026-12-16 durch ABSTRACTIONS_MANAGER.py

#include <iostream>
#include <fstream>
#include <string>
#include <cstdlib>
#include <cstdio>
#include <ctime>
#include <cctype>
#include <filesystem>

namespace {

std::string jsonEscape(const std::string& s) {
    std::string out;
    for (unsigned char c : s) {
        switch (c) {
            case '"': out += "\\\""; break;
            case '\\': out += "\\\\"; break;
            case '\b': out += "\\b"; break;
            case '\f': out += "\\f"; break;
            case '\n': out += "\\n"; break;
            case '\r': out += "\\r"; break;
            case '\t': out += "\\t"; break;
            default:
                if (c < 0x20) {
                    char buf[7];
                    std::snprintf(buf, sizeof(buf), "\\u%04x", c);
                    out += buf;
                } else {
                    out += static_cast<char>(c);
                }
        }
    }
    return out;
}

std::string shellEscape(const std::string& s) {
    std::string out = "'";
    for (char c : s) {
        if (c == '\'') {
            out += "'\\''";
        } else {
            out += c;
        }
    }
    out += "'";
    return out;
}

std::string extractContent(const std::string& json) {
    size_t pos = json.find("\"content\"");
    while (pos != std::string::npos) {
        size_t colon = json.find(':', pos + 9);
        if (colon == std::string::npos) {
            break;
        }
        size_t i = colon + 1;
        while (i < json.size() && std::isspace(static_cast<unsigned char>(json[i]))) {
            ++i;
        }
        if (i < json.size() && json[i] == '"') {
            std::string result;
            ++i;
            while (i < json.size()) {
                char c = json[i];
                if (c == '"') {
                    return result;
                } else if (c == '\\') {
                    ++i;
                    if (i >= json.size()) {
                        break;
                    }
                    char esc = json[i];
                    switch (esc) {
                        case '"': result += '"'; break;
                        case '\\': result += '\\'; break;
                        case '/': result += '/'; break;
                        case 'b': result += '\b'; break;
                        case 'f': result += '\f'; break;
                        case 'n': result += '\n'; break;
                        case 'r': result += '\r'; break;
                        case 't': result += '\t'; break;
                        case 'u': {
                            if (i + 4 < json.size()) {
                                std::string hex = json.substr(i + 1, 4);
                                unsigned int code = 0;
                                bool ok = true;
                                for (char h : hex) {
                                    code <<= 4;
                                    if (h >= '0' && h <= '9') {
                                        code += static_cast<unsigned int>(h - '0');
                                    } else if (h >= 'a' && h <= 'f') {
                                        code += static_cast<unsigned int>(h - 'a' + 10);
                                    } else if (h >= 'A' && h <= 'F') {
                                        code += static_cast<unsigned int>(h - 'A' + 10);
                                    } else {
                                        ok = false;
                                        break;
                                    }
                                }
                                if (ok) {
                                    if (code <= 0x7F) {
                                        result += static_cast<char>(code);
                                    } else if (code <= 0x7FF) {
                                        result += static_cast<char>(0xC0 | (code >> 6));
                                        result += static_cast<char>(0x80 | (code & 0x3F));
                                    } else {
                                        result += static_cast<char>(0xE0 | (code >> 12));
                                        result += static_cast<char>(0x80 | ((code >> 6) & 0x3F));
                                        result += static_cast<char>(0x80 | (code & 0x3F));
                                    }
                                    i += 4;
                                } else {
                                    result += "\\u";
                                }
                            } else {
                                result += "\\u";
                            }
                            break;
                        }
                        default:
                            result += esc;
                            break;
                    }
                    ++i;
                } else {
                    result += c;
                    ++i;
                }
            }
            return result;
        }
        pos = json.find("\"content\"", pos + 9);
    }
    return "Keine Ergebnisse";
}

std::string currentDate() {
    std::time_t t = std::time(nullptr);
    std::tm* tm = std::localtime(&t);
    char buf[64];
    std::strftime(buf, sizeof(buf), "%a %b %e %H:%M:%S %Z %Y", tm);
    return buf;
}

std::string timestamp() {
    std::time_t t = std::time(nullptr);
    std::tm* tm = std::localtime(&t);
    char buf[32];
    std::strftime(buf, sizeof(buf), "%Y%m%d_%H%M%S", tm);
    return buf;
}

std::string runCurl(const std::string& url,
                    const std::string& apiKey,
                    const std::string& jsonData,
                    bool includeContentType) {
    std::string cmd = "curl -s -X POST " + shellEscape(url);
    cmd += " -H " + shellEscape("Authorization: Bearer " + apiKey);
    if (includeContentType) {
        cmd += " -H " + shellEscape("Content-Type: application/json");
    }
    cmd += " -d " + shellEscape(jsonData);
    cmd += " 2>/dev/null";

    FILE* pipe = popen(cmd.c_str(), "r");
    if (!pipe) {
        return "";
    }
    std::string result;
    char buffer[4096];
    while (std::fgets(buffer, sizeof(buffer), pipe) != nullptr) {
        result += buffer;
    }
    pclose(pipe);
    return result;
}

} // namespace

int main(int argc, char* argv[]) {
    if (argc < 2 || std::string(argv[1]).empty()) {
        std::cout << "Verwendung: " << argv[0]
                  << " \"Problem Beschreibung\" [OUTPUT_DIR]\n";
        return 1;
    }

    std::string query = argv[1];
    std::string outputDir = (argc >= 3 && std::string(argv[2]).size() > 0)
                                ? argv[2]
                                : "./research";

    std::filesystem::create_directories(outputDir);

    std::filesystem::path outputFile =
        std::filesystem::path(outputDir) /
        ("incident_" + timestamp() + ".md");

    std::ofstream out(outputFile, std::ios::app);
    if (!out) {
        std::cerr << "Fehler: Konnte Datei nicht öffnen: "
                  << outputFile.string() << "\n";
        return 1;
    }

    out << "# Incident Research\n";
    out << "Datum: " << currentDate() << "\n";
    out << "Query: " << query << "\n";
    out << "\n";

    const char* envKey = std::getenv("OPENROUTER_API_KEY");
    std::string apiKey = envKey ? envKey : "";

    std::string queryEscaped = jsonEscape(query);

    out << "## 1. Schnelle Recherche (EXA)\n";
    std::string json1 =
        "{\"model\":\"openai/gpt-5.4-mini\","
        "\"messages\":[{\"role\":\"user\",\"content\":\"" +
        queryEscaped +
        "\"}],"
        "\"plugins\":[{\"id\":\"web\",\"engine\":\"exa\",\"max_results\":5}]}";
    std::string resp1 = runCurl(
        "https://openrouter.ai/api/v1/chat/completions",
        apiKey, json1, true);
    out << extractContent(resp1) << "\n";
    out << "\n";
    out << "---\n";

    out << "## 2. Verifizierte Fakten (Perplexity)\n";
    std::string json2 =
        "{\"model\":\"perplexity/sonar:online\","
        "\"messages\":[{\"role\":\"user\",\"content\":\"" +
        queryEscaped +
        " troubleshooting\"}]}";
    std::string resp2 = runCurl(
        "https://openrouter.ai/api/v1/chat/completions",
        apiKey, json2, false);
    out << extractContent(resp2) << "\n";
    out << "\n";

    out.close();

    std::cout << "Gespeichert in: " << outputFile.string() << "\n";
    return 0;
}
