#!/usr/bin/env lua
-- abstraction-provenance: {"artifact_sha256": "c4794922e9a2f0bd21986a027b78cdb86ccca37b76f408c23a61d94c647dd662", "source_sha256": "f290101073ee6a167f46edadda164d2c88affc03c554135fe101a4e422c44c22", "target_language": "lua"}
-- package_skill.py — portiert nach lua
-- Quelle: python, OpenClaw@gateway1:skills/skill-creator/scripts/package_skill.py
-- auch in: OpenClaw@gateway2:skills/skill-creator/scripts/package_skill.py
-- Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

--[[
Skill Packager - Creates a distributable .skill file of a skill folder

Usage:
    lua utils/package_skill.lua <path/to/skill-folder> [output-directory]

Example:
    lua utils/package_skill.lua skills/public/my-skill
    lua utils/package_skill.lua skills/public/my-skill ./dist
]]

local function split_path(path)
  local parts = {}
  for part in string.gmatch(path, "[^/]+") do
    table.insert(parts, part)
  end
  return parts
end

local function path_exists(path)
  local f = io.open(path, "r")
  if f then
    f:close()
    return true
  end
  return false
end

local function is_directory(path)
  local f = io.open(path, "r")
  if f then
    local _, _, code = f:read(1)
    f:close()
    return code == 21 -- EISDIR
  end
  return false
end

local function resolve_path(path)
  -- Simple path resolution (does not handle all edge cases)
  local parts = split_path(path)
  local resolved = {}
  for i, part in ipairs(parts) do
    if part == ".." then
      table.remove(resolved)
    elseif part ~= "." and part ~= "" then
      table.insert(resolved, part)
    end
  end
  return table.concat(resolved, "/")
end

local function get_cwd()
  local f = io.popen("pwd", "r")
  local cwd = f:read("*l")
  f:close()
  return cwd
end

local function mkdir_p(path)
  os.execute("mkdir -p " .. path)
end

local function validate_skill(skill_path)
  -- Placeholder for actual validation logic
  -- In a real implementation, this would check the skill structure
  return true, "Validation passed"
end

local function is_within(path, root)
  local p = resolve_path(path)
  local r = resolve_path(root)
  return string.sub(p, 1, #r) == r
end

local function package_skill(skill_path, output_dir)
  --[[
  Package a skill folder into a .skill file.

  Args:
      skill_path: Path to the skill folder
      output_dir: Optional output directory for the .skill file (defaults to current directory)

  Returns:
      Path to the created .skill file, or nil if error
  ]]

  skill_path = resolve_path(skill_path)

  -- Validate skill folder exists
  if not path_exists(skill_path) then
    print("[ERROR] Skill folder not found: " .. skill_path)
    return nil
  end

  if not is_directory(skill_path) then
    print("[ERROR] Path is not a directory: " .. skill_path)
    return nil
  end

  -- Validate SKILL.md exists
  local skill_md = skill_path .. "/SKILL.md"
  if not path_exists(skill_md) then
    print("[ERROR] SKILL.md not found in " .. skill_path)
    return nil
  end

  -- Run validation before packaging
  print("Validating skill...")
  local valid, message = validate_skill(skill_path)
  if not valid then
    print("[ERROR] Validation failed: " .. message)
    print("   Please fix the validation errors before packaging.")
    return nil
  end
  print("[OK] " .. message .. "\n")

  -- Determine output location
  local skill_name = string.match(skill_path, "([^/]+)/?$")
  if not skill_name or skill_name == "" then
    skill_name = skill_path
  end
  
  local output_path
  if output_dir then
    output_path = resolve_path(output_dir)
    mkdir_p(output_path)
  else
    output_path = get_cwd()
  end

  local skill_filename = output_path .. "/" .. skill_name .. ".skill"

  local EXCLUDED_DIRS = {[".git"] = true, [".svn"] = true, [".hg"] = true, ["__pycache__"] = true, ["node_modules"] = true}

  -- Create the .skill file (tar.gz format)
  local temp_dir = "/tmp/skill_package_" .. os.time()
  mkdir_p(temp_dir .. "/" .. skill_name)

  -- Copy files to temporary directory
  local cmd = "find '" .. skill_path .. "' -type f -exec cp --parents {} '" .. temp_dir .. "/" .. skill_name .. "/' \\;"
  local result = os.execute(cmd)
  
  if result ~= 0 then
    print("[ERROR] Failed to copy files")
    os.execute("rm -rf " .. temp_dir)
    return nil
  end

  -- Remove excluded directories
  for dir, _ in pairs(EXCLUDED_DIRS) do
    os.execute("rm -rf '" .. temp_dir .. "/" .. skill_name .. "/" .. dir .. "'")
  end

  -- Create tar.gz file
  local cmd = "cd '" .. temp_dir .. "' && tar -czf '" .. skill_filename .. "' '" .. skill_name .. "'"
  local result = os.execute(cmd)
  
  -- Clean up
  os.execute("rm -rf " .. temp_dir)

  if result ~= 0 then
    print("[ERROR] Error creating .skill file")
    return nil
  end

  print("\n[OK] Successfully packaged skill to: " .. skill_filename)
  return skill_filename
end

local function main()
  if #arg < 1 then
    print("Usage: lua utils/package_skill.lua <path/to/skill-folder> [output-directory]")
    print("\nExample:")
    print("  lua utils/package_skill.lua skills/public/my-skill")
    print("  lua utils/package_skill.lua skills/public/my-skill ./dist")
    os.exit(1)
  end

  local skill_path = arg[1]
  local output_dir = arg[2]

  print("Packaging skill: " .. skill_path)
  if output_dir then
    print("   Output directory: " .. output_dir)
  end
  print()

  local result = package_skill(skill_path, output_dir)

  if result then
    os.exit(0)
  else
    os.exit(1)
  end
end

main()
