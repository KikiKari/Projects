#!/usr/bin/env lua
-- abstraction-provenance: {"artifact_sha256": "d186430f19682606dff1119cf5e53645326ad710cd9b0700c27274baca908667", "source_sha256": "e4fcb95b6aa05b8fa419b7ed085317debab4e29b8cfb62a4d3ab8ec952610874", "target_language": "lua"}
-- tiktok-get-stream.js — portiert nach lua
-- Quelle: javascript, OpenClaw@gateway2:skills/tiktok-live-mon/scripts/tiktok-get-stream.js
-- Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py

local function scriptDirectory()
    local source = arg[0] or "."
    local directory = source:match("^(.*)/[^/]*$")
    return directory or "."
end

local scriptDir = scriptDirectory()
package.path = scriptDir .. "/?.lua;" .. package.path

local common = require("tiktok-common")

local json
local jsonKind
local ok, module = pcall(require, "cjson")
if ok then
    json = module
    jsonKind = "cjson"
else
    ok, module = pcall(require, "dkjson")
    if ok then
        json = module
        jsonKind = "dkjson"
    else
        io.stderr:write("Missing JSON library: install lua-cjson or dkjson\n")
        os.exit(2)
    end
end

local function array(value)
    value = value or {}
    if jsonKind == "cjson" and json.array_mt then
        return setmetatable(value, json.array_mt)
    end
    return value
end

local function encode(value, pretty)
    if jsonKind == "dkjson" then
        return json.encode(value, { indent = pretty and true or nil })
    end
    return json.encode(value)
end

local function decode(value)
    if jsonKind == "dkjson" then
        return json.decode(value)
    end
    return json.decode(value)
end

local function log(message)
    io.stderr:write(tostring(message), "\n")
end

local function timestamp()
    return os.date("!%Y-%m-%dT%H:%M:%S.000Z")
end

local function shellQuote(value)
    return "'" .. tostring(value):gsub("'", "'\\''") .. "'"
end

local function readFile(path, limit)
    local file = io.open(path, "rb")
    if not file then
        return ""
    end
    local value = file:read(limit or "*a") or ""
    file:close()
    return value
end

local function fileSize(path)
    local pipe = io.popen("wc -c < " .. shellQuote(path) .. " 2>/dev/null", "r")
    if not pipe then
        return 0
    end
    local value = tonumber(pipe:read("*a"):match("%d+")) or 0
    pipe:close()
    return value
end

local function temporaryName()
    local pipe = io.popen("mktemp -d 2>/dev/null", "r")
    if not pipe then
        return nil
    end
    local value = pipe:read("*l")
    pipe:close()
    return value
end

local FALLBACK_TIMEOUT_SECONDS = 45
local FALLBACK_MAX_OUTPUT = 1024 * 1024

