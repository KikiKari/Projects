// abstraction-provenance: {"artifact_sha256": "a7491bfdc6a38c3bbd0067f2990420a50d0927be72162eb155c03141b2b327d3", "source_sha256": "3e3cdceba2daa893e260551c8c5f09937f94be1153307185c7fc7c24c0896750", "target_language": "cpp"}
// quick_validate.py — portiert nach cpp
// Quelle: python, OpenClaw@gateway1:skills/skill-creator/scripts/quick_validate.py
// auch in: OpenClaw@gateway2:skills/skill-creator/scripts/quick_validate.py
// Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

#include <iostream>
#include <fstream>
#include <string>
#include <vector>
#include <map>
#include <set>
#include <sstream>
#include <regex>
#include <filesystem>

const size_t MAX_SKILL_NAME_LENGTH = 64;

std::string read_file(const std::filesystem::path& path) {
    std::ifstream file(path);
    if (!file.is_open()) {
        throw std::runtime_error("Could not open file: " + path.string());
    }
    
    std::stringstream buffer;
    buffer << file.rdbuf();
    return buffer.str();
}

std::string extract_frontmatter(const std::string& content) {
    std::istringstream stream(content);
    std::string line;
    
    if (!std::getline(stream, line) || line != "---") {
        return "";
    }
    
    std::ostringstream frontmatter;
    while (std::getline(stream, line)) {
        if (line == "---") {
            break;
        }
        frontmatter << line << "\n";
    }
    
    return frontmatter.str();
}

std::map<std::string, std::string> parse_simple_frontmatter(const std::string& frontmatter_text) {
    std::map<std::string, std::string> parsed;
    std::istringstream stream(frontmatter_text);
    std::string line;
    std::string current_key;
    
    while (std::getline(stream, line)) {
        // Trim whitespace
        size_t start = line.find_first_not_of(" \t");
        if (start == std::string::npos) continue; // Empty line
        
        std::string stripped = line.substr(start);
        if (stripped.empty() || stripped[0] == '#') continue; // Comment or empty
        
        bool is_indented = (line[0] == ' ' || line[0] == '\t');
        if (is_indented) {
            if (current_key.empty()) {
                throw std::runtime_error("Invalid frontmatter format");
            }
            std::string& current_value = parsed[current_key];
            parsed[current_key] = current_value.empty() ? stripped : current_value + "\n" + stripped;
            continue;
        }
        
        size_t colon_pos = stripped.find(':');
        if (colon_pos == std::string::npos) {
            throw std::runtime_error("Invalid frontmatter format");
        }
        
        std::string key = stripped.substr(0, colon_pos);
        // Trim key
        size_t key_end = key.find_last_not_of(" \t");
        if (key_end != std::string::npos) {
            key = key.substr(0, key_end + 1);
        }
        
        if (key.empty()) {
            throw std::runtime_error("Invalid frontmatter format");
        }
        
        std::string value = stripped.substr(colon_pos + 1);
        // Trim value
        size_t val_start = value.find_first_not_of(" \t");
        size_t val_end = value.find_last_not_of(" \t");
        if (val_start != std::string::npos && val_end != std::string::npos) {
            value = value.substr(val_start, val_end - val_start + 1);
        } else if (val_start != std::string::npos) {
            value = value.substr(val_start);
        } else {
            value = "";
        }
        
        // Remove quotes if present
        if ((value.length() >= 2) && 
            ((value.front() == '"' && value.back() == '"') ||
             (value.front() == '\'' && value.back() == '\''))) {
            value = value.substr(1, value.length() - 2);
        }
        
        parsed[key] = value;
        current_key = key;
    }
    
    return parsed;
}

