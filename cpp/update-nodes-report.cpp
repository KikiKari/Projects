// abstraction-provenance: {"artifact_sha256": "04d226e163e1ba9c879164b64398d84c4f57ad40ee6db80cbfdd674af55a2474", "source_sha256": "cb7e96de4df6c3d99fc312df6c72552241d20087b9d97b885f58f93f9973f873", "target_language": "cpp"}
// update-nodes-report.js — portiert nach cpp
// Quelle: javascript, OpenClaw@gateway1:scripts/update-nodes-report.js
// auch in: OpenClaw@gateway2:scripts/update-nodes-report.js
// Erzeugt: 2026-12-21 durch ABSTRACTIONS_MANAGER.py

#include <cerrno>
#include <cmath>
#include <cstdio>
#include <cstdlib>
#include <ctime>
#include <filesystem>
#include <fstream>
#include <iomanip>
#include <iostream>
#include <map>
#include <optional>
#include <sstream>
#include <stdexcept>
#include <string>
#include <sys/wait.h>
#include <variant>
#include <vector>

namespace {

const std::string GREEN = "\x1b[32m";
const std::string YELLOW = "\x1b[33m";
const std::string RED = "\x1b[31m";
const std::string BLUE = "\x1b[34m";
const std::string RESET = "\x1b[0m";
const std::string DASH = "–";

struct JsonValue {
    using Array = std::vector<JsonValue>;
    using Object = std::map<std::string, JsonValue>;
    std::variant<std::nullptr_t, bool, double, std::string, Array, Object> value;

    const JsonValue* get(const std::string& key) const {
        const auto* object = std::get_if<Object>(&value);
        if (!object) return nullptr;
        const auto it = object->find(key);
        return it == object->end() ? nullptr : &it->second;
    }

    std::optional<std::string> stringValue() const {
        if (const auto* text = std::get_if<std::string>(&value)) return *text;
        return std::nullopt;
    }

    std::optional<double> numberValue() const {
        if (const auto* number = std::get_if<double>(&value)) return *number;
        if (const auto* text = std::get_if<std::string>(&value)) {
            if (text->empty()) return 0.0;
            char* end = nullptr;
            errno = 0;
            const double number = std::strtod(text->c_str(), &end);
            if (errno == ERANGE || end != text->c_str() + text->size()) return std::nullopt;
            return number;
        }
        if (std::holds_alternative<std::nullptr_t>(value)) return 0.0;
        if (const auto* boolean = std::get_if<bool>(&value)) return *boolean ? 1.0 : 0.0;
        return std::nullopt;
    }
};

class JsonParser {
public:
    explicit JsonParser(const std::string& input) : input_(input) {}

    JsonValue parse() {
        skipWhitespace();
        JsonValue result = parseValue();
        skipWhitespace();
        if (position_ != input_.size()) throw std::runtime_error("Unerwartete Zeichen nach JSON");
        return result;
    }

private:
    const std::string& input_;
    std::size_t position_ = 0;

    void skipWhitespace() {
        while (position_ < input_.size() &&
               (input_[position_] == ' ' || input_[position_] == '\t' ||
                input_[position_] == '\n' || input_[position_] == '\r')) {
            ++position_;
        }
    }

    char take() {
        if (position_ >= input_.size()) throw std::runtime_error("Unerwartetes Ende des JSON");
        return input_[position_++];
    }

    bool consume(char expected) {
        if (position_ < input_.size() && input_[position_] == expected) {
            ++position_;
            return true;
        }
        return false;
    }

    void expect(const std::string& expected) {
        for (char c : expected) {
            if (take() != c) throw std::runtime_error("Ungültiges JSON");
        }
    }

    JsonValue parseValue() {
        skipWhitespace();
        if (position_ >= input_.size()) throw std::runtime_error("Leeres JSON");
        const char c = input_[position_];
        if (c == '"') return JsonValue{parseString()};
        if (c == '{') return JsonValue{parseObject()};
        if (c == '[') return JsonValue{parseArray()};
        if (c == 't') {
            expect("true");
            return JsonValue{true};
        }
        if (c == 'f') {
            expect("false");
            return JsonValue{false};
        }
        if (c == 'n') {
            expect("null");
            return JsonValue{nullptr};
        }
        if (c == '-' || (c >= '0' && c <= '9')) return JsonValue{parseNumber()};
        throw std::runtime_error("Ungültiger JSON-Wert");
    }

