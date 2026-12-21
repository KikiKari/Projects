#!/usr/bin/env lua
-- abstraction-provenance: {"artifact_sha256": "d67b064086521f4b8d5d62bbc6213056d4ef68a4cd104e275d03e3f38348a6e5", "source_sha256": "0fed9a52fe39dad803724e2ee35889a4c7781dcd93492784564d895c974ee47b", "target_language": "lua"}
-- verify-downloads.py — portiert nach lua
-- Quelle: python, Projects@TikTok-Live-Companion:site/scripts/verify-downloads.py
-- auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:site/scripts/verify-downloads.py
-- Erzeugt: 2026-12-21 durch ABSTRACTIONS_MANAGER.py

local function shell_quote(value)
    return "'" .. tostring(value):gsub("'", "'\\''") .. "'"
end

local function read_file(path)
    local file, err = io.open(path, "rb")
    if not file then
        error(err, 0)
    end
    local contents = file:read("*a")
    file:close()
    return contents
end

local function write_file(path, contents)
    local file, err = io.open(path, "wb")
    if not file then
        error(err, 0)
    end
    file:write(contents)
    file:close()
end

local function command_succeeded(...)
    local ok, reason, code = ...
    if type(ok) == "number" then
        return ok == 0
    end
    return ok == true and (reason == nil or reason == "exit") and (code == nil or code == 0)
end

local function run_command(command)
    local ok, reason, code = os.execute(command)
    if not command_succeeded(ok, reason, code) then
        error("Command failed: " .. command, 0)
    end
end

local function temporary_path()
    local path = os.tmpname()
    os.remove(path)
    return path
end

local function json_quote(value)
    local output = {'"'}
    for i = 1, #value do
        local byte = value:byte(i)
        if byte == 34 then
            output[#output + 1] = '\\"'
        elseif byte == 92 then
            output[#output + 1] = '\\\\'
        elseif byte == 8 then
            output[#output + 1] = '\\b'
        elseif byte == 9 then
            output[#output + 1] = '\\t'
        elseif byte == 10 then
            output[#output + 1] = '\\n'
        elseif byte == 12 then
            output[#output + 1] = '\\f'
        elseif byte == 13 then
            output[#output + 1] = '\\r'
        elseif byte < 32 then
            output[#output + 1] = string.format("\\u%04x", byte)
        else
            output[#output + 1] = string.char(byte)
        end
    end
    output[#output + 1] = '"'
    return table.concat(output)
end

local function render_results(results, indent)
    local lines = {"["}
    for i, result in ipairs(results) do
        lines[#lines + 1] = indent .. "  {"
        lines[#lines + 1] = indent .. '    "name": ' .. json_quote(result.name) .. ","
        lines[#lines + 1] = indent .. '    "sha256": ' .. json_quote(result.sha256) .. ","
        lines[#lines + 1] = indent .. '    "bytes": ' .. tostring(result.bytes) .. ","
        lines[#lines + 1] = indent .. '    "verified": true'
        lines[#lines + 1] = indent .. "  }" .. (i < #results and "," or "")
    end
    lines[#lines + 1] = indent .. "]"
    return table.concat(lines, "\n")
end

local function parse_arguments()
    local base_url
    local report

    local i = 1
    while i <= #arg do
        local argument = arg[i]
        if argument == "--base-url" or argument == "--report" then
            if i == #arg then
                error("argument " .. argument .. ": expected one argument", 0)
            end
            i = i + 1
            if argument == "--base-url" then
                base_url = arg[i]
            else
                report = arg[i]
            end
        elseif argument:match("^%-%-base%-url=") then
            base_url = argument:sub(12)
        elseif argument:match("^%-%-report=") then
            report = argument:sub(10)
        else
            error("unrecognized argument: " .. argument, 0)
        end
        i = i + 1
    end

    if not base_url then
        error("the following arguments are required: --base-url", 0)
    end
    if not report then
        error("the following arguments are required: --report", 0)
    end
    return base_url, report
end

local function get_root()
    local script_path = arg[0]
    local script_dir = script_path:match("^(.*)/[^/]*$") or "."
    local output = temporary_path()
    run_command("cd " .. shell_quote(script_dir .. "/../..") ..
        " && pwd -P > " .. shell_quote(output))
    local root = read_file(output):gsub("%s+$", "")
    os.remove(output)
    return root
end

local function sha256(path, output_path)
    run_command("sha256sum < " .. shell_quote(path) .. " > " .. shell_quote(output_path))
    local output = read_file(output_path)
    local hash = output:match("^([0-9a-fA-F]+)")
    if not hash then
        error("Could not calculate SHA-256 for " .. path, 0)
    end
    return hash:lower()
end

local function run()
    local base_url, report = parse_arguments()
    local root = get_root()
    local checksum_path = root .. "/public/downloads/tiktok-live-companion-0.8.2-SHA256.txt"
    local checksum_contents = read_file(checksum_path)
    local results = {}
    local download_path = temporary_path()
    local command_output_path = temporary_path()
    local archive_entry_path = temporary_path()
    local checksum_lines = (checksum_contents .. "\n"):gmatch("(.-)\n")

    base_url = base_url:gsub("/+$", "")

    for line in checksum_lines do
        if line ~= "" then
            local separator = line:find("  ", 1, true)
            if not separator then
                error("Invalid checksum line: " .. line, 0)
            end
            local expected = line:sub(1, separator - 1)
            local name = line:sub(separator + 2)
            local url = base_url .. "/downloads/" .. name

            run_command("curl --fail --silent --show-error --location --max-time 30 --output " ..
                shell_quote(download_path) .. " " .. shell_quote(url))

            local data = read_file(download_path)
            local actual = sha256(download_path, command_output_path)
            local committed = read_file(root .. "/public/downloads/" .. name)
            if actual ~= expected or data ~= committed then
                error("HTTP artifact mismatch: " .. name, 0)
            end

            local zip_status = os.execute("unzip -tqq " .. shell_quote(download_path))
            if not command_succeeded(zip_status) then
                error("Corrupt archive: " .. name, 0)
            end

            if name:find("-extension-", 1, true) then
                run_command("unzip -p " .. shell_quote(download_path) ..
                    " manifest.json > " .. shell_quote(archive_entry_path))
                local manifest = read_file(archive_entry_path)
                local version = manifest:match('"version"%s*:%s*"([^"]*)"')
                if version ~= "0.8.2" then
                    error("Wrong extension version", 0)
                end

                local sources = {"background.js", "content.js", "sidepanel.js", "sidepanel.html"}
                for _, source in ipairs(sources) do
                    run_command("unzip -p " .. shell_quote(download_path) .. " " ..
                        shell_quote(source) .. " > " .. shell_quote(archive_entry_path))
                    local archived_source = read_file(archive_entry_path)
                    local original_source = read_file(root ..
                        "/../plugin-source/browser-extension/" .. source)
                    if archived_source ~= original_source then
                        error("Extension source mismatch: " .. source, 0)
                    end
                end
            end

            results[#results + 1] = {
                name = name,
                sha256 = actual,
                bytes = #data,
                verified = true
            }
        end
    end

    local artifacts_json = render_results(results, "  ")
    local report_json = '{\n  "base_url": ' .. json_quote(base_url) ..
        ',\n  "artifacts": ' .. artifacts_json .. '\n}'
    write_file(report, report_json)

    print(render_results(results, ""))
    os.remove(download_path)
    os.remove(command_output_path)
    os.remove(archive_entry_path)
end

local ok, err = pcall(run)
if not ok then
    io.stderr:write(tostring(err), "\n")
    os.exit(1)
end
