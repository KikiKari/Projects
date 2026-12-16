#!/usr/bin/env lua
-- abstraction-provenance: {"artifact_sha256": "dec0b0c0ccf37cd1a713bf772aadd6644c63d4ffd8ee4480d8505b061e6805f9", "source_sha256": "4557114fc136c3240a55751a5790e051212e1e8b1c6e659b65b474a2cc2aff14", "target_language": "lua"}
-- update_readme_stats.py — portiert nach lua
-- Quelle: python, OpenClaw@main:scripts/update_readme_stats.py
-- Erzeugt: 2026-12-16 durch ABSTRACTIONS_MANAGER.py

-- Fetch ClawHub stats and update README.md download counts and security status.

local http = require("socket.http")
local ltn12 = require("ltn12")
local json = require("cjson")
local io = io
local os = os
local string = string
local table = table
local math = math
local pairs = pairs
local ipairs = ipairs
local print = print
local error = error
local sys_exit = os.exit

local API_BASE = "https://clawhub.ai/api/v1"
local TOKEN = os.getenv("CLAWHUB_TOKEN") or ""

local SKILLS = {
    { "Cluster Gateway",           "cluster-gateway" },
    { "MCP Tool Utils",            "mcp-tool-utils" },
    { "Reports Creator",           "reports-creator" },
    { "Relay Node",                "relay-node" },
    { "JSON Utils",                "json-utils" },
    { "Log Collector",             "log-collector" },
    { "TikTok Live Monitor",       "tiktok-live-monitor" },
    { "Doc Scraper",               "doc-scraper" },
    { "Workspace Database Manager","workspace-database-manager" },
    { "Scripting Utils",           "scripting-utils" },
}

local function fetch_skill(slug)
    local url = API_BASE .. "/skills/" .. slug
    local headers = {
        ["Accept"] = "application/json",
    }
    if TOKEN ~= "" then
        headers["Authorization"] = "Bearer " .. TOKEN
    end

    local body = {}
    local res, code, headers, status = http.request{
        url = url,
        method = "GET",
        headers = headers,
        sink = ltn12.sink.table(body),
        timeout = 10,
    }

    if code ~= 200 then
        error(string.format("HTTP %d: %s", code, status or "unknown error"))
    end

    local data = json.decode(table.concat(body))
    if not data then
        error("Failed to decode JSON response")
    end
    return data
end

local function parse_skill(data)
    local skill = data.skill or {}
    local stats = skill.stats or {}
    local latestVersion = data.latestVersion or {}
    local version = latestVersion.version or "1.0.0"
    local mod = data.moderation

    local downloads = stats.downloads or 0

    local security
    if mod == nil then
        security = "✅ Pass"
    elseif mod.isMalwareBlocked then
        security = "🚫 Blocked"
    else
        security = "🔍 Review"
    end

    if not string.match(version, "^v") then
        version = "v" .. version
    end

    return {
        downloads = downloads,
        version   = version,
        security  = security,
    }
end

local function main()
    local stats = {}
    local errors = 0

    for _, skill in ipairs(SKILLS) do
        local name, slug = skill[1], skill[2]
        local ok, data = pcall(fetch_skill, slug)
        if ok then
            local s = parse_skill(data)
            stats[slug] = s
            print(string.format("  OK  %s: %d downloads, %s, %s", slug, s.downloads, s.version, s.security))
        else
            print(string.format("  ERR %s: %s", slug, data), io.stderr)
            errors = errors + 1
        end
    end

    if next(stats) == nil then
        print("No data fetched — aborting.", io.stderr)
        sys_exit(1)
    end

    local f, err = io.open("README.md", "r")
    if not f then
        error("Failed to open README.md for reading: " .. err)
    end
    local content = f:read("*all")
    f:close()

    for _, skill in ipairs(SKILLS) do
        local name, slug = skill[1], skill[2]
        if stats[slug] then
            local dl = stats[slug].downloads
            local pattern = string.format("(|%s[^|]*|[^|]*|)%s(|)", name, "%s*%d+%s*")
            local replacement = string.format("%s %d %s", "%1", dl, "%2")
            local new_content, n = string.gsub(content, pattern, replacement)
            if n > 0 then
                content = new_content
                print(string.format("  Updated: %s -> %d", name, dl))
            end
        end
    end

    local f_out, err_out = io.open("README.md", "w")
    if not f_out then
        error("Failed to open README.md for writing: " .. err_out)
    end
    f_out:write(content)
    f_out:close()

    local count = 0
    for _ in pairs(stats) do count = count + 1 end
    print(string.format("Done: %d skills, %d errors.", count, errors))
end

main()
