// abstraction-provenance: {"artifact_sha256": "69178f4091ddf75adf6f777c62599fe57e870e16a03861b7d9fb1ddd195610e8", "source_sha256": "bdae82d3ec0fc4e8614fc802f7059942e7aba36bab0cd06bdf01f8376c3c863c", "target_language": "cpp"}
// sync_status.py — portiert nach cpp
// Quelle: python, OpenClaw@gateway1:skills/sync-utils/scripts/sync_status.py
// auch in: OpenClaw@gateway2:skills/sync-utils/scripts/sync_status.py
// Erzeugt: 2026-12-23 durch ABSTRACTIONS_MANAGER.py

#include <algorithm>
#include <chrono>
#include <cmath>
#include <filesystem>
#include <fstream>
#include <iomanip>
#include <iostream>
#include <set>
#include <stdexcept>
#include <string>
#include <utility>
#include <vector>

namespace fs = std::filesystem;

static const fs::path CLAWHUB_DIR = "/home/openclaw/.openclaw/workspace/skills";
static const fs::path GIT_DIR = "/home/openclaw/.openclaw/workspace/git/skills";
static const fs::path STATE_FILE = "/home/openclaw/.openclaw/workspace/db/sync_state.json";

struct Json {
    enum class Type { Null, Boolean, Number, String, Array, Object };

    Type type = Type::Null;
    std::string string_value;
    std::vector<Json> array_value;
    std::vector<std::pair<std::string, Json>> object_value;
};

class JsonParser {
public:
    explicit JsonParser(std::string input) : input_(std::move(input)) {}

    Json parse() {
        Json result = parseValue();
        skipWhitespace();
        if (position_ != input_.size()) {
            throw std::runtime_error("Unexpected data after JSON value");
        }
        return result;
    }

private:
    std::string input_;
    std::size_t position_ = 0;

    void skipWhitespace() {
        while (position_ < input_.size() &&
               (input_[position_] == ' ' || input_[position_] == '\t' ||
                input_[position_] == '\n' || input_[position_] == '\r')) {
            ++position_;
        }
    }

    char take() {
        if (position_ >= input_.size()) {
            throw std::runtime_error("Unexpected end of JSON");
        }
        return input_[position_++];
    }

    bool consume(char expected) {
        skipWhitespace();
        if (position_ < input_.size() && input_[position_] == expected) {
            ++position_;
            return true;
        }
        return false;
    }

    static void appendUtf8(std::string& output, unsigned int codepoint) {
        if (codepoint <= 0x7F) {
            output.push_back(static_cast<char>(codepoint));
        } else if (codepoint <= 0x7FF) {
            output.push_back(static_cast<char>(0xC0 | (codepoint >> 6)));
            output.push_back(static_cast<char>(0x80 | (codepoint & 0x3F)));
        } else if (codepoint <= 0xFFFF) {
            output.push_back(static_cast<char>(0xE0 | (codepoint >> 12)));
            output.push_back(static_cast<char>(0x80 | ((codepoint >> 6) & 0x3F)));
            output.push_back(static_cast<char>(0x80 | (codepoint & 0x3F)));
        } else {
            output.push_back(static_cast<char>(0xF0 | (codepoint >> 18)));
            output.push_back(static_cast<char>(0x80 | ((codepoint >> 12) & 0x3F)));
            output.push_back(static_cast<char>(0x80 | ((codepoint >> 6) & 0x3F)));
            output.push_back(static_cast<char>(0x80 | (codepoint & 0x3F)));
        }
    }

    unsigned int parseHex4() {
        unsigned int value = 0;
        for (int i = 0; i < 4; ++i) {
            const char c = take();
            value <<= 4;
            if (c >= '0' && c <= '9') value |= static_cast<unsigned int>(c - '0');
            else if (c >= 'a' && c <= 'f') value |= static_cast<unsigned int>(c - 'a' + 10);
            else if (c >= 'A' && c <= 'F') value |= static_cast<unsigned int>(c - 'A' + 10);
            else throw std::runtime_error("Invalid Unicode escape");
        }
        return value;
    }

