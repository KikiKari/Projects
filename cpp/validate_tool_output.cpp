// abstraction-provenance: {"artifact_sha256": "48944c7941e67a717dfcc255f6792bd3b34b8779f28d3a58c5809eb7dfed69c0", "source_sha256": "fa9702cab516ee001c6aed000a02fb03a668ab1c12ea14c1aa138a197804ee10", "target_language": "cpp"}
// validate_tool_output.py — portiert nach cpp
// Quelle: python, OpenClaw@gateway1:skills/json-utils/scripts/validate_tool_output.py
// auch in: OpenClaw@gateway2:skills/json-utils/scripts/validate_tool_output.py
// Erzeugt: 2026-12-21 durch ABSTRACTIONS_MANAGER.py

#include <algorithm>
#include <cctype>
#include <fstream>
#include <iostream>
#include <optional>
#include <regex>
#include <sstream>
#include <stdexcept>
#include <string>
#include <unordered_set>

#include <nlohmann/json.hpp>

using json = nlohmann::json;

class ValidationError : public std::runtime_error {
public:
    using std::runtime_error::runtime_error;
};

static std::string read_file(const std::string& path) {
    std::ifstream file(path, std::ios::binary);
    if (!file) {
        throw std::runtime_error("cannot open file '" + path + "'");
    }

    std::ostringstream contents;
    contents << file.rdbuf();
    if (file.bad()) {
        throw std::runtime_error("cannot read file '" + path + "'");
    }
    return contents.str();
}

static std::string trim(const std::string& value) {
    const auto first = value.find_first_not_of(" \t\n\r");
    if (first == std::string::npos) {
        return "";
    }
    const auto last = value.find_last_not_of(" \t\n\r");
    return value.substr(first, last - first + 1);
}

static std::string repair_json_text(const std::string& input) {
    std::string text = trim(input);

    // Entfernt gegebenenfalls Markdown-Code-Zäune.
    if (text.rfind("```", 0) == 0) {
        const auto first_newline = text.find('\n');
        if (first_newline != std::string::npos) {
            text.erase(0, first_newline + 1);
        }
        const auto fence = text.rfind("```");
        if (fence != std::string::npos) {
            text.erase(fence);
        }
        text = trim(text);
    }

    // Extrahiert das erste vollständige JSON-Objekt oder -Array.
    const auto start = text.find_first_of("{[");
    if (start != std::string::npos) {
        std::vector<char> stack;
        bool in_string = false;
        bool escaped = false;
        std::size_t end = std::string::npos;

        for (std::size_t i = start; i < text.size(); ++i) {
            const char c = text[i];
            if (in_string) {
                if (escaped) {
                    escaped = false;
                } else if (c == '\\') {
                    escaped = true;
                } else if (c == '"') {
                    in_string = false;
                }
                continue;
            }

            if (c == '"') {
                in_string = true;
            } else if (c == '{' || c == '[') {
                stack.push_back(c);
            } else if (c == '}' || c == ']') {
                if (!stack.empty()) {
                    stack.pop_back();
                    if (stack.empty()) {
                        end = i;
                        break;
                    }
                }
            }
        }

        if (end != std::string::npos) {
            text = text.substr(start, end - start + 1);
        }
    }

    // Setzt unquotierte Schlüssel in Anführungszeichen.
    static const std::regex unquoted_key(
        R"(([{,]\s*)([A-Za-z_][A-Za-z0-9_-]*)(\s*:))");
    text = std::regex_replace(text, unquoted_key, "$1\"$2\"$3");

    // Entfernt überflüssige Kommata vor schließenden Klammern.
    std::string result;
    result.reserve(text.size());
    bool in_string = false;
    bool escaped = false;
    for (std::size_t i = 0; i < text.size(); ++i) {
        const char c = text[i];
        if (in_string) {
            result.push_back(c);
            if (escaped) {
                escaped = false;
            } else if (c == '\\') {
                escaped = true;
            } else if (c == '"') {
                in_string = false;
            }
            continue;
        }

        if (c == '"') {
            in_string = true;
            result.push_back(c);
        } else if (c == ',') {
            std::size_t next = i + 1;
            while (next < text.size() &&
                   std::isspace(static_cast<unsigned char>(text[next]))) {
                ++next;
            }
            if (next == text.size() || (text[next] != '}' && text[next] != ']')) {
                result.push_back(c);
            }
        } else {
            result.push_back(c);
        }
    }

    return result;
}

