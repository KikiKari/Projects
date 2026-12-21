// abstraction-provenance: {"artifact_sha256": "9e2c0680bcb30dfc27c673f78b1f9bc2263d0bb4be296dd76385cdeecadec28d", "source_sha256": "c0503cc07b1d09d76f48a30dced090d887c9fac1aaf6c35938f3d418b46db72c", "target_language": "cpp"}
// websearch-research.sh — portiert nach cpp
// Quelle: shell, OpenClaw@gateway1:scripts/websearch-research.sh
// Erzeugt: 2026-12-21 durch ABSTRACTIONS_MANAGER.py

#include <array>
#include <chrono>
#include <cstdio>
#include <cstdlib>
#include <ctime>
#include <filesystem>
#include <fstream>
#include <iomanip>
#include <iostream>
#include <map>
#include <sstream>
#include <string>
#include <utility>
#include <vector>

struct Json {
    enum class Type { Null, Boolean, Number, String, Array, Object };

    Type type = Type::Null;
    bool boolean = false;
    std::string scalar;
    std::vector<Json> array;
    std::map<std::string, Json> object;
};

class JsonParser {
public:
    explicit JsonParser(const std::string& input) : input_(input) {}

    bool parse(Json& result) {
        skipWhitespace();
        if (!parseValue(result)) {
            return false;
        }
        skipWhitespace();
        return position_ == input_.size();
    }

private:
    const std::string& input_;
    std::size_t position_ = 0;

    void skipWhitespace() {
        while (position_ < input_.size() &&
               (input_[position_] == ' ' || input_[position_] == '\n' ||
                input_[position_] == '\r' || input_[position_] == '\t')) {
            ++position_;
        }
    }

    bool parseValue(Json& result) {
        skipWhitespace();
        if (position_ >= input_.size()) {
            return false;
        }

        const char c = input_[position_];
        if (c == '"') {
            result.type = Json::Type::String;
            return parseString(result.scalar);
        }
        if (c == '{') {
            return parseObject(result);
        }
        if (c == '[') {
            return parseArray(result);
        }
        if (c == 't' && consumeLiteral("true")) {
            result.type = Json::Type::Boolean;
            result.boolean = true;
            return true;
        }
        if (c == 'f' && consumeLiteral("false")) {
            result.type = Json::Type::Boolean;
            result.boolean = false;
            return true;
        }
        if (c == 'n' && consumeLiteral("null")) {
            result.type = Json::Type::Null;
            return true;
        }
        return parseNumber(result);
    }

    bool consumeLiteral(const char* literal) {
        std::size_t i = 0;
        while (literal[i] != '\0') {
            if (position_ + i >= input_.size() || input_[position_ + i] != literal[i]) {
                return false;
            }
            ++i;
        }
        position_ += i;
        return true;
    }

    static void appendUtf8(std::string& output, unsigned int codePoint) {
        if (codePoint <= 0x7F) {
            output.push_back(static_cast<char>(codePoint));
        } else if (codePoint <= 0x7FF) {
            output.push_back(static_cast<char>(0xC0 | (codePoint >> 6)));
            output.push_back(static_cast<char>(0x80 | (codePoint & 0x3F)));
        } else if (codePoint <= 0xFFFF) {
            output.push_back(static_cast<char>(0xE0 | (codePoint >> 12)));
            output.push_back(static_cast<char>(0x80 | ((codePoint >> 6) & 0x3F)));
            output.push_back(static_cast<char>(0x80 | (codePoint & 0x3F)));
        } else {
            output.push_back(static_cast<char>(0xF0 | (codePoint >> 18)));
            output.push_back(static_cast<char>(0x80 | ((codePoint >> 12) & 0x3F)));
            output.push_back(static_cast<char>(0x80 | ((codePoint >> 6) & 0x3F)));
            output.push_back(static_cast<char>(0x80 | (codePoint & 0x3F)));
        }
    }

