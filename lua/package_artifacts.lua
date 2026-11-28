#!/usr/bin/env lua
-- abstraction-provenance: {"artifact_sha256": "639d03e3079ef4239e58fce381dd15bfc63ae649fda109c697cebc88799ab718", "source_sha256": "77cc8fde29a4ad93f3c7c8d4466355db433ebed63eb31238663e5f9318d6debd", "target_language": "lua"}
-- package_artifacts.py — portiert nach lua
-- Quelle: python, Projects@TikTok-Live-Companion:plugin-source/scripts/package_artifacts.py
-- auch in: Projects@TikTok-Live-Companion-Android:plugin-source/scripts/package_artifacts.py
-- auch in: Projects@TikTok-Live-Companion-iOS:plugin-source/scripts/package_artifacts.py
-- auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:plugin-source/scripts/package_artifacts.py
-- Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

local argparse = require "argparse"
local json = require "cjson"
local zip = require "luazip"
local fs = require "lfs"
local sha2 = require "sha2"

-- Helper functions
local function resolve_path(path)
    return path:gsub("/+", "/"):gsub("^~", os.getenv("HOME"))
end

local function mkdir_p(path)
    local dirs = {}
    for dir in path:gmatch("([^/]+)") do
        table.insert(dirs, dir)
    end
    local current = ""
    for i, dir in ipairs(dirs) do
        current = current .. "/" .. dir
        if fs.attributes(current, "mode") ~= "directory" then
            fs.mkdir(current)
        end
    end
end

local function copy_file(src, dst)
    local src_file = io.open(src, "rb")
    local dst_file = io.open(dst, "wb")
    if not src_file or not dst_file then
        error("Failed to copy file: " .. src .. " -> " .. dst)
    end
    local content = src_file:read("*a")
    dst_file:write(content)
    src_file:close()
    dst_file:close()
end

local function read_file(path)
    local file = io.open(path, "r")
    if not file then
        error("Failed to read file: " .. path)
    end
    local content = file:read("*a")
    file:close()
    return content
end

local function write_file(path, content)
    local file = io.open(path, "w")
    if not file then
        error("Failed to write file: " .. path)
    end
    file:write(content)
    file:close()
end

local function remove_dir(path)
    for file in fs.dir(path) do
        if file ~= "." and file ~= ".." then
            local filepath = path .. "/" .. file
            local mode = fs.attributes(filepath, "mode")
            if mode == "directory" then
                remove_dir(filepath)
            else
                os.remove(filepath)
            end
        end
    end
    fs.rmdir(path)
end

local function copy_dir(src, dst)
    mkdir_p(dst)
    for file in fs.dir(src) do
        if file ~= "." and file ~= ".." then
            local srcpath = src .. "/" .. file
            local dstpath = dst .. "/" .. file
            local mode = fs.attributes(srcpath, "mode")
            if mode == "directory" then
                copy_dir(srcpath, dstpath)
            else
                copy_file(srcpath, dstpath)
            end
        end
    end
end

local function is_excluded(parts)
    local excluded_parts = {
        ["__pycache__"] = true,
        [".gradle"] = true,
        [".kotlin"] = true,
        [".cxx"] = true,
        ["build"] = true,
        ["DerivedData"] = true,
        ["xcuserdata"] = true,
        ["Pods"] = true
    }
    for _, part in ipairs(parts) do
        if excluded_parts[part] then
            return true
        end
    end
    return false
end

local function get_file_parts(path)
    local parts = {}
    for part in path:gmatch("[^/]+") do
        table.insert(parts, part)
    end
    return parts
end

local function add_tree(archive, source, prefix)
    local function walk(current, rel_path)
        for file in fs.dir(current) do
            if file ~= "." and file ~= ".." then
                local filepath = current .. "/" .. file
                local mode = fs.attributes(filepath, "mode")
                local full_rel_path = rel_path .. (rel_path ~= "" and "/" or "") .. file
                if mode == "directory" then
                    local parts = get_file_parts(full_rel_path)
                    if not is_excluded(parts) then
                        walk(filepath, full_rel_path)
                    end
                else
                    local parts = get_file_parts(full_rel_path)
                    if not is_excluded(parts) and not file:match("%.pyc$") and not file:match("%.aar$") then
                        local archive_path = prefix .. (prefix ~= "" and "/" or "") .. full_rel_path
                        local content = read_file(filepath)
                        archive:addfile(archive_path, content)
                    end
                end
            end
        end
    end
    walk(source, "")
end

