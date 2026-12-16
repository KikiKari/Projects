#!/usr/bin/env lua
-- abstraction-provenance: {"artifact_sha256": "a89285016bbb1d33a8dbe4316656264e685b06196a783ce5b78a378c79c1e1df", "source_sha256": "ee8d639d71e2971227d28f536f79360e06143dd39afa48f1fa56db29b7967ed0", "target_language": "lua"}
-- wavespeed-image.js — portiert nach lua
-- Quelle: javascript, OpenClaw@gateway1:scripts/wavespeed-image.js
-- auch in: OpenClaw@gateway2:scripts/wavespeed-image.js
-- auch in: OpenClaw@gateway2:wavespeed-image.js
-- Erzeugt: 2026-12-16 durch ABSTRACTIONS_MANAGER.py

-- WaveSpeed Image Analysis Tool
-- Nur auf Nutzerwunsch — kostenpflichtig ($0.14/Bild)

local API_BASE = 'https://api.wavespeed.ai/v1'
local MAX_IMAGES = 7
local PRICE_PER_IMAGE = 0.14

-- Token aus der Umgebung laden
local BANANA_TOKEN = os.getenv('BANANA_TOKEN')

-- Entspricht String.prototype.padEnd
local function padEnd(s, len)
  s = tostring(s)
  if #s >= len then
    return s
  end
  return s .. string.rep(' ', len - #s)
end

-- Entspricht path.basename
local function basename(p)
  p = tostring(p):gsub('/+$', '')
  return p:match('([^/]+)$') or p
end

-- Entspricht fs.existsSync
local function fileExists(p)
  if os.rename(p, p) then
    return true
  end
  local f = io.open(p, 'r')
  if f then
    f:close()
    return true
  end
  return false
end

local function showUsage()
  print([[
Usage: wavespeed-image <command> [options]

Commands:
  analyze <image...>    Analyze one or more images

Options:
  --prompt <text>       Analysis prompt (required)
  --dry-run             Show cost without executing
  -h, --help            Show this help

Examples:
  wavespeed-image analyze photo.jpg --prompt "What's in this image?"
  wavespeed-image analyze img1.jpg img2.jpg --prompt "Compare these"
]])
end

local function showCostWarning(imageCount)
  local totalCost = string.format('%.2f', imageCount * PRICE_PER_IMAGE)
  local lines = {
    '',
    '╔════════════════════════════════════════════════════════════╗',
    '║  ⚠️  KOSTENHINWEIS — WaveSpeed Image Analysis              ║',
    '╠════════════════════════════════════════════════════════════╣',
    '║  Anzahl Bilder: ' .. padEnd(tostring(imageCount), 44) .. '║',
    '║  Preis pro Bild: $' .. padEnd(tostring(PRICE_PER_IMAGE), 43) .. '║',
    '║  Gesamtkosten: ~$' .. padEnd(totalCost, 44) .. '║',
    '╠════════════════════════════════════════════════════════════╣',
    '║  Abrechnung über dein WaveSpeed Guthaben                   ║',
    '║  https://wavespeed.ai/account/billing                      ║',
    '╚════════════════════════════════════════════════════════════╝',
    '',
  }
  print(table.concat(lines, '\n'))
end

local function confirmExecution(args)
  -- Im OpenClaw-Kontext würde dies vom System übernommen
  -- Für die CLI: explizites --confirm Flag erforderlich
  for _, a in ipairs(args) do
    if a == '--confirm' then
      return true
    end
  end
  return false
end

local function analyzeImages(imagePaths, prompt)
  print(string.format('\n🖼️  Analysiere %d Bilder...', #imagePaths))
  print(string.format('📝 Prompt: "%s"', prompt))
  print('\n⏳ Anfrage wird gesendet...\n')

  -- TODO: Echten API-Aufruf implementieren
  -- Vorerst wird eine simulierte Antwort zurückgegeben
  local results = {}
  for _, img in ipairs(imagePaths) do
    local base = basename(img)
    results[#results + 1] = {
      file = base,
      analysis = string.format('[Analyse-Ergebnis für %s würde hier stehen]', base),
    }
  end

  return {
    success = true,
    results = results,
  }
end

local function main()
  local args = {}
  if arg then
    for i = 1, #arg do
      args[i] = arg[i]
    end
  end

  local function has(flag)
    for _, a in ipairs(args) do
      if a == flag then
        return true
      end
    end
    return false
  end

  if #args == 0 or has('-h') or has('--help') then
    showUsage()
    os.exit(0)
  end

  -- Authentifizierung prüfen
  if not BANANA_TOKEN then
    io.stderr:write('❌ Fehler: BANANA_TOKEN nicht gesetzt in ~/.config/openclaw/env\n')
    os.exit(1)
  end

  local command = args[1]

  if command == 'analyze' then
    -- Argumente parsen
    local imagePaths = {}
    local prompt = ''
    local i = 2

    while i <= #args do
      if args[i] == '--prompt' then
        i = i + 1
        prompt = args[i] or ''
      elseif args[i] == '--dry-run' then
        -- Überspringen
      elseif args[i] == '--confirm' then
        -- Überspringen
      elseif not args[i]:match('^%-%-') then
        imagePaths[#imagePaths + 1] = args[i]
      end
      i = i + 1
    end

    -- Validieren
    if #imagePaths == 0 then
      io.stderr:write('❌ Fehler: Mindestens ein Bild-Pfad erforderlich\n')
      os.exit(1)
    end

    if #imagePaths > MAX_IMAGES then
      io.stderr:write(string.format('❌ Fehler: Maximum %d Bilder erlaubt\n', MAX_IMAGES))
      os.exit(1)
    end

    if prompt == '' then
      io.stderr:write('❌ Fehler: --prompt erforderlich\n')
      os.exit(1)
    end

    -- Prüfen, ob die Dateien existieren
    for _, img in ipairs(imagePaths) do
      if not fileExists(img) then
        io.stderr:write(string.format('❌ Fehler: Datei nicht gefunden: %s\n', img))
        os.exit(1)
      end
    end

    -- Kostenhinweis anzeigen
    showCostWarning(#imagePaths)

    -- Dry-run
    if has('--dry-run') then
      print('✅ Dry-run: Keine API-Anfrage gesendet\n')
      os.exit(0)
    end

    -- Bestätigung prüfen
    if not confirmExecution(args) then
      print('\n⚠️  Hinweis: Füge --confirm hinzu um die Anfrage auszuführen')
      print(string.format('   Befehl: wavespeed-image analyze %s --prompt "%s" --confirm\n',
        table.concat(imagePaths, ' '), prompt))
      os.exit(0)
    end

    -- Ausführen
    local result = analyzeImages(imagePaths, prompt)

    if result.success then
      print('✅ Analyse abgeschlossen\n')
      for _, r in ipairs(result.results) do
        print(string.format('📄 %s:', r.file))
        print(string.format('   %s\n', r.analysis))
      end
    end
  else
    io.stderr:write(string.format('❌ Unbekannter Befehl: %s\n', command))
    showUsage()
    os.exit(1)
  end
end

local ok, err = pcall(main)
if not ok then
  io.stderr:write('❌ Fehler: ' .. tostring(err) .. '\n')
  os.exit(1)
end