    bool parseHex4(unsigned int& value) {
        if (position_ + 4 > input_.size()) {
            return false;
        }
        value = 0;
        for (int i = 0; i < 4; ++i) {
            const char c = input_[position_++];
            value <<= 4;
            if (c >= '0' && c <= '9') {
                value |= static_cast<unsigned int>(c - '0');
            } else if (c >= 'a' && c <= 'f') {
                value |= static_cast<unsigned int>(c - 'a' + 10);
            } else if (c >= 'A' && c <= 'F') {
                value |= static_cast<unsigned int>(c - 'A' + 10);
            } else {
                return false;
            }
        }
        return true;
    }

    bool parseString(std::string& output) {
        if (position_ >= input_.size() || input_[position_++] != '"') {
            return false;
        }

        while (position_ < input_.size()) {
            const unsigned char c = static_cast<unsigned char>(input_[position_++]);
            if (c == '"') {
                return true;
            }
            if (c < 0x20) {
                return false;
            }
            if (c != '\\') {
                output.push_back(static_cast<char>(c));
                continue;
            }
            if (position_ >= input_.size()) {
                return false;
            }

            const char escaped = input_[position_++];
            switch (escaped) {
                case '"': output.push_back('"'); break;
                case '\\': output.push_back('\\'); break;
                case '/': output.push_back('/'); break;
                case 'b': output.push_back('\b'); break;
                case 'f': output.push_back('\f'); break;
                case 'n': output.push_back('\n'); break;
                case 'r': output.push_back('\r'); break;
                case 't': output.push_back('\t'); break;
                case 'u': {
                    unsigned int codePoint = 0;
                    if (!parseHex4(codePoint)) {
                        return false;
                    }
                    if (codePoint >= 0xD800 && codePoint <= 0xDBFF) {
                        if (position_ + 2 > input_.size() || input_[position_] != '\\' ||
                            input_[position_ + 1] != 'u') {
                            return false;
                        }
                        position_ += 2;
                        unsigned int low = 0;
                        if (!parseHex4(low) || low < 0xDC00 || low > 0xDFFF) {
                            return false;
                        }
                        codePoint = 0x10000 + ((codePoint - 0xD800) << 10) + (low - 0xDC00);
                    } else if (codePoint >= 0xDC00 && codePoint <= 0xDFFF) {
                        return false;
                    }
                    appendUtf8(output, codePoint);
                    break;
                }
                default:
                    return false;
            }
        }
        return false;
    }

    bool parseNumber(Json& result) {
        const std::size_t start = position_;
        if (position_ < input_.size() && input_[position_] == '-') {
            ++position_;
        }
        if (position_ >= input_.size()) {
            return false;
        }
        if (input_[position_] == '0') {
            ++position_;
        } else {
            if (input_[position_] < '1' || input_[position_] > '9') {
                return false;
            }
            while (position_ < input_.size() && input_[position_] >= '0' &&
                   input_[position_] <= '9') {
                ++position_;
            }
        }
        if (position_ < input_.size() && input_[position_] == '.') {
            ++position_;
            const std::size_t fractionStart = position_;
            while (position_ < input_.size() && input_[position_] >= '0' &&
                   input_[position_] <= '9') {
                ++position_;
            }
            if (position_ == fractionStart) {
                return false;
            }
        }
        if (position_ < input_.size() &&
            (input_[position_] == 'e' || input_[position_] == 'E')) {
            ++position_;
            if (position_ < input_.size() &&
                (input_[position_] == '+' || input_[position_] == '-')) {
                ++position_;
            }
            const std::size_t exponentStart = position_;
            while (position_ < input_.size() && input_[position_] >= '0' &&
                   input_[position_] <= '9') {
                ++position_;
            }
            if (position_ == exponentStart) {
                return false;
            }
        }
        result.type = Json::Type::Number;
        result.scalar = input_.substr(start, position_ - start);
        return true;
    }

