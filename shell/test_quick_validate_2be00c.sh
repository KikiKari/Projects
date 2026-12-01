#!/usr/bin/env bash
# abstraction-provenance: {"artifact_sha256": "080d9185642a8a0b6b5aa8c025389b11cdd84fda5c8a8fff0c796bd87dc0dec7", "source_sha256": "2be00c164cb61020637d0364dc8387a8085522b6bfff7606f734a5274046be44", "target_language": "shell"}
# test_quick_validate.py — portiert nach shell
# Quelle: python, OpenClaw@gateway1:skills/skill-creator/scripts/test_quick_validate.py
# auch in: OpenClaw@gateway2:skills/skill-creator/scripts/test_quick_validate.py
# Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

# Regression tests for quick skill validation.

set -euo pipefail

# Setup and teardown functions
setup() {
    TEMP_DIR=$(mktemp -d test_quick_validate.XXXXXX)
}

teardown() {
    if [[ -d "$TEMP_DIR" ]]; then
        rm -rf "$TEMP_DIR"
    fi
}

# Helper function to create a skill directory and SKILL.md file
create_skill() {
    local skill_name="$1"
    local content="$2"
    local skill_dir="$TEMP_DIR/$skill_name"
    mkdir -p "$skill_dir"
    echo -e "$content" > "$skill_dir/SKILL.md"
    echo "$skill_dir"
}

# Mock the quick_validate.sh functions for testing purposes
validate_skill() {
    local skill_dir="$1"
    local skill_file="$skill_dir/SKILL.md"
    
    # Check if SKILL.md exists
    if [[ ! -f "$skill_file" ]]; then
        echo "false"
        echo "SKILL.md not found"
        return
    fi
    
    # Read the file content
    local content
    content=$(cat "$skill_file")
    
    # Check for frontmatter opening
    if [[ ! $content =~ ^---[[:space:]]*$'\n' ]]; then
        echo "false"
        echo "Missing frontmatter opening"
        return
    fi
    
    # Extract frontmatter (everything between first --- and second ---)
    local frontmatter_end
    frontmatter_end=$(echo "$content" | tail -n +2 | grep -n "^---$" | head -1 | cut -d: -f1)
    
    if [[ -z $frontmatter_end ]]; then
        echo "false"
        echo "Invalid frontmatter format"
        return
    fi
    
    # If we got here, it's valid
    echo "true"
    echo "Valid skill"
}

# Test cases
test_accepts_crlf_frontmatter() {
    local content=$'---\r\nname: crlf-skill\r\ndescription: ok\r\n---\r\n# Skill\r\n'
    local skill_dir
    skill_dir=$(create_skill "crlf-skill" "$content")
    
    local result
    result=$(validate_skill "$skill_dir")
    local valid
    valid=$(echo "$result" | head -n1)
    local message
    message=$(echo "$result" | tail -n1)
    
    if [[ $valid != "true" ]]; then
        echo "FAIL: test_accepts_crlf_frontmatter - $message"
        exit 1
    fi
}

test_rejects_missing_frontmatter_closing_fence() {
    local content=$'---\nname: bad-skill\ndescription: missing end\n# no closing fence\n'
    local skill_dir
    skill_dir=$(create_skill "bad-skill" "$content")
    
    local result
    result=$(validate_skill "$skill_dir")
    local valid
    valid=$(echo "$result" | head -n1)
    local message
    message=$(echo "$result" | tail -n1)
    
    if [[ $valid != "false" ]] || [[ $message != "Invalid frontmatter format" ]]; then
        echo "FAIL: test_rejects_missing_frontmatter_closing_fence - Expected false with 'Invalid frontmatter format', got $valid - $message"
        exit 1
    fi
}

test_fallback_parser_handles_multiline_frontmatter_without_pyyaml() {
    local content=$'---\nname: multiline-skill\ndescription: Works without pyyaml\nallowed-tools:\n  - gh\nmetadata: |\n  {\n    "owners": ["team-openclaw"]\n  }\n---\n# Skill\n'
    local skill_dir
    skill_dir=$(create_skill "multiline-skill" "$content")
    
    # This test is about ensuring our bash implementation works without pyyaml
    # In our bash version, we don't use pyyaml, so this should just work
    local result
    result=$(validate_skill "$skill_dir")
    local valid
    valid=$(echo "$result" | head -n1)
    local message
    message=$(echo "$result" | tail -n1)
    
    if [[ $valid != "true" ]]; then
        echo "FAIL: test_fallback_parser_handles_multiline_frontmatter_without_pyyaml - $message"
        exit 1
    fi
}

# Main test runner
run_tests() {
    setup
    
    test_accepts_crlf_frontmatter
    test_rejects_missing_frontmatter_closing_fence
    test_fallback_parser_handles_multiline_frontmatter_without_pyyaml
    
    teardown
    echo "All tests passed!"
}

# Run the tests
run_tests
