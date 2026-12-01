// abstraction-provenance: {"artifact_sha256": "6274dec7e497511be23b4976063e82ec719120333f711f5204d9140af14faac0", "source_sha256": "2be00c164cb61020637d0364dc8387a8085522b6bfff7606f734a5274046be44", "target_language": "cpp"}
// test_quick_validate.py — portiert nach cpp
// Quelle: python, OpenClaw@gateway1:skills/skill-creator/scripts/test_quick_validate.py
// auch in: OpenClaw@gateway2:skills/skill-creator/scripts/test_quick_validate.py
// Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

#include <filesystem>
#include <fstream>
#include <iostream>
#include <string>
#include <gtest/gtest.h>
#include "quick_validate.h"

namespace fs = std::filesystem;

class TestQuickValidate : public ::testing::Test {
protected:
    fs::path temp_dir;

    void SetUp() override {
        // Create temporary directory with prefix
        std::string temp_prefix = "test_quick_validate_";
        temp_dir = fs::temp_directory_path() / (temp_prefix + std::to_string(getpid()));
        fs::create_directories(temp_dir);
    }

    void TearDown() override {
        // Clean up temporary directory
        if (fs::exists(temp_dir)) {
            fs::remove_all(temp_dir);
        }
    }

    void write_skill_file(const fs::path& skill_dir, const std::string& content) {
        fs::create_directories(skill_dir);
        std::ofstream file(skill_dir / "SKILL.md");
        file << content;
        file.close();
    }
};

TEST_F(TestQuickValidate, AcceptsCrlfFrontmatter) {
    fs::path skill_dir = temp_dir / "crlf-skill";
    std::string content = "---\r\nname: crlf-skill\r\ndescription: ok\r\n---\r\n# Skill\r\n";
    write_skill_file(skill_dir, content);

    auto result = quick_validate::validate_skill(skill_dir);
    EXPECT_TRUE(result.first) << "Validation failed: " << result.second;
}

TEST_F(TestQuickValidate, RejectsMissingFrontmatterClosingFence) {
    fs::path skill_dir = temp_dir / "bad-skill";
    std::string content = "---\nname: bad-skill\ndescription: missing end\n# no closing fence\n";
    write_skill_file(skill_dir, content);

    auto result = quick_validate::validate_skill(skill_dir);
    EXPECT_FALSE(result.first);
    EXPECT_EQ(result.second, "Invalid frontmatter format");
}

TEST_F(TestQuickValidate, FallbackParserHandlesMultilineFrontmatterWithoutPyyaml) {
    fs::path skill_dir = temp_dir / "multiline-skill";
    std::string content = 
        "---\n"
        "name: multiline-skill\n"
        "description: Works without pyyaml\n"
        "allowed-tools:\n"
        "  - gh\n"
        "metadata: |\n"
        "  {\n"
        "    \"owners\": [\"team-openclaw\"]\n"
        "  }\n"
        "---\n"
        "# Skill\n";
    
    write_skill_file(skill_dir, content);

    // Temporarily disable YAML support to test fallback parser
    bool had_yaml_support = quick_validate::has_yaml_support();
    if (had_yaml_support) {
        quick_validate::disable_yaml_support();
    }

    auto result = quick_validate::validate_skill(skill_dir);
    
    // Restore YAML support if it was available
    if (had_yaml_support) {
        quick_validate::enable_yaml_support();
    }

    EXPECT_TRUE(result.first) << "Validation failed: " << result.second;
}
