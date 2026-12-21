// abstraction-provenance: {"artifact_sha256": "701da5c18bf5c419bddff0520d3513253cf960018cc93c9e894d3fbef260de22", "source_sha256": "748c0fc07a58caf07d4983d358cf0e1ce57c4e180b87ae617d598f53c61efcec", "target_language": "cpp"}
// dispatch_job.py — portiert nach cpp
// Quelle: python, OpenClaw@gateway1:skills/multi-nodes-utils/scripts/dispatch_job.py
// Erzeugt: 2026-12-21 durch ABSTRACTIONS_MANAGER.py

#include <algorithm>
#include <array>
#include <cerrno>
#include <chrono>
#include <cctype>
#include <cmath>
#include <cstdint>
#include <filesystem>
#include <functional>
#include <iostream>
#include <map>
#include <optional>
#include <random>
#include <set>
#include <stdexcept>
#include <string>
#include <string_view>
#include <sys/types.h>
#include <sys/wait.h>
#include <unistd.h>
#include <poll.h>
#include <signal.h>
#include <fcntl.h>
#include <variant>
#include <vector>

class Json {
public:
    using Array = std::vector<Json>;
    using Object = std::map<std::string, Json>;
    using Storage = std::variant<std::nullptr_t, bool, double, std::string, Array, Object>;

    Json() : value_(nullptr) {}
    Json(std::nullptr_t) : value_(nullptr) {}
    Json(bool value) : value_(value) {}
    Json(double value) : value_(value) {}
    Json(int value) : value_(static_cast<double>(value)) {}
    Json(const char* value) : value_(std::string(value)) {}
    Json(std::string value) : value_(std::move(value)) {}
    Json(Array value) : value_(std::move(value)) {}
    Json(Object value) : value_(std::move(value)) {}

    bool is_null() const { return std::holds_alternative<std::nullptr_t>(value_); }
    bool is_bool() const { return std::holds_alternative<bool>(value_); }
    bool is_string() const { return std::holds_alternative<std::string>(value_); }
    bool is_array() const { return std::holds_alternative<Array>(value_); }
    bool is_object() const { return std::holds_alternative<Object>(value_); }

    bool as_bool() const { return std::get<bool>(value_); }
    const std::string& as_string() const { return std::get<std::string>(value_); }
    const Array& as_array() const { return std::get<Array>(value_); }
    const Object& as_object() const { return std::get<Object>(value_); }

    const Json& get(std::string_view key) const {
        static const Json null_value;
        if (!is_object()) return null_value;
        auto it = std::get<Object>(value_).find(std::string(key));
        return it == std::get<Object>(value_).end() ? null_value : it->second;
    }

    friend bool operator==(const Json&, const Json&) = default;

private:
    Storage value_;
};

class JsonParser {
public:
    explicit JsonParser(std::string_view input) : input_(input) {}

    Json parse() {
        skip_space();
        Json result = parse_value();
        skip_space();
        if (position_ != input_.size()) throw std::runtime_error("unexpected trailing JSON data");
        return result;
    }

private:
    std::string_view input_;
    std::size_t position_ = 0;

    void skip_space() {
        while (position_ < input_.size() &&
               (input_[position_] == ' ' || input_[position_] == '\t' ||
                input_[position_] == '\n' || input_[position_] == '\r')) {
            ++position_;
        }
    }

    char peek() const {
        return position_ < input_.size() ? input_[position_] : '\0';
    }

    char take() {
        if (position_ >= input_.size()) throw std::runtime_error("unexpected end of JSON");
        return input_[position_++];
    }

    bool consume(std::string_view token) {
        if (input_.substr(position_, token.size()) != token) return false;
        position_ += token.size();
        return true;
    }

    Json parse_value() {
        skip_space();
        switch (peek()) {
            case '{': return parse_object();
            case '[': return parse_array();
            case '"': return Json(parse_string());
            case 't':
                if (consume("true")) return Json(true);
                break;
            case 'f':
                if (consume("false")) return Json(false);
                break;
            case 'n':
                if (consume("null")) return Json(nullptr);
                break;
            default:
                if (peek() == '-' || (peek() >= '0' && peek() <= '9')) return parse_number();
        }
        throw std::runtime_error("invalid JSON value");
    }

