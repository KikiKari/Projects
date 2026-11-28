#!/usr/bin/env lua
-- abstraction-provenance: {"artifact_sha256": "4ee4514bb2622a0a8aa1e91c13ef4d350055da9327b75859287b6066b4cc1782", "source_sha256": "b01e2f07edfb8ddf536da2b96f6dbfe6fbd2dc368e850cf39570a33b70b84102", "target_language": "lua"}
-- package_artifacts.py — portiert nach lua
-- Quelle: python, Projects@vercel/install-and-configure-vercel-w-98sxlo:plugin-source/scripts/package_artifacts.py
-- Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

local argparse = require "argparse"
local zip = require "zip"
local json = require "cjson"
local sha2 = require "sha2"
local lfs = require "lfs"
local posix = require "posix"

-- Helper functions
local function split_path(path)
    local parts = {}
    for part in string.gmatch(path, "[^/]+") do
        table.insert(parts, part)
    end
    return parts
end

local function file_exists(name)
    local f = io.open(name, "r")
    if f ~= nil then
        io.close(f)
        return true
    else
        return false
    end
end

local function dir_exists(name)
    return lfs.attributes(name, "mode") == "directory"
end

local function read_file(name)
    local file = io.open(name, "rb")
    local content = file:read("*a")
    file:close()
    return content
end

local function write_file(name, content)
    local file = io.open(name, "wb")
    file:write(content)
    file:close()
end

local function copy_file(src, dst)
    local src_file = io.open(src, "rb")
    local dst_file = io.open(dst, "wb")
    local content = src_file:read("*a")
    dst_file:write(content)
    src_file:close()
    dst_file:close()
end

local function mkdir_p(path)
    local dirs = split_path(path)
    local current = ""
    for i, dir in ipairs(dirs) do
        current = current .. "/" .. dir
        if not dir_exists(current) then
            lfs.mkdir(current)
        end
    end
end

local function rmdir_all(path)
    for file in lfs.dir(path) do
        if file ~= "." and file ~= ".." then
            local filepath = path .. "/" .. file
            local attr = lfs.attributes(filepath)
            if attr.mode == "directory" then
                rmdir_all(filepath)
            else
                os.remove(filepath)
            end
        end
    end
    lfs.rmdir(path)
end

local function copytree(src, dst)
    mkdir_p(dst)
    for file in lfs.dir(src) do
        if file ~= "." and file ~= ".." then
            local srcpath = src .. "/" .. file
            local dstpath = dst .. "/" .. file
            local attr = lfs.attributes(srcpath)
            if attr.mode == "directory" then
                copytree(srcpath, dstpath)
            else
                copy_file(srcpath, dstpath)
            end
        end
    end
end

local function resolve_path(path)
    local resolved = posix.realpath(path)
    if resolved then
        return resolved
    else
        return path
    end
end

