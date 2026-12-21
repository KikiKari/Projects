#!/usr/bin/env lua
-- abstraction-provenance: {"artifact_sha256": "debbb7450f2816404b3565b511a84195060ba3ce9772738ca820fb1c4ced7a22", "source_sha256": "296d7bf0d3cace886989f316ec627d932e5f8a2dff0be67e37a7b700ce6a1637", "target_language": "lua"}
-- websearch-monitor.sh — portiert nach lua
-- Quelle: shell, OpenClaw@gateway1:scripts/websearch-monitor.sh
-- auch in: OpenClaw@gateway2:scripts/websearch-monitor.sh
-- Erzeugt: 2026-12-21 durch ABSTRACTIONS_MANAGER.py

-- Web-Suchskript: Server-Monitoring mit Tavily
-- Verwendung: ./websearch-monitor.lua [TOPIC]

local topic = arg[1]
if topic == nil or topic == "" then
    topic = "Linux kernel security updates"
end

local function shell_quote(value)
    return "'" .. value:gsub("'", "'\\''") .. "'"
end

-- Sicherheitsnachrichten prüfen
io.write("Prüfe: ", topic, "\n")

local check = io.popen("command -v tvly >/dev/null 2>&1 && printf yes", "r")
local has_tvly = false
if check then
    has_tvly = check:read("*a") == "yes"
    check:close()
end

local command
if has_tvly then
    command = "tvly search " .. shell_quote(topic)
        .. " --topic news --time-range week --max-results 5"
        .. " --include-answer advanced 2>/dev/null"
        .. " | jq -r '.answer // \"Keine Zusammenfassung verfügbar\"'"
else
    -- Fallback auf eine einfache Websuche
    local query = topic:gsub(" ", "+")
    local url = "http://localhost:8888/search?q=" .. query .. "&format=json"
    command = "curl -s " .. shell_quote(url)
        .. " 2>/dev/null | jq -r '.results[:3] | .[] | \"\\(.title)\\n\\(.url)\"'"
        .. " || echo \"SearXNG nicht verfügbar\""
end

local process = io.popen(command, "r")
if process then
    io.write(process:read("*a"))
    process:close()
end