static bool is_required(const std::unordered_set<std::string>& required,
                        const std::string& field) {
    return required.find(field) != required.end();
}

static json coerce_value(const json& value,
                         const std::string& type,
                         bool strict,
                         bool optional,
                         const std::string& field) {
    if (value.is_null()) {
        if (optional) {
            return nullptr;
        }
        throw ValidationError("field '" + field + "' may not be null");
    }

    if (type == "string") {
        if (value.is_string()) {
            return value;
        }
        if (strict) {
            throw ValidationError("field '" + field + "' must be a string");
        }
        if (value.is_boolean()) {
            return value.get<bool>() ? "True" : "False";
        }
        if (value.is_number()) {
            return value.dump();
        }
        throw ValidationError("field '" + field + "' must be a string");
    }

    if (type == "integer") {
        if (value.is_number_integer() && !value.is_boolean()) {
            return value;
        }
        if (strict) {
            throw ValidationError("field '" + field + "' must be an integer");
        }
        if (value.is_number_float()) {
            const double number = value.get<double>();
            if (std::isfinite(number) && std::trunc(number) == number) {
                return static_cast<long long>(number);
            }
        } else if (value.is_boolean()) {
            return value.get<bool>() ? 1 : 0;
        } else if (value.is_string()) {
            try {
                std::size_t consumed = 0;
                const auto text = value.get<std::string>();
                const long long number = std::stoll(text, &consumed);
                if (consumed == text.size()) {
                    return number;
                }
            } catch (...) {
            }
        }
        throw ValidationError("field '" + field + "' must be an integer");
    }

    if (type == "number") {
        if (value.is_number() && !value.is_boolean()) {
            return value;
        }
        if (strict) {
            throw ValidationError("field '" + field + "' must be a number");
        }
        if (value.is_boolean()) {
            return value.get<bool>() ? 1 : 0;
        }
        if (value.is_string()) {
            try {
                std::size_t consumed = 0;
                const auto text = value.get<std::string>();
                const double number = std::stod(text, &consumed);
                if (consumed == text.size() && std::isfinite(number)) {
                    return number;
                }
            } catch (...) {
            }
        }
        throw ValidationError("field '" + field + "' must be a number");
    }

    if (type == "boolean") {
        if (value.is_boolean()) {
            return value;
        }
        if (!strict) {
            if (value.is_number_integer()) {
                const auto number = value.get<long long>();
                if (number == 0 || number == 1) {
                    return number == 1;
                }
            } else if (value.is_string()) {
                std::string text = value.get<std::string>();
                std::transform(text.begin(), text.end(), text.begin(),
                               [](unsigned char c) { return static_cast<char>(std::tolower(c)); });
                if (text == "true" || text == "1" || text == "yes" || text == "on" || text == "y") {
                    return true;
                }
                if (text == "false" || text == "0" || text == "no" || text == "off" || text == "n") {
                    return false;
                }
            }
        }
        throw ValidationError("field '" + field + "' must be a boolean");
    }

    if (type == "array") {
        if (value.is_array()) {
            return value;
        }
        throw ValidationError("field '" + field + "' must be an array");
    }

    if (type == "object") {
        if (value.is_object()) {
            return value;
        }
        throw ValidationError("field '" + field + "' must be an object");
    }

    return value;
}

