#!/usr/bin/env ruby
# abstraction-provenance: {"artifact_sha256": "6e4302b7c290c4d7b623ed7877bf4106d74b49c999934227e721b8d3d541d1a7", "source_sha256": "6b261a50fe632846e59e96b1c3e1f6787ffd534f7204d14bd7df8784873ac691", "target_language": "ruby"}
# test_package_skill.py — portiert nach ruby
# Quelle: python, OpenClaw@gateway1:skills/skill-creator/scripts/test_package_skill.py
# auch in: OpenClaw@gateway2:skills/skill-creator/scripts/test_package_skill.py
# Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

require 'test/unit'
require 'tmpdir'
require 'fileutils'
require 'zip'
require 'pathname'

# Add script directory to load path
script_dir = File.expand_path(File.dirname(__FILE__))
$LOAD_PATH.unshift(script_dir) unless $LOAD_PATH.include?(script_dir)

# Mock the quick_validate module
module QuickValidate
  def self.validate_skill(_path)
    [true, "Skill is valid!"]
  end
end

# Store original module if it exists
original_quick_validate = $LOADED_FEATURES.find { |f| f.include?('quick_validate') }

# Temporarily replace with mock
Object.send(:remove_const, :QuickValidate) if defined?(QuickValidate)
QuickValidate = QuickValidate

require_relative 'package_skill'

# Restore original if it existed
if original_quick_validate
  Object.send(:remove_const, :QuickValidate) if defined?(QuickValidate)
  require original_quick_validate
end

class TestPackageSkillSecurity < Test::Unit::TestCase
  def setup
    @temp_dir = Pathname.new(Dir.mktmpdir('test_skill_'))
  end

  def teardown
    FileUtils.rm_rf(@temp_dir) if @temp_dir.exist?
  end

  def create_skill(name = "test-skill")
    skill_dir = @temp_dir.join(name)
    FileUtils.mkdir_p(skill_dir)
    
    skill_md_content = "---\nname: test-skill\ndescription: test\n---\n"
    File.write(skill_dir.join("SKILL.md"), skill_md_content)
    
    script_content = "print('ok')\n"
    File.write(skill_dir.join("script.py"), script_content)
    
    skill_dir
  end

  def test_packages_normal_files
    skill_dir = create_skill("normal-skill")
    out_dir = @temp_dir.join("out")
    FileUtils.mkdir_p(out_dir)

    result = PackageSkill.package_skill(skill_dir.to_s, out_dir.to_s)

    assert_not_nil(result)
    
    skill_file = out_dir.join("normal-skill.skill")
    assert_true(skill_file.exist?)
    
    names = []
    Zip::File.open(skill_file.to_s) do |archive|
      names = archive.entries.map(&:name)
    end
    
    assert_include(names, "normal-skill/SKILL.md")
    assert_include(names, "normal-skill/script.py")
  end

  def test_skips_symlink_to_external_file
    skill_dir = create_skill("symlink-file-skill")
    outside = @temp_dir.join("outside-secret.txt")
    File.write(outside, "super-secret\n")
    link = skill_dir.join("loot.txt")
    out_dir = @temp_dir.join("out")
    FileUtils.mkdir_p(out_dir)

    begin
      File.symlink(outside, link)
    rescue Errno::EACCES, NotImplementedError
      skip("symlink unsupported on this platform")
    end

    result = PackageSkill.package_skill(skill_dir.to_s, out_dir.to_s)
    assert_not_nil(result)
    
    skill_file = out_dir.join("symlink-file-skill.skill")
    assert_true(skill_file.exist?)
    
    names = []
    Zip::File.open(skill_file.to_s) do |archive|
      names = archive.entries.map(&:name)
    end
    
    assert_include(names, "symlink-file-skill/SKILL.md")
    assert_include(names, "symlink-file-skill/script.py")
    assert_not_include(names, "symlink-file-skill/loot.txt")
  end

  def test_skips_symlink_directory
    skill_dir = create_skill("symlink-dir-skill")
    outside_dir = @temp_dir.join("outside")
    FileUtils.mkdir_p(outside_dir)
    File.write(outside_dir.join("secret.txt"), "secret\n")
    link = skill_dir.join("docs")
    out_dir = @temp_dir.join("out")
    FileUtils.mkdir_p(out_dir)

    begin
      File.symlink(outside_dir, link)
    rescue Errno::EACCES, NotImplementedError
      skip("symlink unsupported on this platform")
    end

    result = PackageSkill.package_skill(skill_dir.to_s, out_dir.to_s)
    assert_not_nil(result)
    
    skill_file = out_dir.join("symlink-dir-skill.skill")
    
    names = []
    Zip::File.open(skill_file.to_s) do |archive|
      names = archive.entries.map(&:name)
    end
    
    assert_include(names, "symlink-dir-skill/SKILL.md")
    assert_include(names, "symlink-dir-skill/script.py")
    assert_not_include(names, "symlink-dir-skill/docs/secret.txt")
  end

  def test_rejects_resolved_path_outside_skill_root
    skill_dir = create_skill("escape-skill")
    out_dir = @temp_dir.join("out")
    FileUtils.mkdir_p(out_dir)

    # Store original method
    original_method = PackageSkill.method(:_is_within)

    # Create a mock that returns false for script.py
    PackageSkill.define_singleton_method(:_is_within) do |path_obj, root|
      if File.basename(path_obj) == "script.py"
        false
      else
        original_method.call(path_obj, root)
      end
    end

    result = PackageSkill.package_skill(skill_dir.to_s, out_dir.to_s)

    assert_nil(result)
  ensure
    # Restore original method
    if defined?(original_method)
      PackageSkill.define_singleton_method(:_is_within, original_method)
    end
  end

  def test_allows_nested_regular_files
    skill_dir = create_skill("nested-skill")
    nested = skill_dir.join("lib", "helpers")
    FileUtils.mkdir_p(nested)
    File.write(nested.join("util.py"), "def run():\n    return 1\n")
    out_dir = @temp_dir.join("out")
    FileUtils.mkdir_p(out_dir)

    result = PackageSkill.package_skill(skill_dir.to_s, out_dir.to_s)

    assert_not_nil(result)
    
    skill_file = out_dir.join("nested-skill.skill")
    
    names = []
    Zip::File.open(skill_file.to_s) do |archive|
      names = archive.entries.map(&:name)
    end
    
    assert_include(names, "nested-skill/lib/helpers/util.py")
  end

  def test_skips_output_archive_when_output_dir_is_skill_dir
    skill_dir = create_skill("self-output-skill")

    result = PackageSkill.package_skill(skill_dir.to_s, skill_dir.to_s)

    assert_not_nil(result)
    
    skill_file = skill_dir.join("self-output-skill.skill")
    assert_true(skill_file.exist?)
    
    names = []
    Zip::File.open(skill_file.to_s) do |archive|
      names = archive.entries.map(&:name)
    end
    
    assert_include(names, "self-output-skill/SKILL.md")
    assert_include(names, "self-output-skill/script.py")
    assert_not_include(names, "self-output-skill/self-output-skill.skill")
  end
end