    static void appendUtf8(std::string& output, unsigned int codepoint) {
        if (codepoint <= 0x7f) {
            output.push_back(static_cast<char>(codepoint));
        } else if (codepoint <= 0x7ff) {
            output.push_back(static_cast<char>(0xc0 | (codepoint >> 6)));
            output.push_back(static_cast<char>(0x80 | (codepoint & 0x3f)));
        } else if (codepoint <= 0xffff) {
            output.push_back(static_cast<char>(0xe0 | (codepoint >> 12)));
            output.push_back(static_cast<char>(0x80 | ((codepoint >> 6) & 0x3f)));
            output.push_back(static_cast<char>(0x80 | (codepoint & 0x3f)));
        } else {
            output.push_back(static_cast<char>(0xf0 | (codepoint >> 18)));
            output.push_back(static_cast<char>(0x80 | ((codepoint >> 12) & 0x3f)));
            output.push_back(static_cast<char>(0x80 | ((codepoint >> 6) & 0x3f)));
            output.push_back(static_cast<char>(0x80 | (codepoint & 0x3f)));
        }
    }

    unsigned int parseHexQuad() {
        unsigned int result = 0;
        for (int i = 0; i < 4; ++i) {
            const char c = take();
            result <<= 4;
            if (c >= '0' && c <= '9') result |= static_cast<unsigned int>(c - '0');
            else if (c >= 'a' && c <= 'f') result |= static_cast<unsigned int>(c - 'a' + 10);
            else if (c >= 'A' && c <= 'F') result |= static_cast<unsigned int>(c - 'A' + 10);
            else throw std::runtime_error("Ungültige Unicode-Escapesequenz");
        }
        return result;
    }

    std::string parseString() {
        if (take() != '"') throw std::runtime_error("Ungültiger JSON-String");
        std::string result;
        while (true) {
            const char c = take();
            if (c == '"') break;
            if (static_cast<unsigned char>(c) < 0x20) throw std::runtime_error("Steuerzeichen in JSON-String");
            if (c != '\\') {
                result.push_back(c);
                continue;
            }
            switch (take()) {
                case '"': result.push_back('"'); break;
                case '\\': result.push_back('\\'); break;
                case '/': result.push_back('/'); break;
                case 'b': result.push_back('\b'); break;
                case 'f': result.push_back('\f'); break;
                case 'n': result.push_back('\n'); break;
                case 'r': result.push_back('\r'); break;
                case 't': result.push_back('\t'); break;
                case 'u': {
                    unsigned int codepoint = parseHexQuad();
                    if (codepoint >= 0xd800 && codepoint <= 0xdbff &&
                        position_ + 1 < input_.size() && input_[position_] == '\\' &&
                        input_[position_ + 1] == 'u') {
                        position_ += 2;
                        const unsigned int low = parseHexQuad();
                        if (low >= 0xdc00 && low <= 0xdfff) {
                            codepoint = 0x10000 + ((codepoint - 0xd800) << 10) + (low - 0xdc00);
                        }
                    }
                    appendUtf8(result, codepoint);
                    break;
                }
                default: throw std::runtime_error("Ungültige JSON-Escapesequenz");
            }
        }
        return result;
    }

    double parseNumber() {
        const std::size_t start = position_;
        consume('-');
        if (consume('0')) {
            // Führende Null ist zulässig; weitere Ziffern werden später als unerwartete Zeichen erkannt.
        } else {
            if (position_ >= input_.size() || input_[position_] < '1' || input_[position_] > '9')
                throw std::runtime_error("Ungültige JSON-Zahl");
            while (position_ < input_.size() && input_[position_] >= '0' && input_[position_] <= '9')
                ++position_;
        }
        if (consume('.')) {
            if (position_ >= input_.size() || input_[position_] < '0' || input_[position_] > '9')
                throw std::runtime_error("Ungültige JSON-Zahl");
            while (position_ < input_.size() && input_[position_] >= '0' && input_[position_] <= '9')
                ++position_;
        }
        if (position_ < input_.size() && (input_[position_] == 'e' || input_[position_] == 'E')) {
            ++position_;
            if (position_ < input_.size() && (input_[position_] == '+' || input_[position_] == '-'))
                ++position_;
            if (position_ >= input_.size() || input_[position_] < '0' || input_[position_] > '9')
                throw std::runtime_error("Ungültige JSON-Zahl");
            while (position_ < input_.size() && input_[position_] >= '0' && input_[position_] <= '9')
                ++position_;
        }
        return std::strtod(input_.substr(start, position_ - start).c_str(), nullptr);
    }