    Json parse_object() {
        take();
        skip_space();
        Json::Object object;
        if (peek() == '}') {
            take();
            return Json(std::move(object));
        }
        while (true) {
            skip_space();
            if (take() != '"') throw std::runtime_error("expected JSON object key");
            --position_;
            std::string key = parse_string();
            skip_space();
            if (take() != ':') throw std::runtime_error("expected ':' in JSON object");
            object[std::move(key)] = parse_value();
            skip_space();
            char delimiter = take();
            if (delimiter == '}') break;
            if (delimiter != ',') throw std::runtime_error("expected ',' in JSON object");
        }
        return Json(std::move(object));
    }

    Json parse_array() {
        take();
        skip_space();
        Json::Array array;
        if (peek() == ']') {
            take();
            return Json(std::move(array));
        }
        while (true) {
            array.push_back(parse_value());
            skip_space();
            char delimiter = take();
            if (delimiter == ']') break;
            if (delimiter != ',') throw std::runtime_error("expected ',' in JSON array");
        }
        return Json(std::move(array));
    }

    static void append_utf8(std::string& output, std::uint32_t codepoint) {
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

    std::uint32_t parse_hex4() {
        std::uint32_t value = 0;
        for (int i = 0; i < 4; ++i) {
            char c = take();
            value <<= 4;
            if (c >= '0' && c <= '9') value |= static_cast<std::uint32_t>(c - '0');
            else if (c >= 'a' && c <= 'f') value |= static_cast<std::uint32_t>(c - 'a' + 10);
            else if (c >= 'A' && c <= 'F') value |= static_cast<std::uint32_t>(c - 'A' + 10);
            else throw std::runtime_error("invalid JSON unicode escape");
        }
        return value;
    }

    std::string parse_string() {
        if (take() != '"') throw std::runtime_error("expected JSON string");
        std::string result;
        while (true) {
            char c = take();
            if (c == '"') break;
            if (static_cast<unsigned char>(c) < 0x20) throw std::runtime_error("control character in JSON string");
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
                    std::uint32_t cp = parse_hex4();
                    if (cp >= 0xD800 && cp <= 0xDBFF) {
                        if (take() != '\\' || take() != 'u') throw std::runtime_error("invalid JSON surrogate pair");
                        std::uint32_t low = parse_hex4();
                        if (low < 0xDC00 || low > 0xDFFF) throw std::runtime_error("invalid JSON surrogate pair");
                        cp = 0x10000 + ((cp - 0xD800) << 10) + (low - 0xDC00);
                    } else if (cp >= 0xDC00 && cp <= 0xDFFF) {
                        throw std::runtime_error("invalid JSON surrogate");
                    }
                    append_utf8(result, cp);
                    break;
                }
                default: throw std::runtime_error("invalid JSON escape");
            }
        }
        return result;
    }

    Json parse_number() {
        std::size_t start = position_;
        if (peek() == '-') ++position_;
        if (peek() == '0') {
            ++position_;
        } else {
            if (peek() < '1' || peek() > '9') throw std::runtime_error("invalid JSON number");
            while (peek() >= '0' && peek() <= '9') ++position_;
        }
        if (peek() == '.') {
            ++position_;
            if (peek() < '0' || peek() > '9') throw std::runtime_error("invalid JSON number");
            while (peek() >= '0' && peek() <= '9') ++position_;
        }
        if (peek() == 'e' || peek() == 'E') {
            ++position_;
            if (peek() == '+' || peek() == '-') ++position_;
            if (peek() < '0' || peek() > '9') throw std::runtime_error("invalid JSON number");
            while (peek() >= '0' && peek() <= '9') ++position_;
        }
        double value = std::stod(std::string(input_.substr(start, position_ - start)));
        if (!std::isfinite(value)) throw std::runtime_error("invalid JSON number");
        return Json(value);
    }
};

static const std::map<std::string, std::map<std::string, std::string>> NODES = {
    {"node1", {{"always_available", "true"}, {"capacity", "medium"}, {"priority", "3"}, {"description", "Gateway"}}},
    {"node2", {{"always_available", "false"}, {"capacity", "high"}, {"priority", "1"}, {"description", "ARM Server"}}},
    {"node3", {{"always_available", "false"}, {"capacity", "medium"}, {"priority", "4"}, {"description", "AMD Server"}}},
    {"node4", {{"always_available", "false"}, {"capacity", "low"}, {"priority", "5"}, {"device", "Redmi Note 11S"}}},
    {"node5", {{"always_available", "false"}, {"capacity", "high"}, {"priority", "2"}, {"device", "Lenovo"}}},
    {"node6", {{"always_available", "false"}, {"device", "Lenovo (Docker)"}}}
};

