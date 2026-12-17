// abstraction-provenance: {"artifact_sha256": "28086f34d34e59d84d0a4c25643ed31eb2fb9e719dbd20449817cdc93e2d1322", "source_sha256": "f55ff3c9a1d0fb13ff0d5dd08f91e1c1a304c7d83f3d1bb93f165f2437d276b9", "target_language": "cpp"}
// json_schema_validator.py — portiert nach cpp
// Quelle: python, OpenClaw@gateway1:skills/json-utils/scripts/json_schema_validator.py
// auch in: OpenClaw@gateway2:skills/json-utils/scripts/json_schema_validator.py
// Erzeugt: 2026-12-17 durch ABSTRACTIONS_MANAGER.py

#include <iostream>
#include <fstream>
#include <sstream>
#include <string>
#include <variant>
#include <vector>
#include <map>
#include <memory>
#include <stdexcept>
#include <filesystem>
#include <optional>
#include <algorithm>
#include <cctype>

namespace fs = std::filesystem;

// --- JSON Types ---

using JsonValue = std::variant<std::nullptr_t, bool, double, std::string, std::vector<JsonValue>, std::map<std::string, JsonValue>>;

// --- JSON Parser (minimal implementation) ---

class JsonParser {
public:
    static JsonValue parse(const std::string& input) {
        JsonParser parser(input);
        return parser.parseValue();
    }

private:
    std::string input;
    size_t pos = 0;

    JsonParser(const std::string& s) : input(s) {}

    void skipWhitespace() {
        while (pos < input.size() && std::isspace(static_cast<unsigned char>(input[pos]))) {
            ++pos;
        }
    }

    char peek() const {
        return pos < input.size() ? input[pos] : '\0';
    }

    char consume() {
        return pos < input.size() ? input[pos++] : '\0';
    }

    void expect(char c) {
        skipWhitespace();
        if (consume() != c) {
            throw std::runtime_error("Expected '" + std::string(1, c) + "'");
        }
    }

    std::string parseString() {
        expect('"');
        std::string result;
        while (true) {
            char c = consume();
            if (c == '"') break;
            if (c == '\\') {
                c = consume();
                switch (c) {
                    case '"': result += '"'; break;
                    case '\\': result += '\\'; break;
                    case '/': result += '/'; break;
                    case 'b': result += '\b'; break;
                    case 'f': result += '\f'; break;
                    case 'n': result += '\n'; break;
                    case 'r': result += '\r'; break;
                    case 't': result += '\t'; break;
                    case 'u': {
                        std::string hex = input.substr(pos, 4);
                        pos += 4;
                        char32_t cp = static_cast<char32_t>(std::stoul(hex, nullptr, 16));
                        if (cp >= 0x10000) {
                            // surrogate pair
                            char32_t lead = 0xD800 + ((cp - 0x10000) >> 10);
                            char32_t trail = 0xDC00 + ((cp - 0x10000) & 0x3FF);
                            result += encodeUtf8(lead);
                            result += encodeUtf8(trail);
                        } else {
                            result += encodeUtf8(cp);
                        }
                        break;
                    }
                    default:
                        throw std::runtime_error("Invalid escape sequence");
                }
            } else {
                result += c;
            }
        }
        return result;
    }

    std::string encodeUtf8(char32_t cp) {
        std::string result;
        if (cp < 0x80) {
            result += static_cast<char>(cp);
        } else if (cp < 0x800) {
            result += static_cast<char>(0xC0 | (cp >> 6));
            result += static_cast<char>(0x80 | (cp & 0x3F));
        } else if (cp < 0x10000) {
            result += static_cast<char>(0xE0 | (cp >> 12));
            result += static_cast<char>(0x80 | ((cp >> 6) & 0x3F));
            result += static_cast<char>(0x80 | (cp & 0x3F));
        } else {
            result += static_cast<char>(0xF0 | (cp >> 18));
            result += static_cast<char>(0x80 | ((cp >> 12) & 0x3F));
            result += static_cast<char>(0x80 | ((cp >> 6) & 0x3F));
            result += static_cast<char>(0x80 | (cp & 0x3F));
        }
        return result;
    }