-- Main script
local parser = argparse()
parser:description("Package TikTok LIVE Companion artifacts.")
parser:option("--output-dir", "Output directory"):args(1):required(true)
parser:option("--android-apk", "Optional verified mockDebug or shazamDebug APK"):args(1)
parser:option("--android-source", "Verified Android source root"):args(1):default("../mobile/android")
parser:option("--ios-source", "Verified iOS source root"):args(1):default("../mobile/ios")
parser:option("--native-shared-source", "Shared native audio source root"):args(1):default("../mobile/shared")

local args = parser:parse()

mkdir_p(args.output_dir)

local manifest_content = read_file("../browser-extension/manifest.json")
local manifest = json.decode(manifest_content)
local version = manifest.version

local extension_zip = args.output_dir .. "/tiktok-live-companion-extension-" .. version .. ".zip"
local plugin_zip = args.output_dir .. "/tiktok-live-companion-plugin-" .. version .. ".zip"
local service_zip = args.output_dir .. "/tiktok-live-companion-service-" .. version .. ".zip"
local ios_source_zip = args.output_dir .. "/tiktok-live-companion-ios-" .. version .. "-source.zip"
local android_source_zip = args.output_dir .. "/tiktok-live-companion-android-" .. version .. "-source.zip"
local android_apk = args.output_dir .. "/tiktok-live-companion-android-" .. version .. ".apk"
local extension_dir = args.output_dir .. "/tiktok-live-companion-extension-" .. version
local checksum_file = args.output_dir .. "/tiktok-live-companion-" .. version .. "-SHA256.txt"

if fs.attributes(extension_dir, "mode") == "directory" then
    remove_dir(extension_dir)
end

copy_dir("../browser-extension", extension_dir)
copy_dir("../companion-service", extension_dir .. "/companion-service")

write_file(extension_dir .. "/Sprachdienst-reparieren.cmd", '@echo off\r\ncall "%~dp0companion-service\\Sprachdienst-reparieren.cmd"\r\n')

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
write_file(extension_dir .. "/package.json", json.encode(package_json))

-- Create ZIP archives
local function create_zip(zip_path, func)
    local archive = zip.open(zip_path, "w")
    func(archive)
    archive:close()
end

create_zip(extension_zip, function(archive)
    add_tree(archive, extension_dir)
end)

create_zip(plugin_zip, function(archive)
    add_tree(archive, "..", "tiktok-live-companion")
end)

create_zip(service_zip, function(archive)
    add_tree(archive, "../companion-service")
end)

local ios_source = resolve_path(args.ios_source)
local android_source = resolve_path(args.android_source)
if fs.attributes(ios_source, "mode") ~= "directory" or fs.attributes(android_source, "mode") ~= "directory" then
    error("--ios-source and --android-source must point to existing source directories")
end

local native_shared = resolve_path(args.native_shared_source)
if fs.attributes(native_shared .. "/native/tlc_peak_limiter.h", "mode") ~= "file" then
    error("Shared native limiter source is required for both mobile source packages")
end

create_zip(ios_source_zip, function(archive)
    add_tree(archive, ios_source, "TikTokLiveCompanion-iOS")
    add_tree(archive, native_shared, "shared")
end)

create_zip(android_source_zip, function(archive)
    add_tree(archive, android_source, "TikTokLiveCompanion-Android")
    add_tree(archive, native_shared, "shared")
end)

if args.android_apk then
    local source_apk = resolve_path(args.android_apk)
    if fs.attributes(source_apk, "mode") ~= "file" or not source_apk:match("%.apk$") then
        error("--android-apk must point to an existing APK")
    end
    if source_apk ~= android_apk then
        copy_file(source_apk, android_apk)
    end
end

local artifacts = {extension_zip, plugin_zip, service_zip, ios_source_zip, android_source_zip}
if fs.attributes(android_apk, "mode") == "file" then
    table.insert(artifacts, android_apk)
end

local checksums = {}
for _, artifact in ipairs(artifacts) do
    local content = read_file(artifact)
    local digest = sha2.sha256(content)
    table.insert(checksums, digest .. "  " .. artifact:match("[^/]+$"))
end

write_file(checksum_file, table.concat(checksums, "\n") .. "\n")

local result = {
    extension_dir = extension_dir,
    extension_zip = extension_zip,
    plugin_zip = plugin_zip,
    service_zip = service_zip,
    ios_source_zip = ios_source_zip,
    android_source_zip = android_source_zip,
    android_apk = fs.attributes(android_apk, "mode") == "file" and android_apk or nil,
    checksum_file = checksum_file,
    version = version
}

print(json.encode(result))
