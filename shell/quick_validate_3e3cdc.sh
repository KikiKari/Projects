#!/usr/bin/env bash
# abstraction-provenance: {"artifact_sha256": "13a2b8b33355d9d9df5a651ae23d1785c5e4b0da93f44aa6dce342f4e85a0d6d", "source_sha256": "3e3cdceba2daa893e260551c8c5f09937f94be1153307185c7fc7c24c0896750", "target_language": "shell"}
# quick_validate.py — portiert nach shell
# Quelle: python, OpenClaw@gateway1:skills/skill-creator/scripts/quick_validate.py
# auch in: OpenClaw@gateway2:skills/skill-creator/scripts/quick_validate.py
# Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

set -euo pipefail

# Quick validation script for skills - minimal version

MAX_SKILL_NAME_LENGTH=64

# Function to extract frontmatter from SKILL.md
# Returns the frontmatter content between --- markers
_extract_frontmatter() {
    local content="$1"
    local lines
    mapfile -t lines <<< "$content"
    
    # Check if first line is ---
    if [[ ${#lines[@]} -eq 0 ]] || [[ "${lines[0]}" != "---" ]]; then
        echo ""
        return
    fi
    
    # Find closing ---
    for ((i=1; i<${#lines[@]}; i++)); do
        if [[ "${lines[$i]}" == "---" ]]; then
            # Output lines between the --- markers
            for ((j=1; j<i; j++)); do
                echo "${lines[$j]}"
            done
            return
        fi
    done
    
    # No closing --- found
    echo ""
}

# Minimal fallback parser for frontmatter when YAML library is not available
# Supports simple key: value mappings
_parse_simple_frontmatter() {
    local frontmatter_text="$1"
    local -A parsed
    local current_key=""
    local line
    local stripped
    local is_indented
    local key
    local value
    
    while IFS= read -r line || [[ -n "$line" ]]; do
        # Skip empty lines and comments
        stripped=$(echo "$line" | sed 's/^[[:space:]]*//;s/[[:space:]]*$//' )
        if [[ -z "$stripped" ]] || [[ "$stripped" == "#"* ]]; then
            continue
        fi
        
        # Check if line is indented (continuation of previous value)
        if [[ "$line" =~ ^[[:space:]]+ ]]; then
            if [[ -z "$current_key" ]]; then
                echo "ERROR: Invalid frontmatter format"
                return 1
            fi
            # Append to existing value
            if [[ -n "${parsed[$current_key]}" ]]; then
                parsed["$current_key"]="${parsed[$current_key]}
$stripped"
            else
                parsed["$current_key"]="$stripped"
            fi
            continue
        fi
        
        # Parse key-value pair
        if [[ "$stripped" != *":"* ]]; then
            echo "ERROR: Invalid frontmatter format"
            return 1
        fi
        
        # Extract key and value
        key=$(echo "$stripped" | cut -d':' -f1 | sed 's/^[[:space:]]*//;s/[[:space:]]*$//')
        value=$(echo "$stripped" | cut -d':' -f2- | sed 's/^[[:space:]]*//;s/[[:space:]]*$//')
        
        # Remove quotes if present
        if [[ (${#value} -ge 2) && ("${value:0:1}" == "\"" && "${value: -1}" == "\"" || "${value:0:1}" == "'" && "${value: -1}" == "'") ]]; then
            value="${value:1:${#value}-2}"
        fi
        
        # Store in array
        parsed["$key"]="$value"
        current_key="$key"
    done <<< "$frontmatter_text"
    
    # Output results in a parseable format
    for k in "${!parsed[@]}"; do
        printf "%s=%s\n" "$k" "${parsed[$k]}"
    done
}

validate_skill() {
    local skill_path="$1"
    local skill_md="$skill_path/SKILL.md"
    
    # Check if SKILL.md exists
    if [[ ! -f "$skill_md" ]]; then
        echo "SKILL.md not found"
        return 1
    fi
    
    # Read content
    local content
    content=$(cat "$skill_md") || {
        echo "Could not read SKILL.md: $?"
        return 1
    }
    
    # Extract frontmatter
    local frontmatter_text
    frontmatter_text=$(_extract_frontmatter "$content")
    if [[ -z "$frontmatter_text" ]]; then
        echo "Invalid frontmatter format"
        return 1
    fi
    
    # Parse frontmatter using our simple parser
    local fm_result
    fm_result=$(_parse_simple_frontmatter "$frontmatter_text") || {
        echo "Invalid YAML in frontmatter: unsupported syntax without PyYAML installed"
        return 1
    }
    
    # Convert to associative array
    local -A frontmatter
    while IFS='=' read -r key value; do
        frontmatter["$key"]="$value"
    done <<< "$fm_result"
    
    # Define allowed properties
    local allowed_properties=("name" "description" "license" "allowed-tools" "metadata")
    
    # Check for unexpected keys
    for key in "${!frontmatter[@]}"; do
        local found=false
        for prop in "${allowed_properties[@]}"; do
            if [[ "$key" == "$prop" ]]; then
                found=true
                break
            fi
        done
        if [[ "$found" == false ]]; then
            local allowed_list=$(printf '%s, ' "${allowed_properties[@]}" | sed 's/, $//')
            echo "Unexpected key(s) in SKILL.md frontmatter: $key. Allowed properties are: $allowed_list"
            return 1
        fi
    done
    
    # Check required fields
    if [[ -z "${frontmatter[name]:-}" ]]; then
        echo "Missing 'name' in frontmatter"
        return 1
    fi
    
    if [[ -z "${frontmatter[description]:-}" ]]; then
        echo "Missing 'description' in frontmatter"
        return 1
    fi
    
    # Validate name
    local name="${frontmatter[name]}"
    name=$(echo "$name" | sed 's/^[[:space:]]*//;s/[[:space:]]*$//')
    
    if [[ -n "$name" ]]; then
        # Check format (hyphen-case)
        if ! [[ "$name" =~ ^[a-z0-9-]+$ ]]; then
            echo "Name '$name' should be hyphen-case (lowercase letters, digits, and hyphens only)"
            return 1
        fi
        
        # Check for invalid hyphen usage
        if [[ "$name" == -* ]] || [[ "$name" == *- ]] || [[ "$name" == *--* ]]; then
            echo "Name '$name' cannot start/end with hyphen or contain consecutive hyphens"
            return 1
        fi
        
        # Check length
        local name_length=${#name}
        if [[ $name_length -gt $MAX_SKILL_NAME_LENGTH ]]; then
            echo "Name is too long ($name_length characters). Maximum is $MAX_SKILL_NAME_LENGTH characters."
            return 1
        fi
    fi
    
    # Validate description
    local description="${frontmatter[description]}"
    description=$(echo "$description" | sed 's/^[[:space:]]*//;s/[[:space:]]*$//')
    
    # Check type (string check not needed in bash)
    
    if [[ -n "$description" ]]; then
        # Check for angle brackets
        if [[ "$description" == *"<"* ]] || [[ "$description" == *">"* ]]; then
            echo "Description cannot contain angle brackets (< or >)"
            return 1
        fi
        
        # Check length
        local desc_length=${#description}
        if [[ $desc_length -gt 1024 ]]; then
            echo "Description is too long ($desc_length characters). Maximum is 1024 characters."
            return 1
        fi
    fi
    
    echo "Skill is valid!"
    return 0
}

# Main execution
if [[ $# -ne 1 ]]; then
    echo "Usage: $0 <skill_directory>"
    exit 1
fi

if validate_skill "$1"; then
    exit 0
else
    exit 1
fi
