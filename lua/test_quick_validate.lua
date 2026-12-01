#!/usr/bin/env lua
-- abstraction-provenance: {"artifact_sha256": "afbc949374286d6d41d172f4ea515c9967625087f64ed2e16bc80af5e54547b0", "source_sha256": "2be00c164cb61020637d0364dc8387a8085522b6bfff7606f734a5274046be44", "target_language": "lua"}
-- test_quick_validate.py — portiert nach lua
-- Quelle: python, OpenClaw@gateway1:skills/skill-creator/scripts/test_quick_validate.py
-- auch in: OpenClaw@gateway2:skills/skill-creator/scripts/test_quick_validate.py
-- Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

--[[
Regression tests for quick skill validation.
]]

local lu = require("luaunit")
local tempdir = require("tempdirectory") -- Assuming a temporary directory library
local path = require("pl.path") -- Using Penlight for path operations
local fs = require("pl.file") -- Using Penlight for file operations
local quick_validate = require("quick_validate") -- Assuming the module is named quick_validate.lua

TestQuickValidate = {}

function TestQuickValidate:setUp()
    self.temp_dir = tempdir.new({prefix = "test_quick_validate_"})
end

function TestQuickValidate:tearDown()
    if path.exists(self.temp_dir) then
        fs.rmtree(self.temp_dir)
    end
end

function TestQuickValidate:test_accepts_crlf_frontmatter()
    local skill_dir = path.join(self.temp_dir, "crlf-skill")
    path.mkdir(skill_dir)
    local content = "---\r\nname: crlf-skill\r\ndescription: ok\r\n---\r\n# Skill\r\n"
    local skill_file = path.join(skill_dir, "SKILL.md")
    fs.writefile(skill_file, content)

    local valid, message = quick_validate.validate_skill(skill_dir)

    lu.assertTrue(valid, message)
end

function TestQuickValidate:test_rejects_missing_frontmatter_closing_fence()
    local skill_dir = path.join(self.temp_dir, "bad-skill")
    path.mkdir(skill_dir)
    local content = "---\nname: bad-skill\ndescription: missing end\n# no closing fence\n"
    local skill_file = path.join(skill_dir, "SKILL.md")
    fs.writefile(skill_file, content)

    local valid, message = quick_validate.validate_skill(skill_dir)

    lu.assertFalse(valid)
    lu.assertEquals(message, "Invalid frontmatter format")
end

function TestQuickValidate:test_fallback_parser_handles_multiline_frontmatter_without_pyyaml()
    local skill_dir = path.join(self.temp_dir, "multiline-skill")
    path.mkdir(skill_dir)
    local content = [[---
name: multiline-skill
description: Works without pyyaml
allowed-tools:
  - gh
metadata: |
  {
    "owners": ["team-openclaw"]
  }
---
# Skill
]]
    local skill_file = path.join(skill_dir, "SKILL.md")
    fs.writefile(skill_file, content)

    local previous_yaml = quick_validate.yaml
    quick_validate.yaml = nil
    local valid, message
    local success, err = pcall(function()
        valid, message = quick_validate.validate_skill(skill_dir)
    end)
    quick_validate.yaml = previous_yaml

    if not success then error(err) end -- Re-raise any error that occurred during validation

    lu.assertTrue(valid, message)
end

-- Run tests
os.exit(lu.LuaUnit.run())