static const std::map<std::string, std::set<std::string>> NODE_NAMES = {
    {"node2", {"openclaw-node2", "arm64-node", "v2202604104722449961", "v2202604104722449961.taild25fea.ts.net", "100.82.198.122"}},
    {"node3", {"openclaw-node3", "openclaw-node3.taild25fea.ts.net", "100.73.154.125"}},
    {"node4", {"openclaw-node4", "redmi-note-11s", "redmi-note-11s.taild25fea.ts.net", "100.94.134.39"}},
    {"node5", {"openclaw-node5", "windows node (lenovo-7)"}},
    {"node6", {"openclaw-node6"}}
};

static std::optional<std::string> run_openclaw_status() {
    int pipefd[2];
    if (pipe(pipefd) != 0) return std::nullopt;

    pid_t pid = fork();
    if (pid < 0) {
        close(pipefd[0]);
        close(pipefd[1]);
        return std::nullopt;
    }

    if (pid == 0) {
        dup2(pipefd[1], STDOUT_FILENO);
        int nullfd = open("/dev/null", O_WRONLY);
        if (nullfd >= 0) dup2(nullfd, STDERR_FILENO);
        close(pipefd[0]);
        close(pipefd[1]);
        if (nullfd >= 0) close(nullfd);
        execlp("openclaw", "openclaw", "nodes", "status", "--json", static_cast<char*>(nullptr));
        _exit(127);
    }

    close(pipefd[1]);
    std::string output;
    const auto deadline = std::chrono::steady_clock::now() + std::chrono::seconds(10);
    bool eof = false;
    bool child_done = false;
    int child_status = 0;

    while (!eof || !child_done) {
        auto now = std::chrono::steady_clock::now();
        if (now >= deadline) {
            kill(pid, SIGKILL);
            close(pipefd[0]);
            while (waitpid(pid, &child_status, 0) < 0 && errno == EINTR) {}
            return std::nullopt;
        }

        int remaining = static_cast<int>(
            std::chrono::duration_cast<std::chrono::milliseconds>(deadline - now).count());
        pollfd descriptor{pipefd[0], POLLIN | POLLHUP, 0};
        int poll_result = poll(&descriptor, 1, std::min(remaining, 100));
        if (poll_result < 0 && errno != EINTR) {
            kill(pid, SIGKILL);
            close(pipefd[0]);
            while (waitpid(pid, &child_status, 0) < 0 && errno == EINTR) {}
            return std::nullopt;
        }

        if (!eof && poll_result > 0) {
            std::array<char, 4096> buffer{};
            ssize_t count = read(pipefd[0], buffer.data(), buffer.size());
            if (count > 0) output.append(buffer.data(), static_cast<std::size_t>(count));
            else if (count == 0) eof = true;
            else if (errno != EINTR) eof = true;
        }

        if (!child_done) {
            pid_t result = waitpid(pid, &child_status, WNOHANG);
            if (result == pid) child_done = true;
            else if (result < 0 && errno != EINTR) {
                close(pipefd[0]);
                return std::nullopt;
            }
        }
    }
    close(pipefd[0]);

    if (!WIFEXITED(child_status) || WEXITSTATUS(child_status) != 0) return std::nullopt;
    return output;
}

using NodeStates = std::map<std::string, bool>;

std::optional<NodeStates> fetch_node_status() {
    try {
        auto result = run_openclaw_status();
        if (!result) return std::nullopt;

        Json payload = JsonParser(*result).parse();
        if (!payload.is_object() || !payload.get("nodes").is_array()) return std::nullopt;

        NodeStates states;
        for (const auto& entry : NODE_NAMES) states[entry.first] = false;

        for (const Json& item : payload.get("nodes").as_array()) {
            if (!item.is_object()) continue;
            std::set<std::string> names;
            for (const char* key : {"displayName", "nodeId", "remoteIp"}) {
                const Json& value = item.get(key);
                std::string name = value.is_string() ? value.as_string() : "";
                std::transform(name.begin(), name.end(), name.begin(),
                               [](unsigned char c) { return static_cast<char>(std::tolower(c)); });
                names.insert(std::move(name));
            }
            for (const auto& [node, aliases] : NODE_NAMES) {
                bool matches = false;
                for (const auto& name : names) {
                    if (aliases.contains(name)) {
                        matches = true;
                        break;
                    }
                }
                if (matches && item.get("connected") == Json(true)) states[node] = true;
            }
        }
        states["node1"] = true; // erfolgreicher Statusabruf des Gateways
        return states;
    } catch (...) {
        return std::nullopt;
    }
}

