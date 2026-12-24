#!/usr/bin/env lua
-- abstraction-provenance: {"artifact_sha256": "a764651d1c12f6c87a675da061eae9b76eade3a922be9bf99976a4bfba5a430d", "source_sha256": "1c74aa0ec785639584af8f4d4e128e120c85d9712a7fca7650c80bfc0c1fe946", "target_language": "lua"}
-- tiktok-get-stream.js — portiert nach lua
-- Quelle: javascript, OpenClaw@gateway1:skills/tiktok-live/scripts/tiktok-get-stream.js
-- Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py

local json = require("cjson")

local function quote(value)
    return "'" .. tostring(value):gsub("'", "'\\''") .. "'"
end

local function read_file(path)
    local file = io.open(path, "rb")
    if not file then
        return nil
    end
    local contents = file:read("*a")
    file:close()
    return contents
end

local function write_file(path, contents)
    local file, err = io.open(path, "wb")
    if not file then
        return nil, err
    end
    file:write(contents)
    file:close()
    return true
end

local function remove_file(path)
    if path then
        os.remove(path)
    end
end

local function run_command(command, stdout_path, stderr_path)
    local status = os.execute(command .. " >" .. quote(stdout_path) .. " 2>" .. quote(stderr_path))
    if type(status) == "number" then
        return status == 0
    end
    return status == true
end

local function now_iso()
    return os.date("!%Y-%m-%dT%H:%M:%S.000Z")
end

local function encode(value)
    local ok, result = pcall(json.encode, value)
    if ok then
        return result
    end
    return "{}"
end

local function emit_error(value)
    io.stderr:write(encode(value), "\n")
end

local function exit(code)
    os.exit(code)
end

local raw_username = arg[1]
if not raw_username or raw_username == "" then
    io.stderr:write("Usage: lua tiktok-get-stream.lua <username>\n")
    exit(1)
end

local username = raw_username:gsub("^@+", "")
if username == "" then
    io.stderr:write("Username must not be empty\n")
    exit(1)
end

local limit = tonumber(os.getenv("TIKTOK_MAX_LOAD_PER_CPU") or "")
if limit and limit > 0 and limit == limit and limit < math.huge then
    local load_file = io.open("/proc/loadavg", "r")
    local load_average = 0
    if load_file then
        load_average = tonumber(load_file:read("*n")) or 0
        load_file:close()
    end

    local cpu_count = 0
    local cpu_file = io.open("/proc/cpuinfo", "r")
    if cpu_file then
        for line in cpu_file:lines() do
            if line:match("^processor%s*:") then
                cpu_count = cpu_count + 1
            end
        end
        cpu_file:close()
    end
    cpu_count = math.max(1, cpu_count)

    local normalized_load = load_average / cpu_count
    if normalized_load > limit then
        io.stderr:write(string.format(
            "NODE_BUSY normalizedLoad=%.2f limit=%s\n",
            normalized_load,
            tostring(limit)
        ))
        exit(75)
    end
end

local script_path = arg[0] or ""
local script_dir = script_path:match("^(.*[/\\])") or "./"
local checker_path = script_dir .. "tiktok-check-profile.js"
local node = os.getenv("NODE") or "node"

local checker_stdout = os.tmpname()
local checker_stderr = os.tmpname()
local checker_command = "timeout 60s " .. quote(node) .. " " ..
    quote(checker_path) .. " " .. quote(username)

local checker_ok = run_command(checker_command, checker_stdout, checker_stderr)
local checker_out = read_file(checker_stdout) or ""
local checker_err = read_file(checker_stderr) or ""
remove_file(checker_stdout)
remove_file(checker_stderr)

if #checker_out > 1024 * 1024 then
    checker_out = ""
end
if #checker_err > 1024 * 1024 then
    checker_err = ""
end

local live_result
local parsed_ok, parsed_result = pcall(json.decode, checker_out)
if parsed_ok and type(parsed_result) == "table" then
    live_result = parsed_result
else
    parsed_ok, parsed_result = pcall(json.decode, checker_err)
    if parsed_ok and type(parsed_result) == "table" then
        live_result = parsed_result
    end
end

if not checker_ok or not live_result or live_result.isLive ~= true then
    emit_error({
        username = username,
        isLive = false,
        error = "User is not currently live.",
        timestamp = now_iso()
    })
    exit(1)
end

local browser_bridge = [=[
const { chromium } = require('playwright');

(async () => {
    let browser;
    try {
        browser = await chromium.launch({ headless: true });
        const context = await browser.newContext({
            userAgent: 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36'
        });
        const page = await context.newPage();
        const flvUrls = [];

        page.on('request', request => {
            const url = request.url();
            if (url.includes('.flv') || url.includes('pull-flv')) {
                flvUrls.push({
                    url,
                    type: request.resourceType(),
                    timestamp: new Date().toISOString()
                });
            }
        });

        await page.goto(`https://www.tiktok.com/@${process.argv[2]}/live`, {
            waitUntil: 'load',
            timeout: 60000
        });

        await page.waitForTimeout(3000);

        const acceptButton = await page.$('button[data-e2e="cookie-banner-accept"]');
        if (acceptButton) {
            await acceptButton.click();
            await page.waitForTimeout(1000);
        }

        await page.waitForTimeout(8000);
        await page.waitForTimeout(10000);

        const video = await page.$('video');
        if (video) {
            await video.evaluate(v => v.play()).catch(() => {});
            await page.waitForTimeout(3000);
        }

        await browser.close();
        browser = null;
        process.stdout.write(JSON.stringify({ streams: flvUrls }));
    } catch (error) {
        if (browser) {
            try { await browser.close(); } catch (_) {}
        }
        process.stdout.write(JSON.stringify({
            error: true,
            message: error && error.message ? error.message : String(error)
        }));
        process.exitCode = 1;
    }
})();
]=]

