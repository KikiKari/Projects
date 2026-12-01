#!/usr/bin/env ruby
# abstraction-provenance: {"artifact_sha256": "f675a6bc883b0ed3e4820f5edb851ceeb1b3f18ee7c65f32f3c9ecf073ec631a", "source_sha256": "52709dca38d61501a989fba7ce5eedd4fbb1040b9b9c198b0a023780aebacf80", "target_language": "ruby"}
# test-skill-contract.py — portiert nach ruby
# Quelle: python, OpenClaw@gateway2:skills/tiktok-live-mon/scripts/test-skill-contract.py
# Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

# frozen_string_literal: true

# Regression checks for /tiktok_live_mon routing and monitor actions.

require "test/unit"
require "pathname"

SKILL = Pathname.new(__FILE__).parent.parent.join("SKILL.md")
DISPATCHER = "/home/openclaw/.openclaw/workspace/tiktok-monitor/tiktok_dispatch.py url @name --quality auto --json"
CONTROLLER = "/home/openclaw/.openclaw/workspace/tiktok-monitor/tiktok-monitorctl.sh"

class MonitorSkillContractTests < Test::Unit::TestCase
  def self.startup
    @@text = SKILL.read(Encoding::UTF_8)
    @@normalized_text = @@text.split.join(" ")
  end

  def test_bare_handle_uses_dispatcher_as_first_tool_call
    assert_include(@@normalized_text, "dispatcher exec must be the first tool call")
    assert_include(@@text, DISPATCHER)
    assert_include(@@text, "A bare handle never starts a daemon")
  end

  def test_slash_command_bypasses_the_model
    [
      "command-dispatch: tool",
      "command-tool: tiktok_live_mon_command",
      "command-arg-mode: raw"
    ].each do |expected|
      assert_include(@@text, expected, "Expected '#{expected}' to be included in text")
    end
  end

  def test_no_preliminary_playwright_or_dependency_probe
    [
      "Before this dispatcher call, do not invoke or inspect",
      "`tiktok-check-profile.js`",
      "Do not attempt to install or repair browser dependencies",
      "failed preliminary tool call"
    ].each do |expected|
      assert_include(@@normalized_text, expected, "Expected '#{expected}' to be included in normalized text")
    end
  end

  def test_direct_exec_without_shell_wrapper
    [
      "Invoke that executable directly as the exec command",
      "Do not invoke `bash`",
      "`bash -lc`",
      "wrapper must not be attempted in the first place"
    ].each do |expected|
      assert_include(@@normalized_text, expected, "Expected '#{expected}' to be included in normalized text")
    end
  end

  def test_success_json_wins_over_trailing_diagnostics
    [
      "display the final stdout JSON before trailing stderr diagnostics",
      "regardless of its visual position",
      "the tool execution succeeded",
      "Never replace such a result with a generic tool-failure message",
      "`node_available`"
    ].each do |expected|
      assert_include(@@normalized_text, expected, "Expected '#{expected}' to be included in normalized text")
    end
  end

  def test_running_dispatcher_is_polled_without_restart
    [
      "Start exactly one dispatcher exec per request",
      "do not rerun exec",
      'sessionId: "NAME"',
      "Continue polling that same name until completion"
    ].each do |expected|
      assert_include(@@text, expected, "Expected '#{expected}' to be included in text")
    end
  end

  def test_monitor_actions_remain_controller_backed
    %w[start status stop].each do |action|
      assert_include(@@text, "#{CONTROLLER} #{action} @name", "Expected controller action '#{action}' to be included")
    end
    assert_include(@@text, "prevents duplicate active monitors")
    assert_include(@@text, "Without the current word `start`")
  end

  def test_one_shot_response_contract_covers_all_statuses
    legacy = "@<handle> is currently <OFFLINE|RESTRICTED|OVERLOADED|TECHNICAL_ERROR> on TikTok.\nVLC/MPV: not available\nMethod: <method>"
    assert_include(@@text, legacy)
    assert_include(@@text, "@<handle> is currently LIVE on TikTok.\nTitel: <room.title>")
    
    normalized_text = @@text.split.join(" ")
    [
      "Stream-URLs:",
      "<label> (HLS):",
      "<label> (FLV):",
      "exactly one URL and nothing else",
      "No raw URL appears in plain text"
    ].each do |expected|
      assert_include(normalized_text, expected, "Expected '#{expected}' to be included in normalized text")
    end
    
    %w[live offline restricted overloaded dependency_missing technical_error].each do |status|
      assert_include(@@text, status, "Expected status '#{status}' to be included in text")
    end
  end

  def test_invalid_current_input_is_not_taken_from_history
    assert_include(@@text, "Derive the action, handle, hours, and poll interval only")
    assert_include(@@text, "Never take them from")
  end
end
