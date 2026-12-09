#!/usr/bin/env lua
-- abstraction-provenance: {"artifact_sha256": "daaa63c7532addb4fd34e5d54414485e85261663c761c8d65a8129795c6af7cd", "source_sha256": "3fed8b6be2b9b8639b55bcaf18c09c0395ac005ab02c27f2dff26ca20b5d5825", "target_language": "lua"}
-- generate-wavespeed.mjs — portiert nach lua
-- Quelle: javascript, Onboarding@main:scripts/generate-wavespeed.mjs
-- Erzeugt: 2026-12-09 durch ABSTRACTIONS_MANAGER.py

local http = require("socket.http")
local ltn12 = require("ltn12")
local json = require("cjson")
local fs = require("fs")
local path = require("path")

local key = os.getenv("WAVESPEED_API_KEY")
if not key then
  error("WAVESPEED_API_KEY fehlt.")
end

local function read_file(path_str)
  local file, err = io.open(path_str, "r")
  if not file then error("Konnte Datei nicht lesen: " .. path_str .. ": " .. (err or "unbekannter Fehler")) end
  local content = file:read("*a")
  file:close()
  return content
end

local function write_file(path_str, content)
  local file, err = io.open(path_str, "w")
  if not file then error("Konnte Datei nicht schreiben: " .. path_str .. ": " .. (err or "unbekannter Fehler")) end
  file:write(content)
  file:close()
end

local function file_exists(path_str)
  local f = io.open(path_str, "r")
  if f then
    f:close()
    return true
  end
  return false
end

local function mkdir_recursive(dir)
  local cmd = "mkdir -p " .. dir
  local status = os.execute(cmd)
  if status ~= 0 then
    error("Konnte Verzeichnis nicht erstellen: " .. dir)
  end
end

local function base64_encode_file(file_path)
  local f = io.open(file_path, "rb")
  if not f then error("Konnte Datei nicht öffnen: " .. file_path) end
  local data = f:read("*a")
  f:close()
  local encoded = ""
  local b64_chars = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
  local i = 1
  while i <= #data do
    local a = data:byte(i)
    local b = data:byte(i + 1) or 0
    local c = data:byte(i + 2) or 0
    local triple = (a * 256 * 256) + (b * 256) + c
    local sextet1 = math.floor(triple / 262144) % 64
    local sextet2 = math.floor(triple / 4096) % 64
    local sextet3 = math.floor(triple / 64) % 64
    local sextet4 = triple % 64
    local pad = 0
    if i + 1 > #data then pad = 2
    elseif i + 2 > #data then pad = 1 end
    local s1 = b64_chars:sub(sextet1 + 1, sextet1 + 1)
    local s2 = b64_chars:sub(sextet2 + 1, sextet2 + 1)
    local s3 = (pad >= 1) and "=" or b64_chars:sub(sextet3 + 1, sextet3 + 1)
    local s4 = (pad >= 2) and "=" or b64_chars:sub(sextet4 + 1, sextet4 + 1)
    encoded = encoded .. s1 .. s2 .. s3 .. s4
    i = i + 3
  end
  return encoded
end

local script_dir = path.dirname(arg[0])
local base_dir = path.join(script_dir, "..")
local media_prod_dir = path.join(base_dir, "media-production")
local raw_dir = path.join(media_prod_dir, "raw")
local public_dir = path.join(base_dir, "public", "media")

mkdir_recursive(raw_dir)
mkdir_recursive(public_dir)

local jobs_file = path.join(media_prod_dir, "wavespeed-jobs.json")
local jobs = json.decode(read_file(jobs_file))

local result_url = path.join(media_prod_dir, "wavespeed-results.json")
local log = {}
if file_exists(result_url) then
  log = json.decode(read_file(result_url))
end

