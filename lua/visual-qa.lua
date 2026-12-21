#!/usr/bin/env lua
-- abstraction-provenance: {"artifact_sha256": "3e78b10cfe4df88d6b5ddea28cc690fdfa1f18ba56abc1d8da7c3d3c0fe0ae8c", "source_sha256": "022885dd1cc9ffce3391c5884aff0801c07f1a1b0c1a09c24385e6c697ba1a3b", "target_language": "lua"}
-- visual-qa.mjs — portiert nach lua
-- Quelle: javascript, Onboarding@main:scripts/visual-qa.mjs
-- Erzeugt: 2026-12-21 durch ABSTRACTIONS_MANAGER.py

local args = {}
for i = 1, #arg do
  args[i] = arg[i]
end

local positional = {}
for _, value in ipairs(args) do
  if not value:match("^%-%-") then
    positional[#positional + 1] = value
  end
end

local function flag(name, default)
  local wanted = "--" .. name
  for i, value in ipairs(args) do
    if value == wanted then
      local next_value = args[i + 1]
      if next_value and not next_value:match("^%-%-") then
        return next_value
      end
      return default
    end
  end
  return default
end

local function has(name)
  for _, value in ipairs(args) do
    if value == "--" .. name then
      return true
    end
  end
  return false
end

local function trim(value)
  return (value:gsub("^%s+", ""):gsub("%s+$", ""))
end

local engines = {}
for engine in flag("engines", "chrome"):gmatch("[^,]*") do
  engines[#engines + 1] = trim(engine)
end

local config = {
  url = positional[1] or "http://localhost:3000",
  out = flag("out", "/tmp/visual-qa"),
  wait = flag("wait", "3500"),
  click = flag("click", false),
  full = has("full"),
  engines = engines,
}

local function json_string(value)
  local replacements = {
    ['"'] = '\\"',
    ["\\"] = "\\\\",
    ["\b"] = "\\b",
    ["\f"] = "\\f",
    ["\n"] = "\\n",
    ["\r"] = "\\r",
    ["\t"] = "\\t",
  }
  return '"' .. value:gsub('[%z\1-\31\\"]', function(char)
    return replacements[char] or string.format("\\u%04x", char:byte())
  end) .. '"'
end

local function json_encode(value)
  if type(value) == "string" then
    return json_string(value)
  elseif type(value) == "boolean" then
    return value and "true" or "false"
  elseif type(value) == "number" then
    return tostring(value)
  elseif type(value) == "table" then
    local parts = {}
    for i, item in ipairs(value) do
      parts[i] = json_encode(item)
    end
    return "[" .. table.concat(parts, ",") .. "]"
  end
  return "null"
end

local worker = [=[
import { chromium, firefox, webkit } from "playwright";
import { mkdirSync } from "node:fs";
import { join } from "node:path";
import { readFileSync } from "node:fs";

const config = JSON.parse(readFileSync(process.argv[2], "utf8"));
const URL = config.url;
const OUT = config.out;
const WAIT = parseInt(config.wait, 10);
const CLICK = config.click || null;
const FULL = config.full;
const ENGINES = config.engines;

const RESOLUTIONS = [
  { name: "desktop-1920", width: 1920, height: 1080 },
  { name: "desktop-1366", width: 1366, height: 768 },
  { name: "laptop-1440", width: 1440, height: 900 },
  { name: "tablet-1024", width: 1024, height: 768 },
  { name: "mobile-390", width: 390, height: 844 },
];

const CHROME_PATHS = ["/usr/bin/google-chrome-stable", "/usr/bin/google-chrome"];

async function launch(engine) {
  if (engine === "chrome") {
    const PROXY = process.env.HTTPS_PROXY || process.env.https_proxy || null;
    return chromium.launch({
      executablePath: CHROME_PATHS.find(() => true),
      proxy: PROXY ? { server: PROXY, bypass: "localhost,127.0.0.1,::1" } : undefined,
      args: [
        "--autoplay-policy=no-user-gesture-required",
        "--no-sandbox",
        // externe HTTPS-Ziele: TLS 1.2 max gegen den MITM-Proxy-Reset
        ...(PROXY ? ["--ssl-version-max=tls1.2"] : []),
      ],
    });
  }
  if (engine === "firefox") return firefox.launch();
  if (engine === "webkit") return webkit.launch();
  throw new Error(`Unbekannte Engine: ${engine}`);
}

mkdirSync(OUT, { recursive: true });
const manifest = [];

for (const engine of ENGINES) {
  let browser;
  try {
    browser = await launch(engine);
  } catch (e) {
    console.error(`[${engine}] Start fehlgeschlagen: ${e.message}`);
    continue;
  }
  for (const res of RESOLUTIONS) {
    const ctx = await browser.newContext({
      viewport: { width: res.width, height: res.height },
      deviceScaleFactor: 1,
    });
    const page = await ctx.newPage();
    try {
      await page.goto(URL, { waitUntil: "networkidle", timeout: 60000 });
      await page.waitForTimeout(WAIT);
      if (CLICK) {
        try {
          await page.getByRole("button", { name: CLICK }).first().click({ timeout: 8000 });
          await page.waitForTimeout(2000);
        } catch (e) {
          console.error(`[${engine}/${res.name}] Klick '${CLICK}' fehlgeschlagen: ${e.message}`);
        }
      }
      const file = join(OUT, `${engine}-${res.name}.png`);
      await page.screenshot({ path: file, fullPage: FULL });
      const phase = await page
        .locator("[data-pond-phase]")
        .getAttribute("data-pond-phase")
        .catch(() => null);
      manifest.push({ engine, res: res.name, file, phase });
      console.log(`OK  ${engine.padEnd(8)} ${res.name.padEnd(13)} phase=${phase ?? "-"}  ${file}`);
    } catch (e) {
      console.error(`ERR ${engine}/${res.name}: ${e.message}`);
    } finally {
      await ctx.close();
    }
  }
  await browser.close();
}

console.log(`\n${manifest.length} Screenshots in ${OUT}`);
]=]

local script_path = arg[0] or "visual-qa.lua"
local script_dir = script_path:match("^(.*[/\\])") or "./"

local function temporary_path(suffix)
  local temp = os.tmpname()
  os.remove(temp)
  local basename = temp:match("([^/\\]+)$") or ("visual-qa-" .. tostring(os.time()))
  return script_dir .. "." .. basename .. suffix
end

local worker_path = temporary_path(".mjs")
local config_path = temporary_path(".json")

local function write_file(path, contents)
  local file, err = io.open(path, "wb")
  if not file then
    io.stderr:write("Kann temporäre Datei nicht schreiben: " .. tostring(err) .. "\n")
    os.exit(1)
  end
  file:write(contents)
  file:close()
end

write_file(worker_path, worker)
write_file(config_path, string.format(
  '{"url":%s,"out":%s,"wait":%s,"click":%s,"full":%s,"engines":%s}',
  json_encode(config.url),
  json_encode(config.out),
  json_encode(config.wait),
  config.click and json_encode(config.click) or "null",
  json_encode(config.full),
  json_encode(config.engines)
))

local function shell_quote(value)
  return "'" .. tostring(value):gsub("'", "'\\''") .. "'"
end

local command = "node " .. shell_quote(worker_path) .. " " .. shell_quote(config_path)
local ok, reason, code = os.execute(command)

os.remove(worker_path)
os.remove(config_path)

if ok ~= true and ok ~= 0 then
  os.exit(type(code) == "number" and code or 1)
end
