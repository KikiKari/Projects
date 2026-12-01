// abstraction-provenance: {"artifact_sha256": "be0737b0954db4557f0f32c8259e3e7b8d9a45d34e6e89eee480245542e28dff", "source_sha256": "64297ef9b400250b2cfb53d75e35daf204c220029d88245275060a187eff771e", "target_language": "cpp"}
// test-skill-contract.py — portiert nach cpp
// Quelle: python, OpenClaw@gateway2:skills/tiktok-live/scripts/test-skill-contract.py
// Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

#include <iostream>
#include <fstream>
#include <string>
#include <vector>
#include <filesystem>
#include <algorithm>
#include <gtest/gtest.h>

namespace fs = std::filesystem;

const fs::path SKILL = fs::absolute(fs::path(__FILE__).parent_path().parent_path() / "SKILL.md");
const std::string CANONICAL_COMMAND = 
    "/home/openclaw/.openclaw/workspace/tiktok-monitor/"
    "tiktok_dispatch.py url @handle --quality auto --json";
const std::string NODE_COMMAND = CANONICAL_COMMAND;

class SkillContractTests : public ::testing::Test {
protected:
    static std::string text;
    static std::string normalized_text;

    static void SetUpTestSuite() {
        // Read file content
        std::ifstream file(SKILL);
        std::string line;
        while (std::getline(file, line)) {
            text += line + "\n";
        }
        
        // Normalize text (equivalent to " ".join(text.split()))
        normalized_text = text;
        std::replace(normalized_text.begin(), normalized_text.end(), '\n', ' ');
        std::replace(normalized_text.begin(), normalized_text.end(), '\r', ' ');
        std::replace(normalized_text.begin(), normalized_text.end(), '\t', ' ');
        
        // Remove extra spaces
        std::string result;
        bool space = false;
        for (char c : normalized_text) {
            if (c == ' ') {
                if (!space && !result.empty()) {
                    result += ' ';
                    space = true;
                }
            } else {
                result += c;
                space = false;
            }
        }
        normalized_text = result;
    }

    static int countSubstring(const std::string& str, const std::string& substr) {
        int count = 0;
        size_t pos = 0;
        while ((pos = str.find(substr, pos)) != std::string::npos) {
            count++;
            pos += substr.length();
        }
        return count;
    }
};

std::string SkillContractTests::text;
std::string SkillContractTests::normalized_text;

TEST_F(SkillContractTests, DispatcherIsTheDocumentedFirstAction) {
    EXPECT_NE(text.find("Make the existing dispatcher the first action"), std::string::npos);
    EXPECT_NE(normalized_text.find("first tool call of the request"), std::string::npos);
    EXPECT_EQ(countSubstring(text, CANONICAL_COMMAND), 2);
}

TEST_F(SkillContractTests, SlashCommandBypassesTheModel) {
    std::vector<std::string> expected = {
        "command-dispatch: tool",
        "command-tool: tiktok_live_command",
        "command-arg-mode: raw"
    };
    
    for (const auto& exp : expected) {
        EXPECT_NE(text.find(exp), std::string::npos) << "Expected: " << exp;
    }
}

TEST_F(SkillContractTests, NoPreliminaryPlaywrightOrDependencyProbe) {
    std::vector<std::string> expected = {
        "Before this dispatcher call, do not invoke or inspect",
        "`tiktok-check-profile.js`",
        "Do not attempt to install or repair browser dependencies",
        "failed preliminary tool call"
    };
    
    for (const auto& exp : expected) {
        EXPECT_NE(normalized_text.find(exp), std::string::npos) << "Expected: " << exp;
    }
}

TEST_F(SkillContractTests, DirectExecWithoutShellWrapper) {
    std::vector<std::string> expected = {
        "Invoke that executable directly as the exec command",
        "Do not invoke `bash`",
        "`bash -lc`",
        "wrapper must not be attempted in the first place"
    };
    
    for (const auto& exp : expected) {
        EXPECT_NE(normalized_text.find(exp), std::string::npos) << "Expected: " << exp;
    }
}

