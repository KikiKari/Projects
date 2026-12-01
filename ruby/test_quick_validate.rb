#!/usr/bin/env ruby
# abstraction-provenance: {"artifact_sha256": "7f399783618b566ef4ed6bafc2db6b4e9a1303622bdb1576515d1d98cdaf43a3", "source_sha256": "2be00c164cb61020637d0364dc8387a8085522b6bfff7606f734a5274046be44", "target_language": "ruby"}
# test_quick_validate.py — portiert nach ruby
# Quelle: python, OpenClaw@gateway1:skills/skill-creator/scripts/test_quick_validate.py
# auch in: OpenClaw@gateway2:skills/skill-creator/scripts/test_quick_validate.py
# Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

require 'tempfile'
require 'fileutils'
require 'minitest/autorun'
require_relative 'quick_validate'

class TestQuickValidate < Minitest::Test
  def setup
    @temp_dir = Pathname.new(Dir.mktmpdir("test_quick_validate_"))
  end

  def teardown
    if @temp_dir.exist?
      FileUtils.rm_rf(@temp_dir)
    end
  end

  def test_accepts_crlf_frontmatter
    skill_dir = @temp_dir / "crlf-skill"
    skill_dir.mkpath
    content = "---\r\nname: crlf-skill\r\ndescription: ok\r\n---\r\n# Skill\r\n"
    (skill_dir / "SKILL.md").write(content, encoding: "utf-8")

    valid, message = QuickValidate.validate_skill(skill_dir)

    assert valid, message
  end

  def test_rejects_missing_frontmatter_closing_fence
    skill_dir = @temp_dir / "bad-skill"
    skill_dir.mkpath
    content = "---\nname: bad-skill\ndescription: missing end\n# no closing fence\n"
    (skill_dir / "SKILL.md").write(content, encoding: "utf-8")

    valid, message = QuickValidate.validate_skill(skill_dir)

    refute valid
    assert_equal message, "Invalid frontmatter format"
  end

  def test_fallback_parser_handles_multiline_frontmatter_without_pyyaml
    skill_dir = @temp_dir / "multiline-skill"
    skill_dir.mkpath
    content = <<~CONTENT
      ---
      name: multiline-skill
      description: Works without pyyaml
      allowed-tools:
        - gh
      metadata: |
        {
          "owners": ["team-openclaw"]
        }
      ---
      # Skill
    CONTENT
    (skill_dir / "SKILL.md").write(content, encoding: "utf-8")

    previous_yaml = QuickValidate.yaml
    QuickValidate.yaml = nil
    begin
      valid, message = QuickValidate.validate_skill(skill_dir)
    ensure
      QuickValidate.yaml = previous_yaml
    end

    assert valid, message
  end
end
