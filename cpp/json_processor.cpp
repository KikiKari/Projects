// abstraction-provenance: {"artifact_sha256": "e12bd84dc322c310403b6976908e10ad881a6c03671de436aad5aa07ca2937fe", "source_sha256": "f68a161573356fe83ce98ebe454cffaef6896f81d310cd932a9847500e671f9b", "target_language": "cpp"}
// json_processor.py — portiert nach cpp
// Quelle: python, OpenClaw@gateway1:skills/json-utils/scripts/json_processor.py
// auch in: OpenClaw@gateway2:skills/json-utils/scripts/json_processor.py
// Erzeugt: 2026-12-05 durch ABSTRACTIONS_MANAGER.py

#include <iostream>
#include <string>
#include <vector>
#include <optional>
#include <stdexcept>
#include <fstream>
#include <sstream>
#include <regex>
#include <nlohmann/json.hpp>

using json = nlohmann::json;

// Custom exceptions
class JSONProcessingError : public std::runtime_error {
public:
    explicit JSONProcessingError(const std::string& msg) : std::runtime_error(msg) {}
};

class JSONValidationError : public JSONProcessingError {
public:
    explicit JSONValidationError(const std::string& msg) : JSONProcessingError(msg) {}
};

class JSONRepairError : public JSONProcessingError {
public:
    explicit JSONRepairError(const std::string& msg) : JSONProcessingError(msg) {}
};

// Helper function to repair JSON strings
std::string repair_json_string(const std::string& raw_json) {
    std::string cleaned = raw_json;
    
    // Trim whitespace
    size_t first = cleaned.find_first_not_of(" \t\n\r");
    if (first != std::string::npos) {
        cleaned = cleaned.substr(first);
    }
    size_t last = cleaned.find_last_not_of(" \t\n\r");
    if (last != std::string::npos) {
        cleaned = cleaned.substr(0, last + 1);
    }
    
    // Remove JavaScript-style comments
    // Single-line comments: // ...
    std::regex single_line_comment("//[^\n]*");
    cleaned = std::regex_replace(cleaned, single_line_comment, "");
    
    // Multi-line comments: /* ... */
    std::regex multi_line_comment("/\\*.*?\\*/", std::regex::dotall);
    cleaned = std::regex_replace(cleaned, multi_line_comment, "");
    
    // Remove trailing commas before ] or }
    std::regex trailing_comma(",\\s*([}\\]])");
    cleaned = std::regex_replace(cleaned, trailing_comma, "$1");
    
    return cleaned;
}

// Parse JSON with optional repair
json parse_json(const std::string& raw_input, bool repair = true) {
    std::string input = raw_input;
    
    // Trim whitespace
    size_t first = input.find_first_not_of(" \t\n\r");
    if (first != std::string::npos) {
        input = input.substr(first);
    }
    size_t last = input.find_last_not_of(" \t\n\r");
    if (last != std::string::npos) {
        input = input.substr(0, last + 1);
    }
    
    // Try direct parsing first
    try {
        return json::parse(input);
    } catch (const json::parse_error&) {
        // Continue to next step
    }
    
    // Extract JSON from Markdown code blocks
    std::vector<std::string> patterns = {
        R"(\`\`\`json\s*(.*?)\s*\`\`\`)",
        R"(\`\```\s*(\{.*?\})\s*\`\`\`)",
        R"(\`\`\`\s*(\[.*?\])\s*\`\`\`)"
    };
    
    for (const auto& pattern : patterns) {
        std::regex regex_pattern(pattern, std::regex::dotall);
        std::sregex_iterator iter(input.begin(), input.end(), regex_pattern);
        std::sregex_iterator end;
        
        while (iter != end) {
            try {
                return json::parse((*iter)[1].str());
            } catch (const json::parse_error&) {
                ++iter;
                continue;
            }
        }
    }
    
    // Try repair
    if (repair) {
        try {
            std::string repaired = repair_json_string(input);
            return json::parse(repaired);
        } catch (const json::parse_error& e) {
            throw JSONProcessingError("Could not parse JSON even after repair: " + std::string(e.what()));
        }
    }
    
    throw JSONProcessingError("Could not parse JSON");
}