static std::uint64_t job_weight_bytes(const std::filesystem::path& script_path, std::size_t target_langs_count) {
    return static_cast<std::uint64_t>(std::filesystem::file_size(script_path)) *
           static_cast<std::uint64_t>(target_langs_count);
}

static std::string make_uuid() {
    std::array<unsigned char, 16> bytes{};
    std::random_device random;
    for (auto& byte : bytes) byte = static_cast<unsigned char>(random());
    bytes[6] = static_cast<unsigned char>((bytes[6] & 0x0F) | 0x40);
    bytes[8] = static_cast<unsigned char>((bytes[8] & 0x3F) | 0x80);

    static constexpr char hex[] = "0123456789abcdef";
    std::string result;
    result.reserve(36);
    for (std::size_t i = 0; i < bytes.size(); ++i) {
        if (i == 4 || i == 6 || i == 8 || i == 10) result.push_back('-');
        result.push_back(hex[bytes[i] >> 4]);
        result.push_back(hex[bytes[i] & 0x0F]);
    }
    return result;
}

class JobDispatcher {
public:
    std::string get_job_weight(const std::filesystem::path& script_path,
                               std::size_t target_langs_count = 1) const {
        if (!std::filesystem::exists(script_path)) return "medium";

        std::uint64_t total_work = job_weight_bytes(script_path, target_langs_count);
        if (total_work > 50000) return "heavy";
        if (total_work > 10000) return "medium";
        return "light";
    }

    std::optional<std::string> select_node(const std::string& job_weight) const {
        std::vector<std::string> preferred;
        if (job_weight == "heavy") {
            preferred = {"node1", "node2", "node5", "node6"};
        } else if (job_weight == "medium") {
            preferred = {"node1", "node2", "node3", "node6"};
        } else if (job_weight == "light") {
            preferred = {"node2", "node1", "node3", "node4"};
        } else {
            throw std::invalid_argument("Unknown job weight: " + job_weight);
        }

        auto states = fetch_node_status();
        for (const auto& node_id : preferred) {
            if (states) {
                auto it = states->find(node_id);
                if (it != states->end() && it->second) return node_id;
            }
        }
        return std::nullopt;
    }

    bool check_node_available(const std::string& node_id) const {
        auto states = fetch_node_status();
        if (!states) return false;
        auto it = states->find(node_id);
        return it != states->end() && it->second;
    }

    std::string execute_translation(const Json& job,
                                    const std::function<Json(const Json&)>& transport) const {
        return ::execute_translation(job, transport);
    }

    bool check_mobile_online() const {
        return check_node_available("node4");
    }

    Json dispatch(const std::filesystem::path& job_script,
                  std::optional<std::vector<std::string>> target_langs = std::nullopt,
                  std::optional<std::string> source_text = std::nullopt,
                  std::optional<std::string> source_language = std::nullopt) const {
        if (!target_langs) target_langs = std::vector<std::string>{"perl5"};

        const std::string weight = get_job_weight(job_script, target_langs->size());
        const auto selected_node = select_node(weight);
        const Json selected = selected_node ? Json(*selected_node) : Json(nullptr);

        Json::Array translation_jobs;
        for (const auto& language : *target_langs) {
            Json::Object job{
                {"job_id", Json(make_uuid())},
                {"source", Json(job_script.string())},
                {"target_language", Json(language)},
                {"selected_node", selected}
            };
            if (source_text) job["source_text"] = Json(*source_text);
            if (source_language) job["source_language"] = Json(*source_language);
            translation_jobs.emplace_back(std::move(job));
        }

        Json::Array languages;
        for (const auto& language : *target_langs) languages.emplace_back(language);

        return Json::Object{
            {"job", Json(job_script.string())},
            {"weight", Json(weight)},
            {"selected_node", selected},
            {"target_langs", Json(std::move(languages))},
            {"translation_jobs", Json(std::move(translation_jobs))},
            {"status", Json(selected_node ? "selected" : "unavailable")}
        };
    }
};

std::string execute_translation(const Json& job,
                                const std::function<Json(const Json&)>& transport) {
    const Json& selected_node = job.get("selected_node");
    if (selected_node.is_null() || (selected_node.is_string() && selected_node.as_string().empty()) || !transport) {
        throw std::runtime_error("no verified node or authorized translation transport");
    }

    Json response = transport(job);
    if (!response.is_object()) throw std::invalid_argument("invalid transport response");

    for (const char* key : {"job_id", "selected_node", "target_language"}) {
        if (!(response.get(key) == job.get(key))) {
            throw std::invalid_argument("transport response does not match job");
        }
    }

    const Json& code = response.get("code");
    if (response.get("status") != Json("ok") || !code.is_string() ||
        code.as_string().find_first_not_of(" \t\n\r\f\v") == std::string::npos) {
        throw std::invalid_argument("translation did not complete with code");
    }
    return code.as_string();
}

