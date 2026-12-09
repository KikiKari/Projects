#!/usr/bin/env node
// abstraction-provenance: {"artifact_sha256": "0030f9979739c2bba676ae60dee2e6ca1d129e03da85a72b5254d9e3930cf47e", "source_sha256": "3e3cdceba2daa893e260551c8c5f09937f94be1153307185c7fc7c24c0896750", "target_language": "javascript"}
// quick_validate.py — portiert nach javascript
// Quelle: python, OpenClaw@gateway1:skills/skill-creator/scripts/quick_validate.py
// auch in: OpenClaw@gateway2:skills/skill-creator/scripts/quick_validate.py
// Erzeugt: 2026-12-09 durch ABSTRACTIONS_MANAGER.py

/**
 * Quick validation script for skills - minimal version
 */

const fs = require('fs');
const path = require('path');

const MAX_SKILL_NAME_LENGTH = 64;

function _extractFrontmatter(content) {
    const lines = content.split('\n');
    if (!lines.length || lines[0].trim() !== "---") {
        return null;
    }
    for (let i = 1; i < lines.length; i++) {
        if (lines[i].trim() === "---") {
            return lines.slice(1, i).join('\n');
        }
    }
    return null;
}

function _parseSimpleFrontmatter(frontmatterText) {
    /**
     * Minimal fallback parser used when PyYAML is unavailable.
     * Supports simple `key: value` mappings used by SKILL.md frontmatter.
     */
    const parsed = {};
    let currentKey = null;
    for (const rawLine of frontmatterText.split('\n')) {
        const stripped = rawLine.trim();
        if (!stripped || stripped.startsWith("#")) {
            continue;
        }

        const isIndented = rawLine[0] === ' ' || rawLine[0] === '\t';
        if (isIndented) {
            if (currentKey === null) {
                return null;
            }
            const currentValue = parsed[currentKey];
            parsed[currentKey] = currentValue ? `${currentValue}\n${stripped}` : stripped;
            continue;
        }

        if (!stripped.includes(":")) {
            return null;
        }
        const [key, value] = stripped.split(":", 1);
        const trimmedKey = key.trim();
        let trimmedValue = value.trim();
        if (!trimmedKey) {
            return null;
        }
        if ((trimmedValue.startsWith('"') && trimmedValue.endsWith('"')) ||
            (trimmedValue.startsWith("'") && trimmedValue.endsWith("'"))) {
            trimmedValue = trimmedValue.slice(1, -1);
        }
        parsed[trimmedKey] = trimmedValue;
        currentKey = trimmedKey;
    }
    return parsed;
}

function validateSkill(skillPath) {
    const skillPathObj = path.resolve(skillPath);

    const skillMd = path.join(skillPathObj, 'SKILL.md');
    if (!fs.existsSync(skillMd)) {
        return { valid: false, message: "SKILL.md not found" };
    }

    let content;
    try {
        content = fs.readFileSync(skillMd, 'utf-8');
    } catch (e) {
        return { valid: false, message: `Could not read SKILL.md: ${e.message}` };
    }

    const frontmatterText = _extractFrontmatter(content);
    if (frontmatterText === null) {
        return { valid: false, message: "Invalid frontmatter format" };
    }

    let frontmatter;
    try {
        // Try to use YAML parser if available (e.g., js-yaml)
        const yaml = require('js-yaml');
        try {
            frontmatter = yaml.load(frontmatterText);
        } catch (e) {
            return { valid: false, message: `Invalid YAML in frontmatter: ${e.message}` };
        }
        if (typeof frontmatter !== 'object' || frontmatter === null || Array.isArray(frontmatter)) {
            return { valid: false, message: "Frontmatter must be a YAML dictionary" };
        }
    } catch (e) {
        // Fallback to simple parser if js-yaml is not installed
        frontmatter = _parseSimpleFrontmatter(frontmatterText);
        if (frontmatter === null) {
            return {
                valid: false,
                message: "Invalid YAML in frontmatter: unsupported syntax without js-yaml installed"
            };
        }
    }

    const allowedProperties = new Set(["name", "description", "license", "allowed-tools", "metadata"]);

    const unexpectedKeys = Object.keys(frontmatter).filter(k => !allowedProperties.has(k));
    if (unexpectedKeys.length > 0) {
        const allowed = Array.from(allowedProperties).sort().join(", ");
        const unexpected = unexpectedKeys.sort().join(", ");
        return {
            valid: false,
            message: `Unexpected key(s) in SKILL.md frontmatter: ${unexpected}. Allowed properties are: ${allowed}`
        };
    }

    if (!("name" in frontmatter)) {
        return { valid: false, message: "Missing 'name' in frontmatter" };
    }
    if (!("description" in frontmatter)) {
        return { valid: false, message: "Missing 'description' in frontmatter" };
    }

    let name = frontmatter.name;
    if (typeof name !== 'string') {
        return { valid: false, message: `Name must be a string, got ${typeof name}` };
    }
    name = name.trim();
    if (name) {
        if (!/^[a-z0-9-]+$/.test(name)) {
            return {
                valid: false,
                message: `Name '${name}' should be hyphen-case (lowercase letters, digits, and hyphens only)`
            };
        }
        if (name.startsWith("-") || name.endsWith("-") || name.includes("--")) {
            return {
                valid: false,
                message: `Name '${name}' cannot start/end with hyphen or contain consecutive hyphens`
            };
        }
        if (name.length > MAX_SKILL_NAME_LENGTH) {
            return {
                valid: false,
                message: `Name is too long (${name.length} characters). Maximum is ${MAX_SKILL_NAME_LENGTH} characters.`
            };
        }
    }

    let description = frontmatter.description;
    if (typeof description !== 'string') {
        return { valid: false, message: `Description must be a string, got ${typeof description}` };
    }
    description = description.trim();
    if (description) {
        if (description.includes("<") || description.includes(">")) {
            return { valid: false, message: "Description cannot contain angle brackets (< or >)" };
        }
        if (description.length > 1024) {
            return {
                valid: false,
                message: `Description is too long (${description.length} characters). Maximum is 1024 characters.`
            };
        }
    }

    return { valid: true, message: "Skill is valid!" };
}

if (require.main === module) {
    if (process.argv.length !== 3) {
        console.log("Usage: node quick_validate.js <skill_directory>");
        process.exit(1);
    }

    const skillPath = process.argv[2];
    const { valid, message } = validateSkill(skillPath);
    console.log(message);
    process.exit(valid ? 0 : 1);
}
