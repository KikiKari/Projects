#!/usr/bin/env lua
-- abstraction-provenance: {"artifact_sha256": "5365d5871cd562d5dc73aa329bb8455e2672e2b32c303f5c508299a3ddf938bf", "source_sha256": "6b261a50fe632846e59e96b1c3e1f6787ffd534f7204d14bd7df8784873ac691", "target_language": "lua"}
-- test_package_skill.py — portiert nach lua
-- Quelle: python, OpenClaw@gateway1:skills/skill-creator/scripts/test_package_skill.py
-- auch in: OpenClaw@gateway2:skills/skill-creator/scripts/test_package_skill.py
-- Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

--[[
Regression tests for skill packaging security behavior.
]]

local package_skill_module = require("package_skill")
local package_skill = package_skill_module.package_skill
local _is_within = package_skill_module._is_within

local lfs = require("lfs")
local zip = require("zip")

-- Mock quick_validate module
package.loaded.quick_validate = {
    validate_skill = function(_path)
        return true, "Skill is valid!"
    end
}

-- Helper functions for file operations
local function mkdir_p(path)
    local dirs = {}
    local current = ""
    for dir in string.gmatch(path, "[^/]+") do
        current = current .. dir .. "/"
        table.insert(dirs, current)
    end
    for _, dir in ipairs(dirs) do
        lfs.mkdir(dir)
    end
end

local function write_file(path, content)
    local file = io.open(path, "w")
    if file then
        file:write(content)
        file:close()
    end
end

local function read_file(path)
    local file = io.open(path, "r")
    if file then
        local content = file:read("*all")
        file:close()
        return content
    end
    return nil
end

local function rmdir_r(path)
    if lfs.attributes(path, "mode") == "directory" then
        for file in lfs.dir(path) do
            if file ~= "." and file ~= ".." then
                local filepath = path .. "/" .. file
                if lfs.attributes(filepath, "mode") == "directory" then
                    rmdir_r(filepath)
                else
                    os.remove(filepath)
                end
            end
        end
        lfs.rmdir(path)
    else
        os.remove(path)
    end
end

local function symlink_supported()
    -- Check if symlinks are supported (platform-dependent)
    local status, err = os.execute("ln -s . .test_link >/dev/null 2>&1 && rm -f .test_link")
    return status == 0 or status == true
end

local function create_symlink(target, link_name, is_dir)
    if is_dir then
        return os.execute("ln -sf " .. target .. " " .. link_name .. " >/dev/null 2>&1")
    else
        return os.execute("ln -sf " .. target .. " " .. link_name .. " >/dev/null 2>&1")
    end
end

-- Test framework implementation
local TestCase = {}
TestCase.__index = TestCase

function TestCase:new()
    local instance = {
        temp_dir = nil
    }
    setmetatable(instance, TestCase)
    return instance
end

function TestCase:setUp()
    self.temp_dir = os.tmpname() .. "_test_skill"
    lfs.mkdir(self.temp_dir)
end

function TestCase:tearDown()
    if self.temp_dir and lfs.attributes(self.temp_dir, "mode") == "directory" then
        rmdir_r(self.temp_dir)
    end
end

function TestCase:create_skill(name)
    name = name or "test-skill"
    local skill_dir = self.temp_dir .. "/" .. name
    mkdir_p(skill_dir)
    write_file(skill_dir .. "/SKILL.md", "---\nname: test-skill\ndescription: test\n---\n")
    write_file(skill_dir .. "/script.py", "print('ok')\n")
    return skill_dir
end

function TestCase:assertTrue(condition, message)
    if not condition then
        error(message or "Assertion failed")
    end
end

function TestCase:assertIsNotNull(value, message)
    if value == nil then
        error(message or "Expected not nil")
    end
end

function TestCase:assertNil(value, message)
    if value ~= nil then
        error(message or "Expected nil")
    end
end

function TestCase:assertIn(item, list, message)
    for _, v in pairs(list) do
        if v == item then
            return
        end
    end
    error(message or "Item not found in list")
end

function TestCase:assertNotIn(item, list, message)
    for _, v in pairs(list) do
        if v == item then
            error(message or "Item should not be in list")
        end
    end
end

-- Test methods
function TestCase:test_packages_normal_files()
    local skill_dir = self:create_skill("normal-skill")
    local out_dir = self.temp_dir .. "/out"
    lfs.mkdir(out_dir)

    local result = package_skill(skill_dir, out_dir)

    self:assertIsNotNull(result)
    local skill_file = out_dir .. "/normal-skill.skill"
    self:assertTrue(lfs.attributes(skill_file, "mode") == "file")
    
    local archive = zip.open(skill_file)
    local names = {}
    for file in archive:files() do
        names[file.filename] = true
    end
    archive:close()
    
    self:assertTrue(names["normal-skill/SKILL.md"] ~= nil)
    self:assertTrue(names["normal-skill/script.py"] ~= nil)
end

