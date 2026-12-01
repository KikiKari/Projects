#!/usr/bin/env bash
# abstraction-provenance: {"artifact_sha256": "8fbfc6845b6942fd80d6f25a27e1ee4b8e11c9c34abc99439c8908774b064d9b", "source_sha256": "6b261a50fe632846e59e96b1c3e1f6787ffd534f7204d14bd7df8784873ac691", "target_language": "shell"}
# test_package_skill.py — portiert nach shell
# Quelle: python, OpenClaw@gateway1:skills/skill-creator/scripts/test_package_skill.py
# auch in: OpenClaw@gateway2:skills/skill-creator/scripts/test_package_skill.py
# Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

set -euo pipefail

# Regression tests for skill packaging security behavior.

# Create temporary directory for testing
TEMP_DIR=$(mktemp -d)
trap 'rm -rf "$TEMP_DIR"' EXIT

# Mock quick_validate function
quick_validate() {
    echo "Skill is valid!"
}

# Source the package_skill script (assuming it's in the same directory)
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/package_skill.sh"

create_skill() {
    local name="${1:-test-skill}"
    local skill_dir="$TEMP_DIR/$name"
    mkdir -p "$skill_dir"
    cat > "$skill_dir/SKILL.md" << EOF
---
name: test-skill
description: test
---
EOF
    echo "print('ok')" > "$skill_dir/script.py"
    echo "$skill_dir"
}

test_packages_normal_files() {
    local skill_dir
    skill_dir=$(create_skill "normal-skill")
    local out_dir="$TEMP_DIR/out"
    mkdir -p "$out_dir"

    package_skill "$skill_dir" "$out_dir"

    local skill_file="$out_dir/normal-skill.skill"
    if [[ ! -f "$skill_file" ]]; then
        echo "FAIL: Skill file was not created"
        return 1
    fi
    
    # Check contents of zip file
    local names
    names=$(unzip -Z1 "$skill_file" 2>/dev/null | tr '\n' '|')
    
    if [[ "$names" != *"normal-skill/SKILL.md"* ]]; then
        echo "FAIL: SKILL.md not found in archive"
        return 1
    fi
    
    if [[ "$names" != *"normal-skill/script.py"* ]]; then
        echo "FAIL: script.py not found in archive"
        return 1
    fi
    
    echo "PASS: test_packages_normal_files"
}

test_skips_symlink_to_external_file() {
    local skill_dir
    skill_dir=$(create_skill "symlink-file-skill")
    local outside="$TEMP_DIR/outside-secret.txt"
    echo "super-secret" > "$outside"
    local link="$skill_dir/loot.txt"
    local out_dir="$TEMP_DIR/out"
    mkdir -p "$out_dir"

    # Try to create symlink
    if ! ln -s "$outside" "$link" 2>/dev/null; then
        echo "SKIP: test_skips_symlink_to_external_file (symlinks not supported)"
        return 0
    fi

    package_skill "$skill_dir" "$out_dir"
    
    local skill_file="$out_dir/symlink-file-skill.skill"
    if [[ ! -f "$skill_file" ]]; then
        echo "FAIL: Skill file was not created"
        return 1
    fi
    
    local names
    names=$(unzip -Z1 "$skill_file" 2>/dev/null | tr '\n' '|')
    
    if [[ "$names" != *"symlink-file-skill/SKILL.md"* ]]; then
        echo "FAIL: SKILL.md not found in archive"
        return 1
    fi
    
    if [[ "$names" != *"symlink-file-skill/script.py"* ]]; then
        echo "FAIL: script.py not found in archive"
        return 1
    fi
    
    if [[ "$names" == *"symlink-file-skill/loot.txt"* ]]; then
        echo "FAIL: symlinked file should not be included"
        return 1
    fi
    
    echo "PASS: test_skips_symlink_to_external_file"
}

test_skips_symlink_directory() {
    local skill_dir
    skill_dir=$(create_skill "symlink-dir-skill")
    local outside_dir="$TEMP_DIR/outside"
    mkdir -p "$outside_dir"
    echo "secret" > "$outside_dir/secret.txt"
    local link="$skill_dir/docs"
    local out_dir="$TEMP_DIR/out"
    mkdir -p "$out_dir"

    # Try to create symlink
    if ! ln -s "$outside_dir" "$link" 2>/dev/null; then
        echo "SKIP: test_skips_symlink_directory (symlinks not supported)"
        return 0
    fi

    package_skill "$skill_dir" "$out_dir"
    
    local skill_file="$out_dir/symlink-dir-skill.skill"
    if [[ ! -f "$skill_file" ]]; then
        echo "FAIL: Skill file was not created"
        return 1
    fi
    
    local names
    names=$(unzip -Z1 "$skill_file" 2>/dev/null | tr '\n' '|')
    
    if [[ "$names" != *"symlink-dir-skill/SKILL.md"* ]]; then
        echo "FAIL: SKILL.md not found in archive"
        return 1
    fi
    
    if [[ "$names" != *"symlink-dir-skill/script.py"* ]]; then
        echo "FAIL: script.py not found in archive"
        return 1
    fi
    
    if [[ "$names" == *"symlink-dir-skill/docs/secret.txt"* ]]; then
        echo "FAIL: symlinked directory contents should not be included"
        return 1
    fi
    
    echo "PASS: test_skips_symlink_directory"
}

test_allows_nested_regular_files() {
    local skill_dir
    skill_dir=$(create_skill "nested-skill")
    local nested="$skill_dir/lib/helpers"
    mkdir -p "$nested"
    echo "def run():
    return 1" > "$nested/util.py"
    local out_dir="$TEMP_DIR/out"
    mkdir -p "$out_dir"

    package_skill "$skill_dir" "$out_dir"
    
    local skill_file="$out_dir/nested-skill.skill"
    if [[ ! -f "$skill_file" ]]; then
        echo "FAIL: Skill file was not created"
        return 1
    fi
    
    local names
    names=$(unzip -Z1 "$skill_file" 2>/dev/null | tr '\n' '|')
    
    if [[ "$names" != *"nested-skill/lib/helpers/util.py"* ]]; then
        echo "FAIL: nested file not found in archive"
        return 1
    fi
    
    echo "PASS: test_allows_nested_regular_files"
}

test_skips_output_archive_when_output_dir_is_skill_dir() {
    local skill_dir
    skill_dir=$(create_skill "self-output-skill")

    package_skill "$skill_dir" "$skill_dir"
    
    local skill_file="$skill_dir/self-output-skill.skill"
    if [[ ! -f "$skill_file" ]]; then
        echo "FAIL: Skill file was not created"
        return 1
    fi
    
    local names
    names=$(unzip -Z1 "$skill_file" 2>/dev/null | tr '\n' '|')
    
    if [[ "$names" != *"self-output-skill/SKILL.md"* ]]; then
        echo "FAIL: SKILL.md not found in archive"
        return 1
    fi
    
    if [[ "$names" != *"self-output-skill/script.py"* ]]; then
        echo "FAIL: script.py not found in archive"
        return 1
    fi
    
    if [[ "$names" == *"self-output-skill/self-output-skill.skill"* ]]; then
        echo "FAIL: output archive should not include itself"
        return 1
    fi
    
    echo "PASS: test_skips_output_archive_when_output_dir_is_skill_dir"
}

# Run all tests
test_packages_normal_files
test_skips_symlink_to_external_file
test_skips_symlink_directory
test_allows_nested_regular_files
test_skips_output_archive_when_output_dir_is_skill_dir

echo "All tests passed!"