local function basename(path)
    local parts = split_path(path)
    return parts[#parts] or ""
end

local function dirname(path)
    local parts = split_path(path)
    table.remove(parts)
    return table.concat(parts, "/")
end

local function join_paths(...)
    local paths = {...}
    local result = ""
    for i, path in ipairs(paths) do
        if i == 1 then
            result = path
        else
            result = result .. "/" .. path
        end
    end
    return result
end

local function is_excluded(path_parts, excluded_parts)
    for _, part in ipairs(path_parts) do
        if excluded_parts[part] then
            return true
        end
    end
    return false
end

local function get_file_extension(filename)
    local match = string.match(filename, "%.([^%.]*)$")
    return match and ("." .. match) or ""
end

local function add_tree(archive, source, prefix)
    local function walk(current_path, relative_prefix)
        for file in lfs.dir(current_path) do
            if file ~= "." and file ~= ".." then
                local filepath = current_path .. "/" .. file
                local attr = lfs.attributes(filepath)
                local rel_path = relative_prefix .. "/" .. file
                if prefix and prefix ~= "" then
                    rel_path = prefix .. "/" .. rel_path
                end

                if attr.mode == "directory" then
                    if not is_excluded(split_path(rel_path), EXCLUDED_PARTS) then
                        walk(filepath, rel_path)
                    end
                elseif attr.mode == "file" then
                    local path_parts = split_path(rel_path)
                    if not is_excluded(path_parts, EXCLUDED_PARTS) then
                        local ext = get_file_extension(file)
                        if ext ~= ".pyc" and ext ~= ".aar" then
                            local content = read_file(filepath)
                            local entry_name = rel_path:gsub("^/", "")
                            archive:add(entry_name, content)
                        end
                    end
                end
            end
        end
    end

    walk(source, "")
end

-- Constants
local SCRIPT_PATH = arg[0]:gsub("\\", "/")
local ROOT = dirname(dirname(resolve_path(SCRIPT_PATH)))
local PROJECT_ROOT = dirname(ROOT)
local EXCLUDED_PARTS = {
    ["__pycache__"] = true,
    [".gradle"] = true,
    [".kotlin"] = true,
    [".cxx"] = true,
    ["build"] = true,
    ["DerivedData"] = true,
    ["xcuserdata"] = true,
    ["Pods"] = true
}

-- Argument parsing
local parser = argparse("package_artifacts", "Package TikTok LIVE Companion artifacts.")
parser:option("--output-dir", "Output directory"):count(1):required(true)
parser:option("--android-apk", "Optional verified mockDebug or shazamDebug APK"):count(1)
parser:option("--android-source", "Verified Android source root"):default(join_paths(PROJECT_ROOT, "mobile", "android")):count(1)
parser:option("--ios-source", "Verified iOS source root"):default(join_paths(PROJECT_ROOT, "mobile", "ios")):count(1)
parser:option("--native-shared-source", "Shared native audio source root"):default(join_paths(PROJECT_ROOT, "mobile", "shared")):count(1)

local args = parser:parse()

-- Create output directory
mkdir_p(args.output_dir)
local output_dir = resolve_path(args.output_dir)

-- Read manifest and get version
local manifest_path = join_paths(ROOT, "browser-extension", "manifest.json")
local manifest_content = read_file(manifest_path)
local manifest = json.decode(manifest_content)
local version = manifest.version

-- Define output files
local extension_zip = join_paths(output_dir, "tiktok-live-companion-extension-" .. version .. ".zip")
local plugin_zip = join_paths(output_dir, "tiktok-live-companion-plugin-" .. version .. ".zip")
local service_zip = join_paths(output_dir, "tiktok-live-companion-service-" .. version .. ".zip")
local ios_source_zip = join_paths(output_dir, "tiktok-live-companion-ios-" .. version .. "-source.zip")
local android_source_zip = join_paths(output_dir, "tiktok-live-companion-android-" .. version .. "-source.zip")
local android_apk = join_paths(output_dir, "tiktok-live-companion-android-" .. version .. ".apk")
local extension_dir = join_paths(output_dir, "tiktok-live-companion-extension-" .. version)
local checksum_file = join_paths(output_dir, "tiktok-live-companion-" .. version .. "-SHA256.txt")

-- Resolve paths
local resolved_extension_dir = resolve_path(extension_dir)
if dirname(resolved_extension_dir) ~= output_dir then
    error("Refusing to package outside the requested output directory")
end

-- Clean up previous extension directory
if dir_exists(extension_dir) then
    rmdir_all(extension_dir)
end

-- Copy browser-extension and companion-service
copytree(join_paths(ROOT, "browser-extension"), extension_dir)
copytree(join_paths(ROOT, "companion-service"), join_paths(extension_dir, "companion-service"))

-- Write Windows batch file
local batch_content = [[@echo off
call "%~dp0companion-service\Sprachdienst-reparieren.cmd"
]]
write_file(join_paths(extension_dir, "Sprachdienst-reparieren.cmd"), batch_content)

-- Write package.json
local package_json = {
    name = "tiktok-live-companion-extension-package",
    private = true,
    version = version,
    scripts = {
        setup = "npm --prefix companion-service run setup --",
        start = "npm --prefix companion-service start",
        test = "npm --prefix companion-service test"
    }
}
write_file(join_paths(extension_dir, "package.json"), json.encode(package_json))

-- Create extension zip
do
    local archive = zip.open(extension_zip, "w")
    add_tree(archive, extension_dir)
    archive:close()
end

-- Create plugin zip
do
    local archive = zip.open(plugin_zip, "w")
    add_tree(archive, ROOT, "tiktok-live-companion")
    archive:close()
end

-- Create service zip
do
    local archive = zip.open(service_zip, "w")
    add_tree(archive, join_paths(ROOT, "companion-service"))
    archive:close()
end

-- Resolve source paths
local ios_source = resolve_path(args.ios_source)
local android_source = resolve_path(args.android_source)
if not dir_exists(ios_source) or not dir_exists(android_source) then
    error("--ios-source and --android-source must point to existing source directories")
end

local native_shared = resolve_path(args.native_shared_source)
if not file_exists(join_paths(native_shared, "native", "tlc_peak_limiter.h")) then
    error("Shared native limiter source is required for both mobile source packages")
end

-- Create iOS source zip
do
    local archive = zip.open(ios_source_zip, "w")
    add_tree(archive, ios_source, "TikTokLiveCompanion-iOS")
    add_tree(archive, native_shared, "shared")
    archive:close()
end

-- Create Android source zip
do
    local archive = zip.open(android_source_zip, "w")
    add_tree(archive, android_source, "TikTokLiveCompanion-Android")
    add_tree(archive, native_shared, "shared")
    archive:close()
end

-- Handle Android APK
if args.android_apk then
    local source_apk = resolve_path(args.android_apk)
    if not file_exists(source_apk) or get_file_extension(source_apk):lower() ~= ".apk" then
        error("--android-apk must point to an existing APK")
    end
    if source_apk ~= resolve_path(android_apk) then
        copy_file(source_apk, android_apk)
    end
end

-- Calculate checksums
local artifacts = {
    extension_zip,
    plugin_zip,
    service_zip,
    ios_source_zip,
    android_source_zip
}
if file_exists(android_apk) then
    table.insert(artifacts, android_apk)
end

local checksums = {}
for _, artifact in ipairs(artifacts) do
    local content = read_file(artifact)
    local digest = sha2.sha256(content)
    table.insert(checksums, digest .. "  " .. basename(artifact))
end
write_file(checksum_file, table.concat(checksums, "\n") .. "\n")

-- Output results as JSON
local result = {
    extension_dir = resolved_extension_dir,
    extension_zip = resolve_path(extension_zip),
    plugin_zip = resolve_path(plugin_zip),
    service_zip = resolve_path(service_zip),
    ios_source_zip = resolve_path(ios_source_zip),
    android_source_zip = resolve_path(android_source_zip),
    android_apk = file_exists(android_apk) and resolve_path(android_apk) or json.null,
    checksum_file = resolve_path(checksum_file),
    version = version
}
print(json.encode(result))