    std::string parseString() {
        if (take() != '"') {
            throw std::runtime_error("Expected JSON string");
        }

        std::string result;
        while (true) {
            const char c = take();
            if (c == '"') return result;
            if (static_cast<unsigned char>(c) < 0x20) {
                throw std::runtime_error("Invalid control character in JSON string");
            }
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
                    unsigned int codepoint = parseHex4();
                    if (codepoint >= 0xD800 && codepoint <= 0xDBFF) {
                        if (take() != '\\' || take() != 'u') {
                            throw std::runtime_error("Invalid Unicode surrogate pair");
                        }
                        const unsigned int low = parseHex4();
                        if (low < 0xDC00 || low > 0xDFFF) {
                            throw std::runtime_error("Invalid Unicode surrogate pair");
                        }
                        codepoint = 0x10000 + ((codepoint - 0xD800) << 10) + (low - 0xDC00);
                    } else if (codepoint >= 0xDC00 && codepoint <= 0xDFFF) {
                        throw std::runtime_error("Invalid Unicode surrogate");
                    }
                    appendUtf8(result, codepoint);
                    break;
                }
                default:
                    throw std::runtime_error("Invalid JSON escape");
            }
        }
    }

    Json parseValue() {
        skipWhitespace();
        if (position_ >= input_.size()) {
            throw std::runtime_error("Missing JSON value");
        }

        const char c = input_[position_];
        if (c == '"') {
            Json value;
            value.type = Json::Type::String;
            value.string_value = parseString();
            return value;
        }
        if (c == '{') {
            ++position_;
            Json value;
            value.type = Json::Type::Object;
            skipWhitespace();
            if (consume('}')) return value;
            while (true) {
                skipWhitespace();
                if (position_ >= input_.size() || input_[position_] != '"') {
                    throw std::runtime_error("Expected object key");
                }
                std::string key = parseString();
                if (!consume(':')) throw std::runtime_error("Expected colon");
                value.object_value.emplace_back(std::move(key), parseValue());
                if (consume('}')) break;
                if (!consume(',')) throw std::runtime_error("Expected comma");
            }
            return value;
        }
        if (c == '[') {
            ++position_;
            Json value;
            value.type = Json::Type::Array;
            skipWhitespace();
            if (consume(']')) return value;
            while (true) {
                value.array_value.push_back(parseValue());
                if (consume(']')) break;
                if (!consume(',')) throw std::runtime_error("Expected comma");
            }
            return value;
        }
        if (input_.compare(position_, 4, "true") == 0) {
            position_ += 4;
            Json value;
            value.type = Json::Type::Boolean;
            return value;
        }
        if (input_.compare(position_, 5, "false") == 0) {
            position_ += 5;
            Json value;
            value.type = Json::Type::Boolean;
            return value;
        }
        if (input_.compare(position_, 4, "null") == 0) {
            position_ += 4;
            return Json{};
        }

        Json value;
        value.type = Json::Type::Number;
        const std::size_t start = position_;
        if (input_[position_] == '-') ++position_;
        if (position_ < input_.size() && input_[position_] == '0') {
            ++position_;
        } else {
            while (position_ < input_.size() && input_[position_] >= '0' && input_[position_] <= '9') {
                ++position_;
            }
        }
        if (position_ < input_.size() && input_[position_] == '.') {
            ++position_;
            while (position_ < input_.size() && input_[position_] >= '0' && input_[position_] <= '9') {
                ++position_;
            }
        }
        if (position_ < input_.size() && (input_[position_] == 'e' || input_[position_] == 'E')) {
            ++position_;
            if (position_ < input_.size() && (input_[position_] == '+' || input_[position_] == '-')) {
                ++position_;
            }
            while (position_ < input_.size() && input_[position_] >= '0' && input_[position_] <= '9') {
                ++position_;
            }
        }
        if (position_ == start) throw std::runtime_error("Invalid JSON value");
        return value;
    }
};

struct SkillStatus {
    std::string name;
    bool in_clawhub = false;
    bool in_git = false;
    bool has_git_repo = false;
    std::string status = "unknown";
    std::string clawhub_modified;
    std::string git_modified;
};

static std::chrono::system_clock::time_point toSystemTime(fs::file_time_type fileTime) {
    return std::chrono::time_point_cast<std::chrono::system_clock::duration>(
        fileTime - fs::file_time_type::clock::now() + std::chrono::system_clock::now());
}

static std::string formatTime(std::chrono::system_clock::time_point time) {
    const std::time_t rawTime = std::chrono::system_clock::to_time_t(time);
    std::tm localTime{};
#if defined(_WIN32)
    localtime_s(&localTime, &rawTime);
#else
    localtime_r(&rawTime, &localTime);
#endif
    std::ostringstream output;
    output << std::put_time(&localTime, "%Y-%m-%d %H:%M:%S");
    return output.str();
}

static std::chrono::system_clock::time_point newestFileTime(const fs::path& root, bool excludeGit) {
    bool found = false;
    std::chrono::system_clock::time_point newest{};

    for (fs::recursive_directory_iterator it(root), end; it != end; ++it) {
        if (!it->is_regular_file()) continue;
        if (excludeGit && it->path().string().find(".git") != std::string::npos) continue;

        const auto modified = toSystemTime(it->last_write_time());
        if (!found || modified > newest) {
            newest = modified;
            found = true;
        }
    }

    if (!found) {
        throw std::runtime_error("No files found");
    }
    return newest;
}