    double parseNumber() {
        size_t start = pos;
        if (input[pos] == '-') ++pos;
        if (input[pos] == '0') {
            ++pos;
        } else if (std::isdigit(static_cast<unsigned char>(input[pos]))) {
            while (std::isdigit(static_cast<unsigned char>(input[pos]))) ++pos;
        } else {
            throw std::runtime_error("Invalid number");
        }
        if (input[pos] == '.') {
            ++pos;
            if (!std::isdigit(static_cast<unsigned char>(input[pos]))) {
                throw std::runtime_error("Invalid number");
            }
            while (std::isdigit(static_cast<unsigned char>(input[pos]))) ++pos;
        }
        if (input[pos] == 'e' || input[pos] == 'E') {
            ++pos;
            if (input[pos] == '+' || input[pos] == '-') ++pos;
            if (!std::isdigit(static_cast<unsigned char>(input[pos]))) {
                throw std::runtime_error("Invalid number");
            }
            while (std::isdigit(static_cast<unsigned char>(input[pos]))) ++pos;
        }
        return std::stod(input.substr(start, pos - start));
    }

    JsonValue parseValue() {
        skipWhitespace();
        char c = peek();
        if (c == '"') return parseString();
        if (c == '{') return parseObject();
        if (c == '[') return parseArray();
        if (c == 't') {
            if (input.substr(pos, 4) == "true") {
                pos += 4;
                return true;
            }
            throw std::runtime_error("Invalid token");
        }
        if (c == 'f') {
            if (input.substr(pos, 5) == "false") {
                pos += 5;
                return false;
            }
            throw std::runtime_error("Invalid token");
        }
        if (c == 'n') {
            if (input.substr(pos, 4) == "null") {
                pos += 4;
                return nullptr;
            }
            throw std::runtime_error("Invalid token");
        }
        if (c == '-' || std::isdigit(static_cast<unsigned char>(c))) {
            return parseNumber();
        }
        throw std::runtime_error("Unexpected character: " + std::string(1, c));
    }

    JsonValue parseObject() {
        expect('{');
        std::map<std::string, JsonValue> obj;
        skipWhitespace();
        if (peek() == '}') {
            ++pos;
            return obj;
        }
        while (true) {
            skipWhitespace();
            std::string key = parseString();
            skipWhitespace();
            expect(':');
            skipWhitespace();
            obj[key] = parseValue();
            skipWhitespace();
            if (peek() == '}') {
                ++pos;
                break;
            }
            expect(',');
        }
        return obj;
    }

    JsonValue parseArray() {
        expect('[');
        std::vector<JsonValue> arr;
        skipWhitespace();
        if (peek() == ']') {
            ++pos;
            return arr;
        }
        while (true) {
            skipWhitespace();
            arr.push_back(parseValue());
            skipWhitespace();
            if (peek() == ']') {
                ++pos;
                break;
            }
            expect(',');
        }
        return arr;
    }
};

// --- JSON Schema Validator (Draft 7/2020-12) ---

class SchemaValidator {
public:
    static void validate(const JsonValue& data, const JsonValue& schema) {
        SchemaValidator validator(schema);
        validator.validateValue(data, schema);
    }

private:
    JsonValue schema;

    SchemaValidator(const JsonValue& s) : schema(s) {}

    const JsonValue& getSchemaProperty(const JsonValue& schema, const std::string& key) {
        const auto& s = std::get<std::map<std::string, JsonValue>>(schema);
        static const JsonValue nullVal = nullptr;
        auto it = s.find(key);
        return (it != s.end()) ? it->second : nullVal;
    }