    bool parseArray(Json& result) {
        ++position_;
        result.type = Json::Type::Array;
        skipWhitespace();
        if (position_ < input_.size() && input_[position_] == ']') {
            ++position_;
            return true;
        }

        while (true) {
            Json item;
            if (!parseValue(item)) {
                return false;
            }
            result.array.push_back(std::move(item));
            skipWhitespace();
            if (position_ >= input_.size()) {
                return false;
            }
            if (input_[position_] == ']') {
                ++position_;
                return true;
            }
            if (input_[position_++] != ',') {
                return false;
            }
        }
    }

    bool parseObject(Json& result) {
        ++position_;
        result.type = Json::Type::Object;
        skipWhitespace();
        if (position_ < input_.size() && input_[position_] == '}') {
            ++position_;
            return true;
        }

        while (true) {
            skipWhitespace();
            std::string key;
            if (position_ >= input_.size() || input_[position_] != '"' || !parseString(key)) {
                return false;
            }
            skipWhitespace();
            if (position_ >= input_.size() || input_[position_++] != ':') {
                return false;
            }
            Json value;
            if (!parseValue(value)) {
                return false;
            }
            result.object[std::move(key)] = std::move(value);
            skipWhitespace();
            if (position_ >= input_.size()) {
                return false;
            }
            if (input_[position_] == '}') {
                ++position_;
                return true;
            }
            if (input_[position_++] != ',') {
                return false;
            }
        }
    }
};

static std::string jsonEscape(const std::string& value) {
    std::ostringstream out;
    out << '"';
    for (unsigned char c : value) {
        switch (c) {
            case '"': out << "\\\""; break;
            case '\\': out << "\\\\"; break;
            case '\b': out << "\\b"; break;
            case '\f': out << "\\f"; break;
            case '\n': out << "\\n"; break;
            case '\r': out << "\\r"; break;
            case '\t': out << "\\t"; break;
            default:
                if (c < 0x20) {
                    out << "\\u" << std::hex << std::setw(4) << std::setfill('0')
                        << static_cast<int>(c) << std::dec;
                } else {
                    out << static_cast<char>(c);
                }
        }
    }
    out << '"';
    return out.str();
}

static std::string shellQuote(const std::string& value) {
    std::string quoted = "'";
    for (char c : value) {
        if (c == '\'') {
            quoted += "'\\''";
        } else {
            quoted += c;
        }
    }
    quoted += "'";
    return quoted;
}

static std::string runCurl(const std::string& body, const std::string& apiKey,
                           bool includeContentType) {
    std::string command = "curl -s -X POST https://openrouter.ai/api/v1/chat/completions";
    command += " -H " + shellQuote("Authorization: Bearer " + apiKey);
    if (includeContentType) {
        command += " -H " + shellQuote("Content-Type: application/json");
    }
    command += " -d " + shellQuote(body);
    command += " 2>/dev/null";

    FILE* pipe = popen(command.c_str(), "r");
    if (pipe == nullptr) {
        return {};
    }

    std::string response;
    std::array<char, 4096> buffer{};
    while (fgets(buffer.data(), static_cast<int>(buffer.size()), pipe) != nullptr) {
        response += buffer.data();
    }
    pclose(pipe);
    return response;
}