static SkillStatus checkSkillStatus(const std::string& skillName) {
    const fs::path clawhubPath = CLAWHUB_DIR / skillName;
    const fs::path gitPath = GIT_DIR / skillName;

    SkillStatus status;
    status.name = skillName;
    status.in_clawhub = fs::exists(clawhubPath);
    status.in_git = fs::exists(gitPath);
    status.has_git_repo = status.in_git && fs::exists(gitPath / ".git");

    if (status.in_clawhub && !status.in_git) {
        status.status = "only_clawhub";
    } else if (status.in_git && !status.in_clawhub) {
        status.status = "only_git";
    } else if (status.in_clawhub && status.in_git) {
        try {
            const auto clawhubTime = newestFileTime(clawhubPath, false);
            const auto gitTime = newestFileTime(gitPath, true);

            status.clawhub_modified = formatTime(clawhubTime);
            status.git_modified = formatTime(gitTime);

            const auto difference = clawhubTime > gitTime
                ? clawhubTime - gitTime
                : gitTime - clawhubTime;

            if (difference < std::chrono::seconds(60)) {
                status.status = "synced";
            } else if (clawhubTime > gitTime) {
                status.status = "clawhub_newer";
            } else {
                status.status = "git_newer";
            }
        } catch (...) {
            status.status = "error";
        }
    }

    return status;
}

static void printCategory(
    const std::string& title,
    const std::vector<SkillStatus>& statuses,
    const std::string& timestampType = "") {
    if (statuses.empty()) return;

    std::cout << title << " (" << statuses.size() << ")\n";
    for (const auto& status : statuses) {
        std::cout << "   - " << status.name;
        if (timestampType == "clawhub") {
            std::cout << " (ClawHub: " << status.clawhub_modified << ")";
        } else if (timestampType == "git") {
            std::cout << " (Git: " << status.git_modified << ")";
        }
        std::cout << '\n';
    }
    std::cout << '\n';
}

static std::string currentTimeString() {
    return formatTime(std::chrono::system_clock::now());
}

static void mainProgram() {
    std::cout << std::string(80, '=') << '\n';
    std::cout << "ClawHub ↔ Git Sync Status\n";
    std::cout << std::string(80, '=') << '\n';
    std::cout << "Zeitpunkt: " << currentTimeString() << "\n\n";

    std::set<std::string> allSkills;
    auto collectSkills = [&allSkills](const fs::path& directory) {
        if (!fs::exists(directory)) return;
        for (const auto& entry : fs::directory_iterator(directory)) {
            const std::string name = entry.path().filename().string();
            if (!name.empty() && name[0] != '.' && entry.is_directory()) {
                allSkills.insert(name);
            }
        }
    };

    collectSkills(CLAWHUB_DIR);
    collectSkills(GIT_DIR);

    std::vector<SkillStatus> synced;
    std::vector<SkillStatus> clawhubNewer;
    std::vector<SkillStatus> gitNewer;
    std::vector<SkillStatus> onlyClawhub;
    std::vector<SkillStatus> onlyGit;
    std::vector<SkillStatus> errors;

    for (const auto& skill : allSkills) {
        SkillStatus status = checkSkillStatus(skill);
        if (status.status == "synced") synced.push_back(status);
        else if (status.status == "clawhub_newer") clawhubNewer.push_back(status);
        else if (status.status == "git_newer") gitNewer.push_back(status);
        else if (status.status == "only_clawhub") onlyClawhub.push_back(status);
        else if (status.status == "only_git") onlyGit.push_back(status);
        else if (status.status == "error") errors.push_back(status);
    }

    std::cout << "📊 Gesamt: " << allSkills.size() << " Skills\n\n";

    printCategory("✅ Synchronisiert", synced);
    printCategory("🔄 ClawHub neuer", clawhubNewer, "clawhub");
    printCategory("🔄 Git neuer", gitNewer, "git");
    printCategory("📦 Nur in ClawHub", onlyClawhub);
    printCategory("📁 Nur in Git", onlyGit);
    printCategory("❌ Fehler", errors);

    if (fs::exists(STATE_FILE)) {
        std::ifstream input(STATE_FILE);
        if (!input) throw std::runtime_error("Could not open sync state file");
        const std::string contents(
            (std::istreambuf_iterator<char>(input)),
            std::istreambuf_iterator<char>());

        const Json state = JsonParser(contents).parse();
        if (state.type == Json::Type::Object) {
            const Json* lastSync = nullptr;
            for (const auto& item : state.object_value) {
                if (item.first == "last_sync") {
                    lastSync = &item.second;
                }
            }

            if (lastSync && lastSync->type == Json::Type::Object &&
                !lastSync->object_value.empty()) {
                std::cout << "📅 Letzter automatischer Sync: "
                          << lastSync->object_value.back().first << '\n';
            }
        }
    }

    std::cout << std::string(80, '=') << '\n';
}

int main() {
    mainProgram();
    return 0;
}
