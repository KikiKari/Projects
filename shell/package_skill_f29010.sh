#!/usr/bin/env bash
# abstraction-provenance: {"artifact_sha256": "94705b3549286319560cbb78e48fbf1f0436f111f30520655f09b4b996aa36bd", "source_sha256": "f290101073ee6a167f46edadda164d2c88affc03c554135fe101a4e422c44c22", "target_language": "shell"}
# package_skill.py — portiert nach shell
# Quelle: python, OpenClaw@gateway1:skills/skill-creator/scripts/package_skill.py
# auch in: OpenClaw@gateway2:skills/skill-creator/scripts/package_skill.py
# Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

set -euo pipefail

# Skill Packager - Creates a distributable .skill file of a skill folder
#
# Usage:
#     ./utils/package_skill.sh <path/to/skill-folder> [output-directory]
#
# Example:
#     ./utils/package_skill.sh skills/public/my-skill
#     ./utils/package_skill.sh skills/public/my-skill ./dist

# Import quick_validate functions
source "$(dirname "${BASH_SOURCE[0]}")/quick_validate.sh"

_is_within() {
    local path="$1"
    local root="$2"
    
    # Convert to absolute paths
    local abs_path
    local abs_root
    abs_path=$(realpath "$path" 2>/dev/null) || return 1
    abs_root=$(realpath "$root" 2>/dev/null) || return 1
    
    # Check if path is within root using relative path calculation
    local rel_path
    rel_path=$(realpath --relative-to="$abs_root" "$abs_path" 2>/dev/null) || return 1
    
    # If relative path starts with "..", it's outside root
    [[ "$rel_path" != ../* ]] && [[ "$rel_path" != /* ]]
}

package_skill() {
    local skill_path="$1"
    local output_dir="${2:-}"
    
    # Resolve to absolute path
    skill_path=$(realpath "$skill_path" 2>/dev/null) || {
        echo "[ERROR] Invalid skill path: $skill_path" >&2
        return 1
    }
    
    # Validate skill folder exists
    if [[ ! -d "$skill_path" ]]; then
        echo "[ERROR] Skill folder not found or not a directory: $skill_path" >&2
        return 1
    fi
    
    # Validate SKILL.md exists
    if [[ ! -f "$skill_path/SKILL.md" ]]; then
        echo "[ERROR] SKILL.md not found in $skill_path" >&2
        return 1
    fi
    
    # Run validation before packaging
    echo "Validating skill..."
    if ! validate_skill "$skill_path"; then
        echo "   Please fix the validation errors before packaging." >&2
        return 1
    fi
    echo "[OK] Validation passed"
    echo
    
    # Determine output location
    local skill_name
    skill_name=$(basename "$skill_path")
    
    local output_path
    if [[ -n "$output_dir" ]]; then
        mkdir -p "$output_dir"
        output_path=$(realpath "$output_dir")
    else
        output_path=$(pwd)
    fi
    
    local skill_filename="$output_path/${skill_name}.skill"
    
    # Define excluded directories
    local EXCLUDED_DIRS=(".git" ".svn" ".hg" "__pycache__" "node_modules")
    
    # Create temporary directory for building the archive
    local temp_dir
    temp_dir=$(mktemp -d)
    trap 'rm -rf "$temp_dir"' EXIT
    
    # Copy files to temporary directory while excluding unwanted ones
    local file_count=0
    while IFS= read -r -d '' file; do
        # Skip if file is a symlink
        if [[ -L "$file" ]]; then
            echo "[WARN] Skipping symlink: $file" >&2
            continue
        fi
        
        # Get relative path from skill_path
        local rel_path
        rel_path=$(realpath --relative-to="$skill_path" "$file")
        
        # Check if any component is in excluded directories
        local exclude=false
        IFS='/' read -ra PATH_COMPONENTS <<< "$rel_path"
        for component in "${PATH_COMPONENTS[@]}"; do
            for excluded in "${EXCLUDED_DIRS[@]}"; do
                if [[ "$component" == "$excluded" ]]; then
                    exclude=true
                    break
                fi
            done
            if [[ "$exclude" == true ]]; then
                break
            fi
        done
        
        if [[ "$exclude" == true ]]; then
            continue
        fi
        
        # Security check: ensure file doesn't escape skill root
        if ! _is_within "$file" "$skill_path"; then
            echo "[ERROR] File escapes skill root: $file" >&2
            return 1
        fi
        
        # Skip if this would be the output archive itself
        local resolved_file
        resolved_file=$(realpath "$file" 2>/dev/null)
        local resolved_output
        resolved_output=$(realpath "$skill_filename" 2>/dev/null)
        
        if [[ "$resolved_file" == "$resolved_output" ]]; then
            echo "[WARN] Skipping output archive: $file" >&2
            continue
        fi
        
        # Calculate destination path within temp structure
        local dest_path="$temp_dir/$skill_name/$rel_path"
        mkdir -p "$(dirname "$dest_path")"
        cp "$file" "$dest_path"
        echo "  Added: $skill_name/$rel_path"
        ((file_count++))
        
    done < <(find "$skill_path" -type f -print0)
    
    # Create the .skill file (zip format)
    if ! (cd "$temp_dir" && zip -r "$skill_filename" ./* >/dev/null); then
        echo "[ERROR] Error creating .skill file" >&2
        return 1
    fi
    
    echo
    echo "[OK] Successfully packaged skill to: $skill_filename"
    echo "     ($file_count files included)"
}

main() {
    if [[ $# -lt 1 ]]; then
        echo "Usage: $0 <path/to/skill-folder> [output-directory]" >&2
        echo >&2
        echo "Example:" >&2
        echo "  $0 skills/public/my-skill" >&2
        echo "  $0 skills/public/my-skill ./dist" >&2
        exit 1
    fi
    
    local skill_path="$1"
    local output_dir="${2:-}"
    
    echo "Packaging skill: $skill_path"
    if [[ -n "$output_dir" ]]; then
        echo "   Output directory: $output_dir"
    fi
    echo
    
    if package_skill "$skill_path" "$output_dir"; then
        exit 0
    else
        exit 1
    fi
}

# Only run main if script is executed directly
if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
    main "$@"
fi