    bool isType(const JsonValue& value, const std::string& type) {
        if (type == "null") return std::holds_alternative<std::nullptr_t>(value);
        if (type == "boolean") return std::holds_alternative<bool>(value);
        if (type == "number") return std::holds_alternative<double>(value);
        if (type == "integer") {
            if (!std::holds_alternative<double>(value)) return false;
            double d = std::get<double>(value);
            return d == static_cast<int>(d);
        }
        if (type == "string") return std::holds_alternative<std::string>(value);
        if (type == "array") return std::holds_alternative<std::vector<JsonValue>>(value);
        if (type == "object") return std::holds_alternative<std::map<std::string, JsonValue>>(value);
        return false;
    }

    void validateValue(const JsonValue& data, const JsonValue& schema) {
        if (std::holds_alternative<std::map<std::string, JsonValue>>(schema)) {
            const auto& s = std::get<std::map<std::string, JsonValue>>(schema);
            auto typeIt = s.find("type");
            if (typeIt != s.end()) {
                const auto& typeVal = typeIt->second;
                if (std::holds_alternative<std::string>(typeVal)) {
                    if (!isType(data, std::get<std::string>(typeVal))) {
                        throw std::runtime_error("Type mismatch: expected " + std::get<std::string>(typeVal));
                    }
                } else if (std::holds_alternative<std::vector<JsonValue>>(typeVal)) {
                    const auto& types = std::get<std::vector<JsonValue>>(typeVal);
                    bool matched = false;
                    for (const auto& t : types) {
                        if (std::holds_alternative<std::string>(t) && isType(data, std::get<std::string>(t))) {
                            matched = true;
                            break;
                        }
                    }
                    if (!matched) {
                        throw std::runtime_error("Type mismatch: expected one of given types");
                    }
                }
            }

            // String validations
            if (std::holds_alternative<std::string>(data)) {
                const auto& str = std::get<std::string>(data);
                auto enumIt = s.find("enum");
                if (enumIt != s.end()) {
                    const auto& enumList = std::get<std::vector<JsonValue>>(enumIt->second);
                    bool found = false;
                    for (const auto& e : enumList) {
                        if (std::holds_alternative<std::string>(e) && std::get<std::string>(e) == str) {
                            found = true;
                            break;
                        }
                    }
                    if (!found) {
                        throw std::runtime_error("Value not in enum");
                    }
                }
                auto patternIt = s.find("pattern");
                if (patternIt != s.end()) {
                    // Minimal regex support: only simple patterns
                    std::string pattern = std::get<std::string>(patternIt->second);
                    if (!matchesPattern(str, pattern)) {
                        throw std::runtime_error("String does not match pattern");
                    }
                }
                auto minLengthIt = s.find("minLength");
                if (minLengthIt != s.end()) {
                    int minLen = static_cast<int>(std::get<double>(minLengthIt->second));
                    if (static_cast<int>(str.length()) < minLen) {
                        throw std::runtime_error("String too short");
                    }
                }
            }

            // Number validations
            if (std::holds_alternative<double>(data)) {
                double num = std::get<double>(data);
                auto minimumIt = s.find("minimum");
                if (minimumIt != s.end()) {
                    double minVal = std::get<double>(minimumIt->second);
                    if (num < minVal) {
                        throw std::runtime_error("Number below minimum");
                    }
                }
                auto maximumIt = s.find("maximum");
                if (maximumIt != s.end()) {
                    double maxVal = std::get<double>(maximumIt->second);
                    if (num > maxVal) {
                        throw std::runtime_error("Number above maximum");
                    }
                }
            }

            // Object validations
            if (std::holds_alternative<std::map<std::string, JsonValue>>(data)) {
                const auto& obj = std::get<std::map<std::string, JsonValue>>(data);
                auto propsIt = s.find("properties");
                if (propsIt != s.end()) {
                    const auto& props = std::get<std::map<std::string, JsonValue>>(propsIt->second);
                    for (const auto& [key, propSchema] : props) {
                        auto it = obj.find(key);
                        if (it != obj.end()) {
                            validateValue(it->second, propSchema);
                        }
                    }
                }
                auto requiredIt = s.find("required");
                if (requiredIt != s.end()) {
                    const auto& required = std::get<std::vector<JsonValue>>(requiredIt->second);
                    for (const auto& req : required) {
                        if (std::holds_alternative<std::string>(req)) {
                            if (obj.find(std::get<std::string>(req)) == obj.end()) {
                                throw std::runtime_error("Missing required property: " + std::get<std::string>(req));
                            }
                        }
                    }
                }
            }

            // Array validations
            if (std::holds_alternative<std::vector<JsonValue>>(data)) {
                const auto& arr = std::get<std::vector<JsonValue>>(data);
                auto itemsIt = s.find("items");
                if (itemsIt != s.end()) {
                    const auto& itemSchema = itemsIt->second;
                    for (const auto& item : arr) {
                        validateValue(item, itemSchema);
                    }
                }
                auto minItemsIt = s.find("minItems");
                if (minItemsIt != s.end()) {
                    int minItems = static_cast<int>(std::get<double>(minItemsIt->second));
                    if (static_cast<int>(arr.size()) < minItems) {
                        throw std::runtime_error("Array too short");
                    }
                }
            }
        }
    }