static std::string jqContentOrFallback(const std::string& response) {
    Json root;
    if (!JsonParser(response).parse(root) || root.type != Json::Type::Object) {
        return "Keine Ergebnisse";
    }

    const auto choicesIt = root.object.find("choices");
    if (choicesIt == root.object.end() || choicesIt->second.type != Json::Type::Array ||
        choicesIt->second.array.empty() || choicesIt->second.array[0].type != Json::Type::Object) {
        return "Keine Ergebnisse";
    }

    const auto messageIt = choicesIt->second.array[0].object.find("message");
    if (messageIt == choicesIt->second.array[0].object.end() ||
        messageIt->second.type != Json::Type::Object) {
        return "Keine Ergebnisse";
    }

    const auto contentIt = messageIt->second.object.find("content");
    if (contentIt == messageIt->second.object.end() ||
        contentIt->second.type == Json::Type::Null) {
        return "Keine Ergebnisse";
    }

    const Json& content = contentIt->second;
    switch (content.type) {
        case Json::Type::String:
            return content.scalar;
        case Json::Type::Boolean:
            return content.boolean ? "true" : "false";
        case Json::Type::Number:
            return content.scalar;
        case Json::Type::Array:
            return "[]";
        case Json::Type::Object: {
            std::ostringstream serialized;
            serialized << "{";
            bool first = true;
            for (const auto& entry : content.object) {
                if (!first) {
                    serialized << ",";
                }
                first = false;
                serialized << jsonEscape(entry.first) << ":";
                const Json& value = entry.second;
                if (value.type == Json::Type::String) {
                    serialized << jsonEscape(value.scalar);
                } else if (value.type == Json::Type::Boolean) {
                    serialized << (value.boolean ? "true" : "false");
                } else if (value.type == Json::Type::Number) {
                    serialized << value.scalar;
                } else if (value.type == Json::Type::Null) {
                    serialized << "null";
                } else {
                    serialized << (value.type == Json::Type::Array ? "[]" : "{}");
                }
            }
            serialized << "}";
            return serialized.str();
        }
        case Json::Type::Null:
            return "Keine Ergebnisse";
    }
    return "Keine Ergebnisse";
}

int main(int argc, char* argv[]) {
    const std::string query = argc > 1 ? argv[1] : "";
    const std::string outputDir = argc > 2 ? argv[2] : "./research";

    if (query.empty()) {
        std::cout << "Verwendung: " << (argc > 0 ? argv[0] : "websearch-research")
                  << " \"Problem Beschreibung\" [OUTPUT_DIR]\n";
        return 1;
    }

    std::error_code filesystemError;
    std::filesystem::create_directories(outputDir, filesystemError);

    const auto now = std::chrono::system_clock::now();
    const std::time_t timeNow = std::chrono::system_clock::to_time_t(now);
    std::tm localTime{};
#if defined(_WIN32)
    localtime_s(&localTime, &timeNow);
#else
    localtime_r(&timeNow, &localTime);
#endif

    std::ostringstream timestamp;
    timestamp << std::put_time(&localTime, "%Y%m%d_%H%M%S");
    const std::filesystem::path outputFile =
        std::filesystem::path(outputDir) / ("incident_" + timestamp.str() + ".md");

    std::ofstream output(outputFile);
    output << "# Incident Research\n";
    output << "Datum: " << std::ctime(&timeNow);
    output << "Query: " << query << "\n\n";

    const char* apiKeyEnv = std::getenv("OPENROUTER_API_KEY");
    const std::string apiKey = apiKeyEnv != nullptr ? apiKeyEnv : "";

    output << "## 1. Schnelle Recherche (EXA)\n";
    const std::string exaBody =
        "{\"model\":\"openai/gpt-5.6-terra\",\"messages\":[{\"role\":\"user\",\"content\":" +
        jsonEscape(query) +
        "}],\"plugins\":[{\"id\":\"web\",\"engine\":\"exa\",\"max_results\":5}]}";
    output << jqContentOrFallback(runCurl(exaBody, apiKey, true)) << "\n\n";
    output << "---\n";

    output << "## 2. Verifizierte Fakten (Perplexity)\n";
    const std::string perplexityBody =
        "{\"model\":\"perplexity/sonar:online\",\"messages\":[{\"role\":\"user\",\"content\":" +
        jsonEscape(query + " troubleshooting") + "}]}";
    output << jqContentOrFallback(runCurl(perplexityBody, apiKey, false)) << "\n\n";

    std::cout << "Gespeichert in: " << outputFile.string() << "\n";
    return 0;
}