static json validate_object(const json& parsed, const json& schema, bool strict) {
    if (!parsed.is_object()) {
        throw ValidationError("tool output must be a JSON object");
    }
    if (!schema.is_object()) {
        throw ValidationError("schema must be a JSON object");
    }

    const json properties = schema.value("properties", json::object());
    if (!properties.is_object()) {
        throw ValidationError("schema properties must be an object");
    }

    std::unordered_set<std::string> required;
    const json required_list = schema.value("required", json::array());
    if (required_list.is_array()) {
        for (const auto& item : required_list) {
            if (item.is_string()) {
                required.insert(item.get<std::string>());
            }
        }
    }

    json result = json::object();

    for (auto it = properties.begin(); it != properties.end(); ++it) {
        const std::string field = it.key();
        const json field_info = it.value();
        const std::string type =
            field_info.is_object() ? field_info.value("type", std::string("string"))
                                   : std::string("string");
        const bool optional = !is_required(required, field);

        if (parsed.contains(field)) {
            result[field] = coerce_value(parsed.at(field), type, strict, optional, field);
        } else if (field_info.is_object() && field_info.contains("default")) {
            result[field] = field_info.at("default");
        } else if (optional) {
            result[field] = nullptr;
        } else {
            throw ValidationError("field '" + field + "' is required");
        }
    }

    return result;
}

static void print_usage_error(const std::string& message) {
    std::cerr << "usage: validate_tool_output [--schema SCHEMA] [--file] [--repair] "
                 "[--strict] json_input\n"
              << "validate_tool_output: error: " << message << '\n';
}

int main(int argc, char* argv[]) {
    std::string json_input;
    std::string schema_path;
    bool input_is_file = false;
    bool repair = true;
    bool strict = false;
    bool have_input = false;

    for (int i = 1; i < argc; ++i) {
        const std::string arg = argv[i];

        if (arg == "--schema" || arg == "-s") {
            if (i + 1 >= argc) {
                print_usage_error("argument " + arg + ": expected one argument");
                return 2;
            }
            schema_path = argv[++i];
        } else if (arg == "--file" || arg == "-f") {
            input_is_file = true;
        } else if (arg == "--repair" || arg == "-r") {
            repair = true;
        } else if (arg == "--strict") {
            strict = true;
        } else if (arg == "--help" || arg == "-h") {
            std::cout << "usage: validate_tool_output [--schema SCHEMA] [--file] "
                         "[--repair] [--strict] json_input\n"
                         "Validate tool output against schema\n";
            return 0;
        } else if (!arg.empty() && arg[0] == '-') {
            print_usage_error("unrecognized arguments: " + arg);
            return 2;
        } else if (!have_input) {
            json_input = arg;
            have_input = true;
        } else {
            print_usage_error("unrecognized arguments: " + arg);
            return 2;
        }
    }

    if (schema_path.empty()) {
        print_usage_error("the following arguments are required: --schema/-s");
        return 2;
    }
    if (!have_input) {
        print_usage_error("the following arguments are required: json_input");
        return 2;
    }

    json schema;
    try {
        schema = json::parse(read_file(schema_path));
    } catch (const std::exception& e) {
        std::cerr << "Error loading schema: " << e.what() << '\n';
        return 1;
    }

    std::string raw_input;
    try {
        raw_input = input_is_file ? read_file(json_input) : json_input;
    } catch (const std::exception& e) {
        std::cerr << "Error loading input: " << e.what() << '\n';
        return 1;
    }

    try {
        json parsed;
        try {
            parsed = json::parse(raw_input);
        } catch (const json::exception&) {
            if (!repair) {
                throw;
            }
            try {
                parsed = json::parse(repair_json_text(raw_input));
            } catch (const json::exception& e) {
                throw ValidationError(e.what());
            }
        }

        const json result = validate_object(parsed, schema, strict);
        std::cout << result.dump(2, ' ', false) << '\n';
    } catch (const ValidationError& e) {
        std::cerr << "Validation error: " << e.what() << '\n';
        return 1;
    } catch (const json::exception& e) {
        std::cerr << "Validation error: " << e.what() << '\n';
        return 1;
    }

    return 0;
}
