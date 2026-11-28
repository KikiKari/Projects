#!/usr/bin/env lua
-- abstraction-provenance: {"artifact_sha256": "37443cb6abcdf26aa90e3888aa896d25b9fc3f886b2ab72bc8e87c69a8042ec4", "source_sha256": "5ea1a8c9a13631404f27bfdb1410099cd81f89038616abac4b49bd62666db56a", "target_language": "lua"}
-- secret-scan.mjs — portiert nach lua
-- Quelle: javascript, Onboarding@main:scripts/secret-scan.mjs
-- Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

local fs = require("lfs")
local path = require("path")

local root = path.dirname(debug.getinfo(1).source:sub(2))
local skipped = {
  ["node_modules"] = true,
  [".next"] = true,
  [".git"] = true,
  [".pytest_cache"] = true,
  ["__pycache__"] = true,
  ["media-production/raw"] = true,
  ["media-production/private"] = true,
}
local patterns = {
  "sk%-[a-zA-Z0-9_-]+",
  "[a-zA-Z0-9_-]+_[a-zA-Z0-9_-]+",
  "ELEVENLABS_API_KEY%s*=%s*['\"]?[a-zA-Z0-9]+",
  "WAVESPEED_API_KEY%s*=%s*['\"]?[a-zA-Z0-9]+",
}
local findings = {}

local function read_file(filepath)
  local file = io.open(filepath, "r")
  if not file then return "" end
  local content = file:read("*a")
  file:close()
  return content or ""
end

local function walk(directory, relative)
  for entry in fs.dir(directory) do
    if entry ~= "." and entry ~= ".." then
      local rel = relative ~= "" and relative .. "/" .. entry or entry
      local full_path = directory .. "/" .. entry
      
      -- Prüfe ob übersprungen werden soll
      local skip = false
      if entry == ".env" or (entry:sub(1, 5) == ".env." and entry ~= ".env.example") then
        skip = true
      else
        for item, _ in pairs(skipped) do
          if rel == item or rel:sub(1, #item + 1) == item .. "/" or rel:find(item, 1, true) then
            skip = true
            break
          end
        end
      end
      
      if not skip then
        local attr = fs.attributes(full_path)
        if attr and attr.mode == "directory" then
          walk(full_path, rel)
        elseif attr and attr.mode == "file" and (attr.size or 0) < 2000000 then
          local content = read_file(full_path)
          for _, pattern in ipairs(patterns) do
            if string.find(content, pattern) then
              table.insert(findings, rel)
              break
            end
          end
        end
      end
    end
  end
end

walk(root, "")

if #findings > 0 then
  local unique_findings = {}
  for _, finding in ipairs(findings) do
    unique_findings[finding] = true
  end
  local result = {}
  for finding, _ in pairs(unique_findings) do
    table.insert(result, finding)
  end
  print("Secret-Scan fehlgeschlagen: " .. table.concat(result, ", "))
  os.exit(1)
end

print("Secret-Scan bestanden.")