TEST_F(SkillContractTests, SuccessJsonWinsOverTrailingDiagnostics) {
    std::vector<std::string> expected = {
        "display the final stdout JSON before trailing stderr diagnostics",
        "regardless of its visual position",
        "the tool execution succeeded",
        "Never replace such a result with a generic tool-failure message",
        "`node_available`"
    };
    
    for (const auto& exp : expected) {
        EXPECT_NE(normalized_text.find(exp), std::string::npos) << "Expected: " << exp;
    }
}

TEST_F(SkillContractTests, AutoHostAndBoundedNodeFallback) {
    std::vector<std::string> expected = {
        "tools.exec.host=auto",
        "omit both the `host` and `node` fields",
        "retry exactly once",
        "least-loaded connected paired node",
        "host=node",
        NODE_COMMAND,
        "Never replace it with"
    };
    
    for (const auto& exp : expected) {
        EXPECT_NE(text.find(exp), std::string::npos) << "Expected: " << exp;
    }
    
    EXPECT_NE(normalized_text.find("`technical_error`, `dependency_missing`, or `overloaded`"), std::string::npos);
    EXPECT_EQ(text.find("host=gateway"), std::string::npos);
    EXPECT_NE(text.find("Never start a second node retry"), std::string::npos);
    EXPECT_NE(text.find("never\nchange the global exec host"), std::string::npos);
    EXPECT_NE(text.find("runtime block occurs before the Node allowlist"), std::string::npos);
    EXPECT_EQ(countSubstring(text, CANONICAL_COMMAND), 2);
}

TEST_F(SkillContractTests, PublicContractCoversLegacyAndRichFormats) {
    std::string legacy = 
        "@<handle> is currently "
        "<OFFLINE|RESTRICTED|OVERLOADED|TECHNICAL_ERROR> on TikTok.\n"
        "VLC/MPV: not available\n"
        "Method: <validated method>";
        
    EXPECT_NE(text.find(legacy), std::string::npos);
    
    std::string live_format = 
        "@<handle> is currently LIVE on TikTok.\nTitel: <room.title>";
    EXPECT_NE(text.find(live_format), std::string::npos);
    
    std::vector<std::string> expected = {
        "Stream-URLs:",
        "<label> (HLS):",
        "<label> (FLV):",
        "Live seit: <HH:MM UTC> (<Xh Ym>)",
        "exactly one URL and nothing else",
        "degrades to the legacy three lines including the `VLC/MPV:` URL",
        "No raw URL appears in plain text"
    };
    
    for (const auto& exp : expected) {
        EXPECT_NE(normalized_text.find(exp), std::string::npos) << "Expected: " << exp;
    }
}

TEST_F(SkillContractTests, ExistingCapabilitiesArePreserved) {
    std::vector<std::string> capabilities = {
        "Node", "browser", "file", "directory", "configuration",
        "dependency", "diagnostic tools remain available"
    };
    
    for (const auto& capability : capabilities) {
        EXPECT_NE(text.find(capability), std::string::npos) << "Capability: " << capability;
    }
}

TEST_F(SkillContractTests, NoResponseFlagIsDocumented) {
    EXPECT_EQ(text.find("--response"), std::string::npos);
}

TEST_F(SkillContractTests, AtomicOutputAndSynchronizedAudio) {
    std::vector<std::string> expected = {
        "send it atomically",
        "Preserve every returned URL byte-for-byte",
        "channel voice output set to `always`",
        "Do not invoke the `tts` tool",
        "do not emit `[[tts:text]]` wrappers",
        "visible text remains the authoritative source"
    };
    
    for (const auto& exp : expected) {
        EXPECT_NE(normalized_text.find(exp), std::string::npos) << "Expected: " << exp;
    }
}

int main(int argc, char **argv) {
    ::testing::InitGoogleTest(&argc, argv);
    return RUN_ALL_TESTS();
}