    bool matchesPattern(const std::string& str, const std::string& pattern) {
        // Very minimal regex support: only '^...$' and simple character classes
        if (pattern.empty()) return true;
        if (pattern[0] == '^') {
            return matchPattern(str, pattern.substr(1));
        }
        return false;
    }

    bool matchPattern(const std::string& str, const std::string& pattern) {
        if (pattern.empty()) return str.empty();
        if (pattern[0] == '$') return str.empty();
        if (str.empty()) return false;

        if (pattern[0] == '[') {
            size_t end = pattern.find(']');
            if (end == std::string::npos) return false;
            std::string chars = pattern.substr(1, end - 1);
            bool negated = !chars.empty() && chars[0] == '^';
            if (negated) chars = chars.substr(1);
            bool found = false;
            for (char c : chars) {
                if (c == str[0]) {
                    found = true;
                    break;
                }
            }
            if (negated) found = !found;
            if (!found) return false;
            return matchPattern(str.substr(1), pattern.substr(end + 1));
        }

        if (pattern[0] == '.') {
            return matchPattern(str.substr(1), pattern.substr(1));
        }

        if (pattern[0] == str[0]) {
            return matchPattern(str.substr(1), pattern.substr(1));
        }

        return false;
    }
};

// --- Custom Exceptions ---

class JSONProcessingError : public std::runtime_error {
public:
    explicit JSONProcessingError(const std::string& msg) : std::runtime_error(msg) {}
};

class SchemaValidationError : public std::runtime_error {
public:
    explicit SchemaValidationError(const std::string& msg) : std::runtime_error(msg) {}
};

// --- Helper Functions ---

JsonValue loadSchema(const JsonValue& schemaSource) {
    if (std::holds_alternative<std::map<std::string, JsonValue>>(schemaSource)) {
        return schemaSource;
    }
    if (std::holds_alternative<std::string>(schemaSource)) {
        const std::string& src = std::get<std::string>(schemaSource);
        fs::path path(src);
        if (fs::exists(path)) {
            std::ifstream file(path);
            if (!file) {
                throw SchemaValidationError("Cannot open schema file: " + src);
            }
            std::stringstream buffer;
            buffer << file.rdbuf();
            try {
                return JsonParser::parse(buffer.str());
            } catch (const std::exception& e) {
                throw SchemaValidationError("Invalid JSON in schema file: " + std::string(e.what()));
            }
        }
        try {
            return JsonParser::parse(src);
        } catch (const std::exception& e) {
            throw SchemaValidationError("Schema not found or invalid: " + src);
        }
    }
    throw SchemaValidationError("Invalid schema source type");
}

void validateWithJsonschema(const JsonValue& data, const JsonValue& schema) {
    JsonValue schemaDict = loadSchema(schema);
    SchemaValidator::validate(data, schemaDict);
}