for _, job in ipairs(jobs) do
  local raw_path = path.join(raw_dir, job.id .. ".png")
  local target_path = path.join(public_dir, job.output .. ".png")
  local already_generated = file_exists(raw_path)
  if already_generated then
    local found = false
    for _, entry in ipairs(log) do
      if entry.id == job.id then
        found = true
        break
      end
    end
    if not found then
      table.insert(log, {
        id = job.id,
        requestId = "completed-before-resume",
        model = "google/nano-banana-2/edit",
        resolution = "4k",
        plannedCostUsd = 0.14,
        output = job.output .. ".png"
      })
      write_file(result_url, json.encode(log))
    end
    print("Übersprungen: " .. job.id .. " ist bereits vorhanden.")
    goto continue
  end

  local images = {}
  for _, img in ipairs(job.images) do
    if string.match(img, "^https?:") or string.match(img, "^data:") then
      table.insert(images, img)
    else
      local full_path = path.join(base_dir, img)
      local bytes = base64_encode_file(full_path)
      table.insert(images, "data:image/png;base64," .. bytes)
    end
  end

  local body = json.encode({
    prompt = job.prompt,
    images = images,
    aspect_ratio = job.aspectRatio,
    resolution = "4k",
    output_format = "png",
    enable_web_search = false,
    enable_image_search = false,
    enable_sync_mode = false,
    enable_base64_output = false
  })

  local response_body = {}
  local res, code, headers, status = http.request{
    url = "https://api.wavespeed.ai/api/v3/google/nano-banana-2/edit",
    method = "POST",
    headers = {
      ["Authorization"] = "Bearer " .. key,
      ["Content-Type"] = "application/json",
      ["Content-Length"] = #body
    },
    source = ltn12.source.string(body),
    sink = ltn12.sink.table(response_body)
  }

  if not res or code ~= 200 then
    local detail = table.concat(response_body)
    error("WaveSpeed submit fehlgeschlagen: " .. tostring(code) .. " " .. detail)
  end

  local submitted = json.decode(table.concat(response_body))
  local requestId = submitted.data and submitted.data.id or submitted.id

  local result
  for attempt = 1, 90 do
    os.execute("sleep 4") -- 4 Sekunden warten
    response_body = {}
    local poll_res, poll_code, poll_headers, poll_status = http.request{
      url = "https://api.wavespeed.ai/api/v3/predictions/" .. requestId .. "/result",
      method = "GET",
      headers = {
        ["Authorization"] = "Bearer " .. key
      },
      sink = ltn12.sink.table(response_body)
    }
    if not poll_res or poll_code ~= 200 then
      error("WaveSpeed poll fehlgeschlagen: " .. tostring(poll_code))
    end
    result = json.decode(table.concat(response_body))
    if result.data and result.data.status == "completed" then
      break
    elseif result.data and result.data.status == "failed" then
      error("WaveSpeed job fehlgeschlagen: " .. job.id)
    end
  end

  local url = result and result.data and result.data.outputs and result.data.outputs[1]
  if not url then
    error("Kein Output für " .. job.id)
  end

  -- Download des Bildes
  response_body = {}
  local img_res, img_code, img_headers, img_status = http.request{
    url = url,
    method = "GET",
    sink = ltn12.sink.table(response_body)
  }
  if not img_res or img_code ~= 200 then
    error("Konnte Bild nicht herunterladen: " .. url .. " (Status " .. tostring(img_code) .. ")")
  end

  local bytes = table.concat(response_body)
  write_file(raw_path, bytes)
  write_file(target_path, bytes)

  table.insert(log, {
    id = job.id,
    requestId = requestId,
    model = "google/nano-banana-2/edit",
    resolution = "4k",
    plannedCostUsd = 0.14,
    output = job.output .. ".png"
  })
  write_file(result_url, json.encode(log))
  print("Abgeschlossen: " .. job.id)

  ::continue::
end

write_file(result_url, json.encode(log))
print("WaveSpeed abgeschlossen: " .. #log .. " Assets, geplante Basiskosten $" .. string.format("%.2f", #log * 0.14) .. ".")