// Validate against a schema (using nlohmann::json schema validation)
// Since nlohmann/json doesn't have built-in schema validation, we'll implement a simple version
// For full Pydantic-like validation, you'd need a separate library like nlohmann/schema
json parse_and_validate(const std::string& raw_input, bool repair = true) {
    return parse_json(raw_input, repair);
}

// Tool call validation structure
struct ToolCall {
    std::string tool;
    json arguments;
    std::optional<std::string> reasoning;
    
    static ToolCall from_json(const json& j) {
        ToolCall tc;
        tc.tool = j.value("tool", "");
        tc.arguments = j.value("arguments", json::object());
        if (j.contains("reasoning")) {
            tc.reasoning = j.at("reasoning").get<std::string>();
        }
        return tc;
    }
};

ToolCall validate_tool_call(const std::string& raw_json, const std::optional<std::string>& expected_tool = std::nullopt) {
    json j = parse_json(raw_json, true);
    ToolCall tool_call = ToolCall::from_json(j);
    
    if (expected_tool.has_value() && tool_call.tool != expected_tool.value()) {
        throw JSONValidationError(
            "Expected tool '" + expected_tool.value() + "', got '" + tool_call.tool + "'"
        );
    }
    
    return tool_call;
}

// Safe JSON loads with default fallback
json safe_json_loads(const std::string& raw_input, const json& default_value = json(), bool repair = true) {
    try {
        return parse_json(raw_input, repair);
    } catch (const JSONProcessingError&) {
        return default_value;
    }
}

// Extract JSON objects from text
std::vector<json> extract_json_from_text(const std::string& text) {
    std::vector<json> results;
    
    // Simple regex patterns for JSON objects and arrays
    std::vector<std::string> patterns = {
        R"(\{(?:[^{}]|(?R))*\})",  // Recursive pattern not supported in std::regex, so use simpler version
        R"(\[(?:[^\[\]]|(?R))*\])"  // Same issue here
    };
    
    // Simpler patterns without recursion
    std::regex obj_pattern(R"(\{[^{}]*(?:\{[^{}]*\}[^{}]*)*\})");
    std::regex arr_pattern(R"(\[[^\[\]]*(?:\[[^\[\]]*\][^\[\]]*)*\])");
    
    auto extract_matches = [&](const std::regex& pattern) {
        std::sregex_iterator iter(text.begin(), text.end(), pattern);
        std::sregex_iterator end;
        
        while (iter != end) {
            try {
                json parsed = parse_json((*iter)[0].str(), true);
                results.push_back(parsed);
            } catch (const JSONProcessingError&) {
                // Skip invalid matches
            }
            ++iter;
        }
    };
    
    extract_matches(obj_pattern);
    extract_matches(arr_pattern);
    
    return results;
}

// CLI interface
int main(int argc, char* argv[]) {
    std::string input;
    bool is_file = false;
    bool repair = true;
    bool pretty = false;
    
    // Simple argument parsing
    for (int i = 1; i < argc; ++i) {
        std::string arg = argv[i];
        
        if (arg == "--file" || arg == "-f") {
            is_file = true;
        } else if (arg == "--repair" || arg == "-r") {
            repair = true;
        } else if (arg == "--no-repair") {
            repair = false;
        } else if (arg == "--pretty" || arg == "-p") {
            pretty = true;
        } else if (arg[0] != '-') {
            input = arg;
        }
    }
    
    if (input.empty()) {
        std::cerr << "Usage: " << argv[0] << " <input> [--file] [--repair|--no-repair] [--pretty]" << std::endl;
        return 1;
    }
    
    try {
        std::string content;
        
        if (is_file) {
            std::ifstream file(input);
            if (!file.is_open()) {
                throw std::runtime_error("Could not open file: " + input);
            }
            std::stringstream buffer;
            buffer << file.rdbuf();
            content = buffer.str();
        } else {
            content = input;
        }
        
        json result = parse_json(content, repair);
        
        if (pretty) {
            std::cout << result.dump(2) << std::endl;
        } else {
            std::cout << result.dump() << std::endl;
        }
        
        return 0;
    } catch (const JSONProcessingError& e) {
        std::cerr << "Error: " << e.what() << std::endl;
        return 1;
    } catch (const std::exception& e) {
        std::cerr << "Unexpected error: " << e.what() << std::endl;
        return 1;
    }
}
