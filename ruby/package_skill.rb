#!/usr/bin/env ruby
# abstraction-provenance: {"artifact_sha256": "d6f8de9f4e0e88cce8b7b8e94a61ef70ca3cacbe4aae95b3913ed3e474f8d91e", "source_sha256": "f290101073ee6a167f46edadda164d2c88affc03c554135fe101a4e422c44c22", "target_language": "ruby"}
# package_skill.py — portiert nach ruby
# Quelle: python, OpenClaw@gateway1:skills/skill-creator/scripts/package_skill.py
# auch in: OpenClaw@gateway2:skills/skill-creator/scripts/package_skill.py
# Erzeugt: 2026-12-22 durch ABSTRACTIONS_MANAGER.py

# frozen_string_literal: true

require "zip"
require "pathname"
require "fileutils"

# Assuming quick_validate.rb exists with a validate_skill method
require_relative "quick_validate"

EXCLUDED_DIRS = %w[.git .svn .hg __pycache__ node_modules].freeze

def within?(path, root)
  path.relative_path_from(root)
  true
rescue ArgumentError
  false
end

def package_skill(skill_path, output_dir = nil)
  skill_path = Pathname.new(skill_path).realpath

  unless skill_path.exist?
    puts "[ERROR] Skill folder not found: #{skill_path}"
    return nil
  end

  unless skill_path.directory?
    puts "[ERROR] Path is not a directory: #{skill_path}"
    return nil
  end

  skill_md = skill_path / "SKILL.md"
  unless skill_md.exist?
    puts "[ERROR] SKILL.md not found in #{skill_path}"
    return nil
  end

  puts "Validating skill..."
  valid, message = validate_skill(skill_path)
  unless valid
    puts "[ERROR] Validation failed: #{message}"
    puts "   Please fix the validation errors before packaging."
    return nil
  end
  puts "[OK] #{message}\n"

  skill_name = skill_path.basename.to_s
  if output_dir
    output_path = Pathname.new(output_dir).realpath
    output_path.mkpath
  else
    output_path = Pathname.pwd
  end

  skill_filename = output_path / "#{skill_name}.skill"

  begin
    Zip::File.open(skill_filename, Zip::File::CREATE) do |zipf|
      skill_path.find do |file_path|
        next if file_path.symlink?

        rel_parts = file_path.relative_path_from(skill_path).each_filename.to_a
        next if (rel_parts & EXCLUDED_DIRS).any?

        next unless file_path.file?

        resolved_file = file_path.realpath
        unless within?(resolved_file, skill_path)
          puts "[ERROR] File escapes skill root: #{file_path}"
          return nil
        end

        if resolved_file == skill_filename.realpath
          puts "[WARN] Skipping output archive: #{file_path}"
          next
        end

        arcname = Pathname.new(skill_name) / file_path.relative_path_from(skill_path)
        zipf.add(arcname.to_s, file_path.to_s)
        puts "  Added: #{arcname}"
      end
    end

    puts "\n[OK] Successfully packaged skill to: #{skill_filename}"
    skill_filename
  rescue StandardError => e
    puts "[ERROR] Error creating .skill file: #{e}"
    nil
  end
end

def main
  if ARGV.length < 1
    puts "Usage: ruby utils/package_skill.rb <path/to/skill-folder> [output-directory]"
    puts
    puts "Example:"
    puts "  ruby utils/package_skill.rb skills/public/my-skill"
    puts "  ruby utils/package_skill.rb skills/public/my-skill ./dist"
    exit 1
  end

  skill_path = ARGV[0]
  output_dir = ARGV[1] if ARGV.length > 1

  puts "Packaging skill: #{skill_path}"
  puts "   Output directory: #{output_dir}" if output_dir
  puts

  result = package_skill(skill_path, output_dir)

  exit(result ? 0 : 1)
end

main if __FILE__ == $PROGRAM_NAME
