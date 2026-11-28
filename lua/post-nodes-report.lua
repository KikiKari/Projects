#!/usr/bin/env lua
-- abstraction-provenance: {"artifact_sha256": "3df3fd351a5f30a66e7497304171c77ac11342c6b128409e9839227f84202bc5", "source_sha256": "04afaeaf031d1de3a9c71606dba8c1d6ea78b3b575d8ecf94af9256d4dc3886d", "target_language": "lua"}
-- post-nodes-report.js — portiert nach lua
-- Quelle: javascript, OpenClaw@gateway1:scripts/post-nodes-report.js
-- auch in: OpenClaw@gateway2:scripts/post-nodes-report.js
-- Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

local fs = require('fs')
local path = require('path')

-- Pfade
local DASHBOARD_PATH = path.join(os.getenv('PWD'), '../dashboards/nodes-overview.md')
local REPORT_LOG = path.join(os.getenv('PWD'), '../logs/nodes-report.log')

-- Farbcodes
local C = {
  green = '\27[32m',
  yellow = '\27[33m',
  red = '\27[31m',
  reset = '\27[0m'
}

function postReport()
  local content, err = fs.readFileSync(DASHBOARD_PATH, 'utf-8')
  if not content then
    print(C.red .. "❌ Fehler beim Lesen der Dashboard-Datei:" .. C.reset .. " " .. tostring(err))
    return
  end

  -- Nachricht über OpenClaw message senden
  local escaped_content = string.gsub(content, "\n", "\\n")
  local messageCmd = string.format("openclaw message send --target=main --message \"%s\"", escaped_content)

  local success, exit_code, signal = os.execute(messageCmd)
  if success and exit_code == 0 then
    print(C.green .. "✅ Report erfolgreich im 'main'-Channel gepostet." .. C.reset)
    local log_entry = "[" .. os.date("!%Y-%m-%dT%H:%M:%SZ") .. "] Report posted.\n"
    fs.appendFileSync(REPORT_LOG, log_entry)
  else
    print(C.red .. "❌ Fehler beim Senden der Nachricht:" .. C.reset .. " " .. tostring(signal or exit_code))
    local log_entry = "[" .. os.date("!%Y-%m-%dT%H:%M:%SZ") .. "] Failed to post: " .. tostring(signal or exit_code) .. "\n"
    fs.appendFileSync(REPORT_LOG, log_entry)
  end
end

-- Hauptausführung
print(C.yellow .. "📤 Sende Nodes-Übersicht in 'main'..." .. C.reset)
postReport()