JsonValue parseJson(const std::string& input, bool repair = true) {
    try {
        return JsonParser::parse(input);
    } catch (const std::exception& e) {
        if (repair) {
            // Minimal repair: try to fix trailing commas and unquoted keys
            std::string repaired = input;
            // Remove trailing commas in objects and arrays
            size_t i = repaired.size();
            while (i > 0) {
                --i;
                if (repaired[i] == ',') {
                    size_t j = i + 1;
                    while (j < repaired.size() && std::isspace(static_cast<unsigned char>(repaired[j]))) ++j;
                    if (j < repaired.size() && (repaired[j] == '}' || repaired[j] == ']')) {
                        repaired.erase(i, 1);
                        continue;
                    }
                }
                break;
            }
            try {
                return JsonParser::parse(repaired);
            } catch (const std::exception&) {
                throw JSONProcessingError("Failed to parse JSON: " + std::string(e.what()));
            }
        }
        throw JSONProcessingError("Failed to parse JSON: " + std::string(e.what()));
    }
}

JsonValue validateAndConvert(const std::string& rawInput, const JsonValue& schema, bool repair = true) {
    JsonValue data = parseJson(rawInput, repair);
    validateWithJsonschema(data, schema);
    return data;
}

// --- SchemaBuilder ---

class SchemaBuilder {
public:
    static JsonValue object(const std::map<std::string, JsonValue>& properties, 
                            const std::optional<std::vector<std::string>>& required = std::nullopt) {
        JsonValue schema = std::map<std::string, JsonValue>{
            {"type", "object"},
            {"properties", properties}
        };
        if (required) {
            std::vector<JsonValue> reqVec;
            for (const auto& r : *required) {
                reqVec.push_back(r);
            }
            std::get<std::map<std::string, JsonValue>>(schema)["required"] = reqVec;
        }
        return schema;
    }

    static JsonValue string(const std::optional<std::vector<std::string>>& enumValues = std::nullopt,
                            const std::optional<std::string>& pattern = std::nullopt,
                            std::optional<int> minLength = std::nullopt) {
        JsonValue schema = std::map<std::string, JsonValue>{{"type", "string"}};
        if (enumValues) {
            std::vector<JsonValue> enumVec;
            for (const auto& e : *enumValues) {
                enumVec.push_back(e);
            }
            std::get<std::map<std::string, JsonValue>>(schema)["enum"] = enumVec;
        }
        if (pattern) {
            std::get<std::map<std::string, JsonValue>>(schema)["pattern"] = *pattern;
        }
        if (minLength) {
            std::get<std::map<std::string, JsonValue>>(schema)["minLength"] = static_cast<double>(*minLength);
        }
        return schema;
    }

    static JsonValue integer(std::optional<int> minimum = std::nullopt, 
                             std::optional<int> maximum = std::nullopt) {
        JsonValue schema = std::map<std::string, JsonValue>{{"type", "integer"}};
        if (minimum) {
            std::get<std::map<std::string, JsonValue>>(schema)["minimum"] = static_cast<double>(*minimum);
        }
        if (maximum) {
            std::get<std::map<std::string, JsonValue>>(schema)["maximum"] = static_cast<double>(*maximum);
        }
        return schema;
    }

    static JsonValue array(const JsonValue& items, std::optional<int> minItems = std::nullopt) {
        JsonValue schema = std::map<std::string, JsonValue>{
            {"type", "array"},
            {"items", items}
        };
        if (minItems) {
            std::get<std::map<std::string, JsonValue>>(schema)["minItems"] = static_cast<double>(*minItems);
        }
        return schema;
    }
};

// --- JSON Serialization ---