local bridge_path = os.tmpname() .. ".js"
local bridge_stdout = os.tmpname()
local bridge_stderr = os.tmpname()
local write_ok, write_err = write_file(bridge_path, browser_bridge)
if not write_ok then
    emit_error({
        error = true,
        message = tostring(write_err),
        timestamp = now_iso()
    })
    exit(1)
end

local bridge_command = "timeout 120s " .. quote(node) .. " " ..
    quote(bridge_path) .. " " .. quote(username)
local bridge_ok = run_command(bridge_command, bridge_stdout, bridge_stderr)
local bridge_out = read_file(bridge_stdout) or ""
local bridge_err = read_file(bridge_stderr) or ""
remove_file(bridge_path)
remove_file(bridge_stdout)
remove_file(bridge_stderr)

local bridge_result
local bridge_parse_ok, bridge_parsed = pcall(json.decode, bridge_out)
if bridge_parse_ok and type(bridge_parsed) == "table" then
    bridge_result = bridge_parsed
end

if not bridge_result then
    emit_error({
        error = true,
        message = bridge_err ~= "" and bridge_err or "Unable to read browser output.",
        timestamp = now_iso()
    })
    exit(1)
end

if bridge_result.error then
    emit_error({
        error = true,
        message = bridge_result.message or "Browser error",
        timestamp = now_iso()
    })
    exit(1)
end

local streams = {}
local seen = {}
for _, item in ipairs(bridge_result.streams or {}) do
    if item.url and not seen[item.url] then
        seen[item.url] = true
        streams[#streams + 1] = item
    end
end

if #streams == 0 then
    emit_error({
        username = username,
        isLive = false,
        error = "No stream URLs found - user may not be live",
        timestamp = now_iso()
    })
    exit(1)
end

local quality_suffixes = {
    { "_origin.", 600 },
    { "_uhd_60.", 550 },
    { "_uhd.", 540 },
    { "_hd_60.", 500 },
    { "_hd.", 450 },
    { "_sd.", 350 },
    { "_ld.", 250 }
}

local function quality(url)
    for _, entry in ipairs(quality_suffixes) do
        if url:find(entry[1], 1, true) then
            return entry[2]
        end
    end
    local resolution = url:match("(%d+)p")
    return tonumber(resolution) or 0
end

for index, item in ipairs(streams) do
    item._original_index = index
end

table.sort(streams, function(a, b)
    local qa = quality(a.url)
    local qb = quality(b.url)
    if qa == qb then
        return a._original_index < b._original_index
    end
    return qa > qb
end)

for _, item in ipairs(streams) do
    item._original_index = nil
end

local array_metatable = { __json_array = true }

local function is_array(value)
    if getmetatable(value) and getmetatable(value).__json_array then
        return true
    end
    local count, maximum = 0, 0
    for key in pairs(value) do
        if type(key) ~= "number" or key < 1 or key % 1 ~= 0 then
            return false
        end
        count = count + 1
        maximum = math.max(maximum, key)
    end
    return count > 0 and count == maximum
end

local function pretty(value, depth)
    depth = depth or 0
    local value_type = type(value)

    if value == json.null then
        return "null"
    elseif value_type == "string" then
        return json.encode(value)
    elseif value_type ~= "table" then
        return json.encode(value)
    end

    local indent = string.rep("  ", depth)
    local child_indent = string.rep("  ", depth + 1)
    local entries = {}

    if is_array(value) then
        for index = 1, #value do
            entries[#entries + 1] = child_indent .. pretty(value[index], depth + 1)
        end
        if #entries == 0 then
            return "[]"
        end
        return "[\n" .. table.concat(entries, ",\n") .. "\n" .. indent .. "]"
    end

    local keys = {}
    for key in pairs(value) do
        keys[#keys + 1] = key
    end
    table.sort(keys, function(a, b)
        return tostring(a) < tostring(b)
    end)

    for _, key in ipairs(keys) do
        entries[#entries + 1] = child_indent .. json.encode(tostring(key)) ..
            ": " .. pretty(value[key], depth + 1)
    end

    if #entries == 0 then
        return "{}"
    end
    return "{\n" .. table.concat(entries, ",\n") .. "\n" .. indent .. "}"
end

setmetatable(streams, array_metatable)

local output = {
    username = username,
    isLive = true,
    streamCount = #streams,
    streams = streams,
    vlcCommand = 'vlc "' .. streams[1].url .. '"',
    timestamp = now_iso()
}

io.stdout:write(pretty(output, 0), "\n")
exit(0)