function TestCase:test_skips_symlink_to_external_file()
    local skill_dir = self:create_skill("symlink-file-skill")
    local outside = self.temp_dir .. "/outside-secret.txt"
    write_file(outside, "super-secret\n")
    local link = skill_dir .. "/loot.txt"
    local out_dir = self.temp_dir .. "/out"
    lfs.mkdir(out_dir)

    if not symlink_supported() then
        print("Skipping symlink test - not supported on this platform")
        return
    end

    local success = create_symlink(outside, link, false)
    if not success then
        print("Skipping symlink test - could not create symlink")
        return
    end

    local result = package_skill(skill_dir, out_dir)
    self:assertIsNotNull(result)
    local skill_file = out_dir .. "/symlink-file-skill.skill"
    self:assertTrue(lfs.attributes(skill_file, "mode") == "file")
    
    local archive = zip.open(skill_file)
    local names = {}
    for file in archive:files() do
        names[file.filename] = true
    end
    archive:close()
    
    self:assertTrue(names["symlink-file-skill/SKILL.md"] ~= nil)
    self:assertTrue(names["symlink-file-skill/script.py"] ~= nil)
    self:assertTrue(names["symlink-file-skill/loot.txt"] == nil)
end

function TestCase:test_skips_symlink_directory()
    local skill_dir = self:create_skill("symlink-dir-skill")
    local outside_dir = self.temp_dir .. "/outside"
    lfs.mkdir(outside_dir)
    write_file(outside_dir .. "/secret.txt", "secret\n")
    local link = skill_dir .. "/docs"
    local out_dir = self.temp_dir .. "/out"
    lfs.mkdir(out_dir)

    if not symlink_supported() then
        print("Skipping symlink directory test - not supported on this platform")
        return
    end

    local success = create_symlink(outside_dir, link, true)
    if not success then
        print("Skipping symlink directory test - could not create symlink")
        return
    end

    local result = package_skill(skill_dir, out_dir)
    self:assertIsNotNull(result)
    local skill_file = out_dir .. "/symlink-dir-skill.skill"
    
    local archive = zip.open(skill_file)
    local names = {}
    for file in archive:files() do
        names[file.filename] = true
    end
    archive:close()
    
    self:assertTrue(names["symlink-dir-skill/SKILL.md"] ~= nil)
    self:assertTrue(names["symlink-dir-skill/script.py"] ~= nil)
    self:assertTrue(names["symlink-dir-skill/docs/secret.txt"] == nil)
end

function TestCase:test_rejects_resolved_path_outside_skill_root()
    local skill_dir = self:create_skill("escape-skill")
    local out_dir = self.temp_dir .. "/out"
    lfs.mkdir(out_dir)

    -- Store original function
    local original_within = _is_within

    -- Create a mock version of _is_within
    local function fake_is_within(path_obj, root)
        if string.match(path_obj, "script%.py$") then
            return false
        end
        return original_within(path_obj, root)
    end

    -- Temporarily replace the function
    package_skill_module._is_within = fake_is_within

    local result = package_skill(skill_dir, out_dir)

    -- Restore original function
    package_skill_module._is_within = original_within

    self:assertNil(result)
end

function TestCase:test_allows_nested_regular_files()
    local skill_dir = self:create_skill("nested-skill")
    local nested = skill_dir .. "/lib/helpers"
    mkdir_p(nested)
    write_file(nested .. "/util.py", "def run():\n    return 1\n")
    local out_dir = self.temp_dir .. "/out"
    lfs.mkdir(out_dir)

    local result = package_skill(skill_dir, out_dir)

    self:assertIsNotNull(result)
    local skill_file = out_dir .. "/nested-skill.skill"
    
    local archive = zip.open(skill_file)
    local names = {}
    for file in archive:files() do
        names[file.filename] = true
    end
    archive:close()
    
    self:assertTrue(names["nested-skill/lib/helpers/util.py"] ~= nil)
end

function TestCase:test_skips_output_archive_when_output_dir_is_skill_dir()
    local skill_dir = self:create_skill("self-output-skill")

    local result = package_skill(skill_dir, skill_dir)

    self:assertIsNotNull(result)
    local skill_file = skill_dir .. "/self-output-skill.skill"
    self:assertTrue(lfs.attributes(skill_file, "mode") == "file")
    
    local archive = zip.open(skill_file)
    local names = {}
    for file in archive:files() do
        names[file.filename] = true
    end
    archive:close()
    
    self:assertTrue(names["self-output-skill/SKILL.md"] ~= nil)
    self:assertTrue(names["self-output-skill/script.py"] ~= nil)
    self:assertTrue(names["self-output-skill/self-output-skill.skill"] == nil)
end

-- Run tests
local function run_tests()
    local test_instance = TestCase:new()
    
    local tests = {
        "test_packages_normal_files",
        "test_skips_symlink_to_external_file",
        "test_skips_symlink_directory",
        "test_rejects_resolved_path_outside_skill_root",
        "test_allows_nested_regular_files",
        "test_skips_output_archive_when_output_dir_is_skill_dir"
    }
    
    for _, test_name in ipairs(tests) do
        print("Running " .. test_name .. "...")
        test_instance:setUp()
        local status, err = pcall(function() 
            test_instance[test_name](test_instance) 
        end)
        test_instance:tearDown()
        
        if not status then
            print("FAILED: " .. test_name .. " - " .. tostring(err))
        else
            print("PASSED: " .. test_name)
        end
    end
end

run_tests()