Json dispatch_abstraction_job(const std::filesystem::path& job_script,
                              const std::vector<std::string>& target_langs) {
    JobDispatcher dispatcher;
    return dispatcher.dispatch(job_script, target_langs);
}

static std::string optional_node_string(const std::optional<std::string>& node) {
    return node ? *node : "None";
}

static int print_usage_error(const std::string& message) {
    std::cerr << "dispatch_job: error: " << message << '\n'
              << "usage: dispatch_job --job JOB [--langs LANGS] [--weight {light,medium,heavy}] [--execute]\n";
    return 2;
}

int main(int argc, char* argv[]) {
    std::optional<std::string> job_arg;
    std::string langs_arg = "perl5";
    std::optional<std::string> forced_weight;
    bool execute = false;

    for (int i = 1; i < argc; ++i) {
        std::string arg = argv[i];
        auto next_value = [&](const std::string& option) -> std::optional<std::string> {
            if (i + 1 >= argc) {
                print_usage_error("argument " + option + ": expected one argument");
                return std::nullopt;
            }
            return std::string(argv[++i]);
        };

        if (arg == "--job" || arg == "-j") {
            auto value = next_value(arg);
            if (!value) return 2;
            job_arg = *value;
        } else if (arg == "--langs" || arg == "-l") {
            auto value = next_value(arg);
            if (!value) return 2;
            langs_arg = *value;
        } else if (arg == "--weight" || arg == "-w") {
            auto value = next_value(arg);
            if (!value) return 2;
            if (*value != "light" && *value != "medium" && *value != "heavy") {
                return print_usage_error("argument " + arg + ": invalid choice: '" + *value + "'");
            }
            forced_weight = *value;
        } else if (arg == "--execute" || arg == "-x") {
            execute = true;
        } else if (arg == "--help" || arg == "-h") {
            std::cout << "usage: dispatch_job --job JOB [--langs LANGS] [--weight {light,medium,heavy}] [--execute]\n"
                      << "\nDispatch job to optimal node\n";
            return 0;
        } else {
            return print_usage_error("unrecognized arguments: " + arg);
        }
    }

    if (!job_arg) return print_usage_error("the following arguments are required: --job");

    std::filesystem::path job_path(*job_arg);
    if (!std::filesystem::exists(job_path)) {
        std::cout << "❌ Job not found: " << job_path.string() << '\n';
        return 1;
    }

    JobDispatcher dispatcher;
    std::vector<std::string> target_langs;
    std::size_t start = 0;
    while (true) {
        std::size_t comma = langs_arg.find(',', start);
        if (comma == std::string::npos) {
            target_langs.push_back(langs_arg.substr(start));
            break;
        }
        target_langs.push_back(langs_arg.substr(start, comma - start));
        start = comma + 1;
    }

    std::string weight;
    try {
        weight = forced_weight ? *forced_weight
                               : dispatcher.get_job_weight(job_path, target_langs.size());
    } catch (const std::exception& error) {
        std::cerr << error.what() << '\n';
        return 1;
    }

    std::optional<std::string> selected_node;
    try {
        selected_node = dispatcher.select_node(weight);
    } catch (const std::exception& error) {
        std::cerr << error.what() << '\n';
        return 1;
    }

    std::uintmax_t size;
    try {
        size = std::filesystem::file_size(job_path);
    } catch (const std::exception& error) {
        std::cerr << error.what() << '\n';
        return 1;
    }

    std::cout << "📦 Job Dispatch Information\n";
    std::cout << std::string(50, '=') << '\n';
    std::cout << "Job: " << job_path.string() << '\n';
    std::cout << "Size: " << size << " bytes\n";
    std::cout << "Target langs: ";
    for (std::size_t i = 0; i < target_langs.size(); ++i) {
        if (i) std::cout << ", ";
        std::cout << target_langs[i];
    }
    std::cout << '\n';
    std::cout << "Job weight: " << weight << '\n';
    std::cout << "Selected node: " << optional_node_string(selected_node) << '\n';
    std::cout << std::string(50, '=') << '\n';

    if (execute) {
        std::cerr << "\nTranslation dispatch on " << optional_node_string(selected_node)
                  << " is not implemented.\n";
        return 1;
    }

    std::cout << "\n💡 To execute: " << argv[0] << " --job " << *job_arg << " --execute\n";
    return 0;
}