std::pair<bool, std::string> validate_skill(const std::filesystem::path& skill_path) {
    std::filesystem::path skill_md = skill_path / "SKILL.md";
    
    if (!std::filesystem::exists(skill_md)) {
        return {false, "SKILL.md not found"};
    }
    
    std::string content;
    try {
        content = read_file(skill_md);
    } catch (const std::exception& e) {
        return {false, "Could not read SKILL.md: " + std::string(e.what())};
    }
    
    std::string frontmatter_text = extract_frontmatter(content);
    if (frontmatter_text.empty()) {
        return {false, "Invalid frontmatter format"};
    }
    
    std::map<std::string, std::string> frontmatter;
    try {
        frontmatter = parse_simple_frontmatter(frontmatter_text);
    } catch (const std::exception&) {
        return {false, "Invalid YAML in frontmatter: unsupported syntax"};
    }
    
    const std::set<std::string> allowed_properties = {
        "name", "description", "license", "allowed-tools", "metadata"
    };
    
    std::set<std::string> unexpected_keys;
    for (const auto& pair : frontmatter) {
        if (allowed_properties.find(pair.first) == allowed_properties.end()) {
            unexpected_keys.insert(pair.first);
        }
    }
    
    if (!unexpected_keys.empty()) {
        std::string allowed_str, unexpected_str;
        for (const auto& prop : allowed_properties) {
            if (!allowed_str.empty()) allowed_str += ", ";
            allowed_str += prop;
        }
        
        for (const auto& key : unexpected_keys) {
            if (!unexpected_str.empty()) unexpected_str += ", ";
            unexpected_str += key;
        }
        
        return {
            false,
            "Unexpected key(s) in SKILL.md frontmatter: " + unexpected_str + 
            ". Allowed properties are: " + allowed_str
        };
    }
    
    if (frontmatter.find("name") == frontmatter.end()) {
        return {false, "Missing 'name' in frontmatter"};
    }
    
    if (frontmatter.find("description") == frontmatter.end()) {
        return {false, "Missing 'description' in frontmatter"};
    }
    
    std::string name = frontmatter.at("name");
    // Trim name
    size_t start = name.find_first_not_of(" \t");
    size_t end = name.find_last_not_of(" \t");
    if (start != std::string::npos && end != std::string::npos) {
        name = name.substr(start, end - start + 1);
    } else if (start != std::string::npos) {
        name = name.substr(start);
    } else {
        name = "";
    }
    
    if (!name.empty()) {
        if (!std::regex_match(name, std::regex("^[a-z0-9-]+$"))) {
            return {
                false,
                "Name '" + name + "' should be hyphen-case (lowercase letters, digits, and hyphens only)"
            };
        }
        
        if (name.front() == '-' || name.back() == '-' || name.find("--") != std::string::npos) {
            return {
                false,
                "Name '" + name + "' cannot start/end with hyphen or contain consecutive hyphens"
            };
        }
        
        if (name.length() > MAX_SKILL_NAME_LENGTH) {
            return {
                false,
                "Name is too long (" + std::to_string(name.length()) + " characters). "
                "Maximum is " + std::to_string(MAX_SKILL_NAME_LENGTH) + " characters."
            };
        }
    }
    
    std::string description = frontmatter.at("description");
    // Trim description
    start = description.find_first_not_of(" \t");
    end = description.find_last_not_of(" \t");
    if (start != std::string::npos && end != std::string::npos) {
        description = description.substr(start, end - start + 1);
    } else if (start != std::string::npos) {
        description = description.substr(start);
    } else {
        description = "";
    }
    
    if (!description.empty()) {
        if (description.find('<') != std::string::npos || description.find('>') != std::string::npos) {
            return {false, "Description cannot contain angle brackets (< or >)"};
        }
        
        if (description.length() > 1024) {
            return {
                false,
                "Description is too long (" + std::to_string(description.length()) + " characters). Maximum is 1024 characters."
            };
        }
    }
    
    return {true, "Skill is valid!"};
}

int main(int argc, char* argv[]) {
    if (argc != 2) {
        std::cout << "Usage: quick_validate <skill_directory>\n";
        return 1;
    }
    
    auto [valid, message] = validate_skill(argv[1]);
    std::cout << message << std::endl;
    return valid ? 0 : 1;
}
