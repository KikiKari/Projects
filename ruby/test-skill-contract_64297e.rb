#!/usr/bin/env ruby
# abstraction-provenance: {"artifact_sha256": "6179f1a19c05da565146bcdfbada28476b2e5214984e537fcf6a72131c515e1c", "source_sha256": "64297ef9b400250b2cfb53d75e35daf204c220029d88245275060a187eff771e", "target_language": "ruby"}
# test-skill-contract.py — portiert nach ruby
# Quelle: python, OpenClaw@gateway2:skills/tiktok-live/scripts/test-skill-contract.py
# Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

# Regression checks for the documented /tiktok_live normal flow.

require 'test/unit'
require 'pathname'

SKILL = Pathname.new(__FILE__).parent.parent.join("SKILL.md")
CANONICAL_COMMAND = "/home/openclaw/.openclaw/workspace/tiktok-monitor/tiktok_dispatch.py url @handle --quality auto --json"
NODE_COMMAND = CANONICAL_COMMAND

class SkillContractTests < Test::Unit::TestCase
  def self.startup
    @@text = SKILL.read(Encoding::UTF_8)
    @@normalized_text = @@text.gsub(/\s+/, ' ')
  end

  def test_dispatcher_is_the_documented_first_action
    assert(@@text.include?("Make the existing dispatcher the first action"))
    assert(@@normalized_text.include?("first tool call of the request"))
    assert_equal(2, @@text.scan(CANONICAL_COMMAND).length)
  end

  def test_slash_command_bypasses_the_model
    ["command-dispatch: tool", "command-tool: tiktok_live_command", "command-arg-mode: raw"].each do |expected|
      assert(@@text.include?(expected), "Expected text '#{expected}' not found")
    end
  end

  def test_no_preliminary_playwright_or_dependency_probe
    ["Before this dispatcher call, do not invoke or inspect", "`tiktok-check-profile.js`", "Do not attempt to install or repair browser dependencies", "failed preliminary tool call"].each do |expected|
      assert(@@normalized_text.include?(expected), "Expected normalized text '#{expected}' not found")
    end
  end

  def test_direct_exec_without_shell_wrapper
    ["Invoke that executable directly as the exec command", "Do not invoke `bash`", "`bash -lc`", "wrapper must not be attempted in the first place"].each do |expected|
      assert(@@normalized_text.include?(expected), "Expected normalized text '#{expected}' not found")
    end
  end

  def test_success_json_wins_over_trailing_diagnostics
    ["display the final stdout JSON before trailing stderr diagnostics", "regardless of its visual position", "the tool execution succeeded", "Never replace such a result with a generic tool-failure message", "`node_available`"].each do |expected|
      assert(@@normalized_text.include?(expected), "Expected normalized text '#{expected}' not found")
    end
  end

  def test_auto_host_and_bounded_node_fallback
    ["tools.exec.host=auto", "omit both the `host` and `node` fields", "retry exactly once", "least-loaded connected paired node", "host=node", NODE_COMMAND, "Never replace it with"].each do |expected|
      assert(@@text.include?(expected), "Expected text '#{expected}' not found")
    end
    
    assert(@@normalized_text.include?("`technical_error`, `dependency_missing`, or `overloaded`"))
    assert(!@@text.include?("host=gateway"))
    assert(@@text.include?("Never start a second node retry"))
    assert(@@text.include?("never\nchange the global exec host"))
    assert(@@text.include?("runtime block occurs before the Node allowlist"))
    assert_equal(2, @@text.scan(CANONICAL_COMMAND).length)
  end

  def test_public_contract_covers_legacy_and_rich_formats
    legacy = "@<handle> is currently <OFFLINE|RESTRICTED|OVERLOADED|TECHNICAL_ERROR> on TikTok.\nVLC/MPV: not available\nMethod: <validated method>"
    assert(@@text.include?(legacy))
    
    live_format = "@<handle> is currently LIVE on TikTok.\nTitel: <room.title>"
    assert(@@text.include?(live_format))
    
    ["Stream-URLs:", "<label> (HLS):", "<label> (FLV):", "Live seit: <HH:MM UTC> (<Xh Ym>)", "exactly one URL and nothing else", "degrades to the legacy three lines including the `VLC/MPV:` URL", "No raw URL appears in plain text"].each do |expected|
      assert(@@normalized_text.include?(expected), "Expected normalized text '#{expected}' not found")
    end
  end

  def test_existing_capabilities_are_preserved
    ["Node", "browser", "file", "directory", "configuration", "dependency", "diagnostic tools remain available"].each do |capability|
      assert(@@text.include?(capability), "Capability '#{capability}' not found")
    end
  end

  def test_no_response_flag_is_documented
    assert(!@@text.include?("--response"))
  end

  def test_atomic_output_and_synchronized_audio
    ["send it atomically", "Preserve every returned URL byte-for-byte", "channel voice output set to `always`", "Do not invoke the `tts` tool", "do not emit `[[tts:text]]` wrappers", "visible text remains the authoritative source"].each do |expected|
      assert(@@normalized_text.include?(expected), "Expected normalized text '#{expected}' not found")
    end
  end
end