    JsonValue::Array parseArray() {
        take();
        JsonValue::Array result;
        skipWhitespace();
        if (consume(']')) return result;
        while (true) {
            result.push_back(parseValue());
            skipWhitespace();
            if (consume(']')) break;
            if (!consume(',')) throw std::runtime_error("Ungültiges JSON-Array");
            skipWhitespace();
        }
        return result;
    }

    JsonValue::Object parseObject() {
        take();
        JsonValue::Object result;
        skipWhitespace();
        if (consume('}')) return result;
        while (true) {
            skipWhitespace();
            if (position_ >= input_.size() || input_[position_] != '"')
                throw std::runtime_error("Ungültiger JSON-Objektschlüssel");
            std::string key = parseString();
            skipWhitespace();
            if (!consume(':')) throw std::runtime_error("Doppelpunkt im JSON-Objekt erwartet");
            result[key] = parseValue();
            skipWhitespace();
            if (consume('}')) break;
            if (!consume(',')) throw std::runtime_error("Ungültiges JSON-Objekt");
        }
        return result;
    }
};

std::string formatDate(std::time_t time, bool berlinTime) {
    std::optional<std::string> oldTimezone;
    if (const char* value = std::getenv("TZ")) oldTimezone = value;

    if (berlinTime) {
        setenv("TZ", "Europe/Berlin", 1);
        tzset();
    }

    std::tm local{};
    const bool valid = localtime_r(&time, &local) != nullptr;
    char buffer[64];
    if (valid) {
        std::strftime(buffer, sizeof(buffer), "%d.%m.%Y, %H:%M:%S", &local);
    }

    if (berlinTime) {
        if (oldTimezone) setenv("TZ", oldTimezone->c_str(), 1);
        else unsetenv("TZ");
        tzset();
    }

    return valid ? std::string(buffer) : "Invalid Date";
}

std::string currentBerlinDate() {
    return formatDate(std::time(nullptr), true);
}

std::string runNodeStatusCommand() {
    FILE* pipe = popen("openclaw nodes status --json", "r");
    if (!pipe) throw std::runtime_error("Command failed: openclaw nodes status --json");

    std::string output;
    char buffer[4096];
    while (std::fgets(buffer, sizeof(buffer), pipe)) output += buffer;

    const int status = pclose(pipe);
    if (status == -1 || !WIFEXITED(status) || WEXITSTATUS(status) != 0)
        throw std::runtime_error("Command failed: openclaw nodes status --json");
    return output;
}

JsonValue getNodeStatus() {
    try {
        return JsonParser(runNodeStatusCommand()).parse();
    } catch (const std::exception& error) {
        std::cerr << RED << "❌ Fehler beim Abrufen des Node-Status:" << RESET
                  << " " << error.what() << '\n';
        return JsonValue{JsonValue::Array{}};
    }
}

std::filesystem::path dashboardPath() {
    std::error_code error;
    std::filesystem::path source = std::filesystem::absolute(__FILE__, error);
    if (error) source = std::filesystem::path(__FILE__);
    return source.parent_path() / ".." / "dashboards" / "nodes-overview.md";
}

void updateDashboard(const JsonValue& nodes) {
    const std::string now = currentBerlinDate();

    // Manuelle Ergänzung statischer Konfigurationen (da nicht alle Infos über CLI)
    struct NodeConfig {
        std::string name;
        std::string os;
        std::string ip;
        std::string wg;
        std::string tunnel;
        std::string mode;
    };

    const std::vector<std::pair<std::string, NodeConfig>> nodeConfig = {
        {"1", {"Gateway", "Ubuntu 22.04", "152.53.145.65", "10.10.0.1", DASH, "Gateway"}},
        {"2", {"Netcup Server", "Ubuntu 22.04", "78.46.123.10", "10.10.0.2", DASH, "Node"}},
        {"3", {"xNetX VPS", "Debian 11", "5.45.105.20", DASH, "Port 18794", "Node"}},
        {"4", {"Webhosting", "Shared Linux", DASH, DASH, DASH, DASH}},
        {"5", {"Redmi Note 11", "Android", DASH, "10.10.0.5", DASH, "Node"}},
        {"6", {"Lenovo (Win)", "Windows 11", DASH, DASH, DASH, "Node"}}
    };

    std::vector<std::string> rows;
    for (const auto& entry : nodeConfig) {
        const std::string& nodeId = entry.first;
        const NodeConfig& cfg = entry.second;

        const JsonValue* matchingNode = nullptr;
        if (const auto* array = std::get_if<JsonValue::Array>(&nodes.value)) {
            const std::string firstName = cfg.name.substr(0, cfg.name.find(' '));
            for (const JsonValue& candidate : *array) {
                const JsonValue* idValue = candidate.get("nodeId");
                const JsonValue* nameValue = candidate.get("name");
                const bool idMatches = idValue && idValue->stringValue() &&
                                       *idValue->stringValue() == nodeId;
                const bool nameMatches = nameValue && nameValue->stringValue() &&
                                         nameValue->stringValue()->find(firstName) != std::string::npos;
                if (idMatches || nameMatches) {
                    matchingNode = &candidate;
                    break;
                }
            }
        }

        std::string statusVPN = "⚠️";
        std::string lastCheck = DASH;
        if (matchingNode) {
            const JsonValue* statusValue = matchingNode->get("status");
            const auto statusText = statusValue ? statusValue->stringValue() : std::nullopt;
            statusVPN = statusText && *statusText == "paired" ? "✅" : "🔴";

            const JsonValue* lastSeenValue = matchingNode->get("lastSeen");
            const auto lastSeen = lastSeenValue ? lastSeenValue->numberValue() : std::nullopt;
            if (lastSeen) {
                const double milliseconds = *lastSeen * 1000.0;
                if (std::isfinite(milliseconds) &&
                    milliseconds / 1000.0 <= static_cast<double>(std::numeric_limits<std::time_t>::max()) &&
                    milliseconds / 1000.0 >= static_cast<double>(std::numeric_limits<std::time_t>::lowest())) {
                    lastCheck = formatDate(static_cast<std::time_t>(milliseconds / 1000.0), false);
                } else {
                    lastCheck = "Invalid Date";
                }
            } else {
                lastCheck = "Invalid Date";
            }
        }

        const std::string statusSSH = cfg.tunnel != DASH ? "✅" : "❌";
        const std::string sshKey =
            (nodeId == "2" || nodeId == "3") ? "❌ (Pending)" :
            (nodeId == "1" ? "Local (id_ed25519)" : "❌");

        rows.push_back("| " + nodeId + "    | " + cfg.name + " | " + cfg.os + " | " + cfg.ip +
                       " | " + cfg.mode + "       | " + cfg.wg + "             | " + cfg.tunnel +
                       " | " + statusVPN + " | " + statusSSH + " | " + sshKey + " | " +
                       lastCheck + " |");
    }

    std::ostringstream content;
    content << "# Nodes Overview (Network Status)\n\n"
            << "| Node | Name          | OS           | IP             | Mode       | Primär WG IP       | Sekundär/SSH Tunnel | StatusVPN | StatusSSH | SSH Key (Deployed) | Letzter Check       |\n"
            << "|------|---------------|--------------|----------------|------------|--------------------|---------------------|-----------|-----------|---------------------|---------------------|\n";
    for (std::size_t i = 0; i < rows.size(); ++i) {
        if (i != 0) content << '\n';
        content << rows[i];
    }
    content << "\n\n"
            << "> 💡 **Legende:** \n"
            << "> - **Primär WG IP**: Die WireGuard-VPN-IP des Nodes\n"
            << "> - **Sekundär/SSH Tunnel**: Fallback-Mechanismus (z. B. Reverse-Tunnel)\n"
            << "> - **StatusVPN**: Verbunden über OpenClaw/WireGuard\n"
            << "> - **StatusSSH**: SSH-Zugriff via Reverse-Tunnel aktiv\n"
            << "> - **SSH Key (Deployed)**: Zeigt an, ob der Gateway-Schlüssel (`id_ed25519`) auf dem Ziel bereitgestellt ist\n"
            << "> - Letzter Stand: **" << now << " CET**\n\n"
            << "*Größe: ~1.8 KB | Automatisch aktualisiert via `update-nodes-report.js`*";

    const std::filesystem::path path = dashboardPath();
    try {
        std::ofstream file(path, std::ios::binary);
        if (!file) throw std::runtime_error("Datei kann nicht geöffnet werden: " + path.string());
        file << content.str();
        if (!file) throw std::runtime_error("Fehler beim Schreiben der Datei: " + path.string());
        std::cout << GREEN << "✅ Dashboard aktualisiert:" << RESET << " " << path.string() << '\n';
    } catch (const std::exception& error) {
        std::cerr << RED << "❌ Fehler beim Schreiben der Datei:" << RESET
                  << " " << error.what() << '\n';
    }
}

} // namespace

int main() {
    std::cout << BLUE << "🔄 Aktualisiere Nodes-Übersicht..." << RESET << '\n';
    const JsonValue nodes = getNodeStatus();
    updateDashboard(nodes);
    return 0;
}