std::string jsonToString(const JsonValue& value, int indent = 0) {
    std::string result;
    std::string ind(indent, ' ');
    std::string ind2(indent + 2, ' ');

    if (std::holds_alternative<std::nullptr_t>(value)) {
        return "null";
    }
    if (std::holds_alternative<bool>(value)) {
        return std::get<bool>(value) ? "true" : "false";
    }
    if (std::holds_alternative<double>(value)) {
        double d = std::get<double>(value);
        if (d == static_cast<int>(d)) {
            return std::to_string(static_cast<int>(d));
        }
        return std::to_string(d);
    }
    if (std::holds_alternative<std::string>(value)) {
        std::string s = std::get<std::string>(value);
        std::string escaped = "\"";
        for (char c : s) {
            switch (c) {
                case '"': escaped += "\\\""; break;
                case '\\': escaped += "\\\\"; break;
                case '\b': escaped += "\\b"; break;
                case '\f': escaped += "\\f"; break;
                case '\n': escaped += "\\n"; break;
                case '\r': escaped += "\\r"; break;
                case '\t': escaped += "\\t"; break;
                default:
                    if (static_cast<unsigned char>(c) < 0x20) {
                        char buf[8];
                        snprintf(buf, sizeof(buf), "\\u%04x", static_cast<unsigned char>(c));
                        escaped += buf;
                    } else {
                        escaped += c;
                    }
            }
        }
        escaped += "\"";
        return escaped;
    }
    if (std::holds_alternative<std::vector<JsonValue>>(value)) {
        const auto& arr = std::get<std::vector<JsonValue>>(value);
        if (arr.empty()) {
            return "[]";
        }
        result = "[\n";
        for (size_t i = 0; i < arr.size(); ++i) {
            result += ind2 + jsonToString(arr[i], indent + 2);
            if (i < arr.size() - 1) result += ",";
            result += "\n";
        }
        result += ind + "]";
        return result;
    }
    if (std::holds_alternative<std::map<std::string, JsonValue>>(value)) {
        const auto& obj = std::get<std::map<std::string, JsonValue>>(value);
        if (obj.empty()) {
            return "{}";
        }
        result = "{\n";
        size_t i = 0;
        for (const auto& [key, val] : obj) {
            result += ind2 + "\"" + key + "\": " + jsonToString(val, indent + 2);
            if (i < obj.size() - 1) result += ",";
            result += "\n";
            ++i;
        }
        result += ind + "}";
        return result;
    }
    return "null";
}

// --- Main Function ---

int main(int argc, char* argv[]) {
    std::string input;
    std::string schemaPath;
    bool isFile = false;
    bool repair = true;

    // Simple argument parsing
    for (int i = 1; i < argc; ++i) {
        std::string arg = argv[i];
        if (arg == "--schema" || arg == "-s") {
            if (i + 1 < argc) {
                schemaPath = argv[++i];
            } else {
                std::cerr << "Error: --schema requires an argument" << std::endl;
                return 1;
            }
        } else if (arg == "--file" || arg == "-f") {
            isFile = true;
        } else if (arg == "--repair" || arg == "-r") {
            repair = true;
        } else if (arg[0] != '-') {
            input = arg;
        }
    }

    if (schemaPath.empty()) {
        std::cerr << "Error: --schema is required" << std::endl;
        return 1;
    }

    // Load input
    if (isFile || fs::exists(input)) {
        std::ifstream file(input);
        if (!file) {
            std::cerr << "Error: Cannot open input file: " << input << std::endl;
            return 1;
        }
        std::stringstream buffer;
        buffer << file.rdbuf();
        input = buffer.str();
    }

    try {
        JsonValue result = validateAndConvert(input, schemaPath, repair);
        std::cout << jsonToString(result, 2) << std::endl;
        std::cerr << "\n✓ Validation passed" << std::endl;
    } catch (const JSONProcessingError& e) {
        std::cerr << "✗ Validation failed: " << e.what() << std::endl;
        return 1;
    } catch (const SchemaValidationError& e) {
        std::cerr << "✗ Validation failed: " << e.what() << std::endl;
        return 1;
    }

    return 0;
}