local function runFallback(scriptPath, args)
    local tempDir = temporaryName()
    if not tempDir then
        return {
            code = 2,
            stdout = "",
            stderr = "unable to create temporary directory"
        }
    end

    local stdoutPath = tempDir .. "/stdout"
    local stderrPath = tempDir .. "/stderr"
    local statusPath = tempDir .. "/status"

    local commandArgs = {
        "setsid",
        "timeout",
        "--signal=TERM",
        "--kill-after=3s",
        tostring(FALLBACK_TIMEOUT_SECONDS) .. "s",
        "bash",
        scriptPath
    }
    for _, value in ipairs(args) do
        commandArgs[#commandArgs + 1] = value
    end

    local quoted = {}
    for _, value in ipairs(commandArgs) do
        quoted[#quoted + 1] = shellQuote(value)
    end

    local command = "ulimit -f 2048 2>/dev/null; "
        .. table.concat(quoted, " ")
        .. " >" .. shellQuote(stdoutPath)
        .. " 2>" .. shellQuote(stderrPath)
        .. "; printf '%s' \"$?\" >" .. shellQuote(statusPath)

    local executed = os.execute("bash -c " .. shellQuote(command) .. " >/dev/null 2>&1")
    local statusCode = tonumber(readFile(statusPath, 64):match("%d+"))
    if statusCode == nil then
        if type(executed) == "number" then
            statusCode = executed
        else
            statusCode = 2
        end
    end

    if fileSize(stdoutPath) > FALLBACK_MAX_OUTPUT or fileSize(stderrPath) > FALLBACK_MAX_OUTPUT then
        os.execute("rm -rf " .. shellQuote(tempDir))
        return {
            code = 2,
            stdout = "",
            stderr = "fallback output exceeded limit"
        }
    end

    local stdout = readFile(stdoutPath, FALLBACK_MAX_OUTPUT)
    local stderr = readFile(stderrPath, FALLBACK_MAX_OUTPUT)
    os.execute("rm -rf " .. shellQuote(tempDir))

    local timedOut = statusCode == 124 or statusCode == 137
    if timedOut then
        stderr = (stderr .. "\nfallback timeout"):gsub("^%s+", ""):gsub("%s+$", "")
        return { code = 2, stdout = stdout, stderr = stderr }
    end

    return {
        code = statusCode,
        stdout = stdout:gsub("^%s+", ""):gsub("%s+$", ""),
        stderr = stderr:gsub("^%s+", ""):gsub("%s+$", "")
    }
end

local function parseFallbackResult(method, username, execution)
    for _, text in ipairs({ execution.stdout, execution.stderr }) do
        if text and text ~= "" then
            local value = decode(text)
            if type(value) == "table" then
                return common.normalizeExtractorResult(value, method, username)
            end
        end
    end

    return common.normalizeExtractorResult({
        success = false,
        status = execution.code == 75 and "overloaded" or "technical_error",
        method = method,
        username = username,
        message = execution.stderr ~= "" and execution.stderr
            or ("fallback exited " .. tostring(execution.code))
    }, method, username)
end

local function playwrightPreflight()
    local executable = os.getenv("PLAYWRIGHT_CHROMIUM_EXECUTABLE")
    if executable and executable ~= "" then
        local result = os.execute("test -x " .. shellQuote(executable) .. " >/dev/null 2>&1")
        if result == true or result == 0 then
            return {
                ok = false,
                status = "dependency_missing",
                error = "Playwright Chromium is present, but no Playwright Lua binding is available"
            }
        end
        return {
            ok = false,
            status = "dependency_missing",
            error = "Playwright Chromium unavailable: executable is not accessible: " .. executable
        }
    end

    return {
        ok = false,
        status = "dependency_missing",
        error = "Playwright Chromium unavailable: no Playwright Lua binding is available"
    }
end

local function extractWithPlaywright(username, qualityPreference)
    local preflight = playwrightPreflight()
    return {
        success = false,
        method = "playwright",
        status = preflight.status,
        error = preflight.error
    }
end

local function tryStreamlink(username, quality)
    local scriptPath = scriptDir .. "/extraction-methods/extract-tiktok-streamlink.sh"
    local execution = runFallback(scriptPath, { username, quality, "--json" })
    return parseFallbackResult("streamlink", username, execution)
end

local function tryYtDlp(username, quality)
    local scriptPath = scriptDir .. "/extraction-methods/extract-tiktok-yt-dlp.sh"
    local formats = {
        original = "hls-origin/hls-pull/hls-uhd_60/hls-hd_60/hls-hd/hls-sd/hls-ld/flv-origin/flv-hd/flv-ld",
        ["1080p60"] = "hls-uhd_60/hls-hd_60/hls-hd/hls-sd/hls-ld/flv-hd/flv-ld",
        ["720p60"] = "hls-hd_60/hls-hd/hls-sd/hls-ld/flv-hd/flv-ld",
        ["720p"] = "hls-hd/hls-sd/hls-ld/flv-hd/flv-sd/flv-ld",
        ["540p"] = "hls-sd/hls-ld/flv-sd/flv-ld",
        ["360p"] = "hls-ld/flv-ld",
        auto = "hls-origin/hls-hd/hls-sd/hls-ld/hls-pull/flv-origin/flv-hd/flv-ld"
    }

    local execution = runFallback(scriptPath, { username, formats[quality], "--json" })
    return parseFallbackResult("yt-dlp", username, execution)
end

local function getStreamUrl(username, qualityPreference)
    local startedAt = timestamp()

    log("[1/3] Trying Playwright for @" .. username .. "...")
    local pwResult = extractWithPlaywright(username, qualityPreference)
    if pwResult.success then
        pwResult.timestamp = startedAt
        return pwResult
    end
    if pwResult.status == "restricted" or pwResult.status == "overloaded" then
        return pwResult
    end
    log("Playwright result: " .. tostring(pwResult.reason or pwResult.error or "failed"))

    log("[2/3] Trying streamlink for @" .. username .. " (quality: " .. qualityPreference .. ")...")
    local slResult = tryStreamlink(username, qualityPreference)
    if slResult.success then
        return slResult
    end
    if slResult.status == "restricted" or slResult.status == "overloaded" then
        return slResult
    end
    log("Streamlink result: " .. tostring(slResult.message or slResult.error or "failed"))

    log("[3/3] Trying yt-dlp for @" .. username .. "...")
    local ytResult = tryYtDlp(username, qualityPreference)
    if ytResult.success then
        return ytResult
    end
    if ytResult.status == "restricted" or ytResult.status == "overloaded" then
        return ytResult
    end
    log("yt-dlp result: " .. tostring(ytResult.message or ytResult.error or "failed"))

    local status = common.classifyFinalFailure({ pwResult, slResult, ytResult })
    return {
        success = false,
        status = status,
        username = username,
        message = "All extraction methods failed (Playwright, streamlink, yt-dlp).",
        playwrightReason = pwResult.reason or pwResult.error,
        streamlinkReason = slResult.message or slResult.error,
        ytdlpReason = ytResult.message or ytResult.error,
        timestamp = startedAt
    }
end

if #arg < 1 then
    io.stderr:write("Usage: lua tiktok-get-stream.lua <username> [quality: original|1080p60|720p60|720p|540p|360p|auto] [--json]\n")
    os.exit(1)
end

local cliUsername
local normalized, usernameOrError = pcall(common.normalizeUsername, arg[1])
if normalized then
    cliUsername = usernameOrError
else
    io.stderr:write(tostring(usernameOrError), "\n")
    os.exit(64)
end

common.enforceLoadLimit("playwright_streamlink_ytdlp")
if common.forcedOffline("playwright_streamlink_ytdlp", cliUsername) then
    os.exit(1)
end

local qualities = {
    original = true,
    ["1080p60"] = true,
    ["720p60"] = true,
    ["720p"] = true,
    ["540p"] = true,
    ["360p"] = true,
    auto = true
}

local cliQuality = "auto"
local cliJson = false
for index = 2, #arg do
    local argument = arg[index]
    if argument == "--json" then
        cliJson = true
    elseif argument:sub(1, 2) ~= "--" and cliQuality == "auto" then
        cliQuality = argument
    end
end

if not qualities[cliQuality] then
    io.stderr:write("Invalid quality; expected original, 1080p60, 720p60, 720p, 540p, 360p, or auto\n")
    os.exit(64)
end

local success, result = pcall(getStreamUrl, cliUsername, cliQuality)
if not success then
    io.stderr:write("Unhandled error: ", tostring(result), "\n")
    os.exit(2)
end

if cliJson then
    io.stdout:write(encode(result, true), "\n")
elseif result.success then
    io.stdout:write(tostring(result.url), "\n")
else
    io.stderr:write(tostring(result.message or ""), "\n")
end

os.exit(common.exitCodeForResult(result))
