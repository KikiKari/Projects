#!/usr/bin/env lua
-- abstraction-provenance: {"artifact_sha256": "f65530daf13031b272024f4e9591b55a69f1555778e20af51a80cda4232fd325", "source_sha256": "64297ef9b400250b2cfb53d75e35daf204c220029d88245275060a187eff771e", "target_language": "lua"}
-- test-skill-contract.py — portiert nach lua
-- Quelle: python, OpenClaw@gateway2:skills/tiktok-live/scripts/test-skill-contract.py
-- Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

--[[Regression checks for the documented /tiktok_live normal flow.]]

local pl_path = require 'pl.path'
local pl_file = require 'pl.file'
local pl_dir = require 'pl.dir'
local pl_utils = require 'pl.utils'
local busted = require 'busted'

-- Define constants
local SKILL = pl_path.normpath(pl_path.join(pl_path.dirname(debug.getinfo(1).source:match("@(.*)")), "..", "SKILL.md"))
local CANONICAL_COMMAND = "/home/openclaw/.openclaw/workspace/tiktok-monitor/tiktok_dispatch.py url @handle --quality auto --json"
local NODE_COMMAND = CANONICAL_COMMAND

-- Helper function to normalize text (equivalent to Python's " ".join(text.split()))
local function normalize_text(text)
    return string.gsub(text, "%s+", " ")
end

-- Read the skill file content
local skill_content = pl_file.read(SKILL)
local normalized_skill_content = normalize_text(skill_content)

describe("Skill Contract Tests", function()
    it("dispatcher is the documented first action", function()
        assert.is_true(string.find(skill_content, "Make the existing dispatcher the first action") ~= nil)
        assert.is_true(string.find(normalized_skill_content, "first tool call of the request") ~= nil)
        local _, count = string.gsub(skill_content, CANONICAL_COMMAND, "")
        assert.are.equal(count, 2)
    end)

    it("slash command bypasses the model", function()
        local expected_list = {
            "command-dispatch: tool",
            "command-tool: tiktok_live_command",
            "command-arg-mode: raw"
        }
        for _, expected in ipairs(expected_list) do
            assert.is_true(string.find(skill_content, expected) ~= nil, "Missing: " .. expected)
        end
    end)

    it("no preliminary playwright or dependency probe", function()
        local expected_list = {
            "Before this dispatcher call, do not invoke or inspect",
            "`tiktok-check-profile.js`",
            "Do not attempt to install or repair browser dependencies",
            "failed preliminary tool call"
        }
        for _, expected in ipairs(expected_list) do
            assert.is_true(string.find(normalized_skill_content, expected) ~= nil, "Missing: " .. expected)
        end
    end)

    it("direct exec without shell wrapper", function()
        local expected_list = {
            "Invoke that executable directly as the exec command",
            "Do not invoke `bash`",
            "`bash -lc`",
            "wrapper must not be attempted in the first place"
        }
        for _, expected in ipairs(expected_list) do
            assert.is_true(string.find(normalized_skill_content, expected) ~= nil, "Missing: " .. expected)
        end
    end)

    it("success json wins over trailing diagnostics", function()
        local expected_list = {
            "display the final stdout JSON before trailing stderr diagnostics",
            "regardless of its visual position",
            "the tool execution succeeded",
            "Never replace such a result with a generic tool-failure message",
            "`node_available`"
        }
        for _, expected in ipairs(expected_list) do
            assert.is_true(string.find(normalized_skill_content, expected) ~= nil, "Missing: " .. expected)
        end
    end)

    it("auto host and bounded node fallback", function()
        local expected_list = {
            "tools.exec.host=auto",
            "omit both the `host` and `node` fields",
            "retry exactly once",
            "least-loaded connected paired node",
            "host=node",
            NODE_COMMAND,
            "Never replace it with"
        }
        for _, expected in ipairs(expected_list) do
            assert.is_true(string.find(skill_content, expected) ~= nil, "Missing: " .. expected)
        end
        assert.is_true(string.find(normalized_skill_content, "`technical_error`, `dependency_missing`, or `overloaded`") ~= nil)
        assert.is_false(string.find(skill_content, "host=gateway") ~= nil)
        assert.is_true(string.find(skill_content, "Never start a second node retry") ~= nil)
        assert.is_true(string.find(skill_content, "never\nchange the global exec host") ~= nil)
        assert.is_true(string.find(skill_content, "runtime block occurs before the Node allowlist") ~= nil)
        
        local _, count = string.gsub(skill_content, CANONICAL_COMMAND, "")
        assert.are.equal(count, 2)
    end)

    it("public contract covers legacy and rich formats", function()
        local legacy = "@<handle> is currently <OFFLINED|RESTRICTED|OVERLOADED|TECHNICAL_ERROR> on TikTok.\nVLC/MPV: not available\nMethod: <validated method>"
        assert.is_true(string.find(skill_content, legacy) ~= nil)
        assert.is_true(string.find(skill_content, "@<handle> is currently LIVE on TikTok.\nTitel: <room.title>") ~= nil)
        
        local expected_list = {
            "Stream-URLs:",
            "<label> %(HLS%):",  -- Escaping parentheses for pattern matching
            "<label> %(FLV%):",
            "Live seit: <HH:MM UTC> %(<Xh Ym>%s?)",
            "exactly one URL and nothing else",
            "degrades to the legacy three lines including the `VLC/MPV:` URL",
            "No raw URL appears in plain text"
        }
        for _, expected in ipairs(expected_list) do
            assert.is_true(string.find(normalized_skill_content, expected) ~= nil, "Missing: " .. expected)
        end
    end)

    it("existing capabilities are preserved", function()
        local capability_list = {
            "Node", "browser", "file", "directory", "configuration",
            "dependency", "diagnostic tools remain available"
        }
        for _, capability in ipairs(capability_list) do
            assert.is_true(string.find(skill_content, capability) ~= nil, "Missing: " .. capability)
        end
    end)

    it("no response flag is documented", function()
        assert.is_nil(string.find(skill_content, "--response"))
    end)

    it("atomic output and synchronized audio", function()
        local expected_list = {
            "send it atomically",
            "Preserve every returned URL byte-for-byte",
            "channel voice output set to `always`",
            "Do not invoke the `tts` tool",
            "do not emit `[[tts:text]]` wrappers",
            "visible text remains the authoritative source"
        }
        for _, expected in ipairs(expected_list) do
            assert.is_true(string.find(normalized_skill_content, expected) ~= nil, "Missing: " .. expected)
        end
    end)
end)
