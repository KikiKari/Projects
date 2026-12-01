#!/usr/bin/env ruby
# abstraction-provenance: {"artifact_sha256": "4c62f77801e55739048cfec23131cf3bcf890fa4b9f45743e422377ccef3f01c", "source_sha256": "19bdb80360d05495d5049d9c269358a1bfdb6543f13a5606c87a01a8da67faf6", "target_language": "ruby"}
# test_issue_controls.cjs — portiert nach ruby
# Quelle: javascript, Projects@vercel/install-and-configure-vercel-w-98sxlo:plugin-source/scripts/test_issue_controls.cjs
# Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

require 'minitest/autorun'
require 'minitest/pride'
require 'pathname'

class TestIssueControls < Minitest::Test
  def setup
    @source = File.read(File.join(__dir__, '../browser-extension/sidepanel.js'))
    @core = File.read(File.join(__dir__, '../browser-extension/content-core.js'))
  end

  def fragment(start_text, end_text)
    a = @source.index(start_text)
    b = @source.index(end_text, a + start_text.length)
    raise "Fragment not found: #{start_text}" if a.nil? || b.nil? || b <= a
    @source[a...b]
  end

  def controls
    document = { activeElement: nil }
    elements = Hash.new do |hash, id|
      hash[id] = {
        hidden: true,
        disabled: false,
        textContent: 'Off',
        handlers: {},
        addEventListener: ->(name, fn) { self[:handlers][name] = fn },
        focus: -> { document[:activeElement] = self },
        click: -> { self[:handlers][:click]&.call(target: self) }
      }
    end
    { elements: elements, document: document }
  end

  def test_175_manual_and_automatic_speech_reject_raw_point_triggers_before_author_prefixes
    [false, true].each do |enabled|
      spoken = []
      s = {
        core: @core,
        filterExternalSpeechTriggers: enabled,
        speechEnabled: true,
        speechQueue: [],
        elements: { 'speech-status' => {} },
        pumpSpeech: -> {},
        speechText: ->(item) { "Autor sagt #{item[:content]}" },
        speechLang: -> { 'de' },
        serviceSpeech: ->(text) { spoken << text },
        browserSpeech: -> { raise 'unexpected fallback' }
      }

      # Simulate the JS context execution
      eval_context = binding
      s.each { |k, v| eval_context.local_variable_set(k, v) }

      # Run the relevant code fragments
      eval(fragment('  async function speakItem(', '  async function pumpSpeech('), eval_context)
      eval(fragment('  function enqueueSpeech(', '  function '), eval_context)

      # Execute the test logic
      contents = ['.Text', '. Text', '  .Text', 'Normal', 'Ein Satz. Noch einer']
      contents.each do |content|
        eval_context.eval("speakItem(#{content.to_json})")
        eval_context.eval("enqueueSpeech(#{content.to_json})")
      end

      assert_equal(enabled ? 2 : 5, spoken.length)
      assert_equal(enabled ? 2 : 5, s[:speechQueue].length)
    end
  end

  def test_176_speech_switch_commits_on_off_only_after_successful_request
    s = controls.merge({
      speechEnabled: false,
      send: -> {},
      refresh: -> {},
      activateSpeech: -> { s[:speechEnabled] = true },
      stopSpeech: -> { s[:speechEnabled] = false }
    })

    eval_context = binding
    s.each { |k, v| eval_context.local_variable_set(k, v) }

    eval(fragment('  elements["toggle-speech"].addEventListener','  elements["speech-volume"].addEventListener'), eval_context)

    s[:elements]['toggle-speech'][:click].call
    assert_equal(true, s[:speechEnabled])

    s[:send] = -> { raise Error.new('failed') }
    s[:elements]['toggle-speech'][:click].call
    assert_equal(true, s[:speechEnabled])
    assert_match(/failed/, s[:elements]['speech-status'][:textContent])

    s[:send] = -> {}
    s[:elements]['toggle-speech'][:click].call
    assert_equal(false, s[:speechEnabled])
  end

  def test_176_connection_selects_both_commands_and_preserves_state_on_rejection
    calls = []
    s = controls.merge({
      currentState: { hook: { armed: false } },
      send: ->(cmd) { calls << cmd },
      refresh: -> { s[:currentState][:hook][:armed] = !s[:currentState][:hook][:armed] }
    })

    eval_context = binding
    s.each { |k, v| eval_context.local_variable_set(k, v) }

    eval(fragment('  elements["toggle-hook"].addEventListener','  elements["reset-tab"].addEventListener'), eval_context)

    s[:elements]['toggle-hook'][:click].call
    s[:elements]['toggle-hook'][:click].call
    assert_equal(['TLC_ENABLE_HOOK', 'TLC_DISABLE_HOOK'], calls)

    s[:send] = -> { raise Error.new('failed') }
    s[:elements]['toggle-hook'][:click].call
    assert_equal(false, s[:currentState][:hook][:armed])
    assert_match(/failed/, s[:elements][:notice][:textContent])
  end

  def test_176_connection_dialog_returns_focus_and_traps_tab_in_both_directions
    s = controls
    eval_context = binding
    s.each { |k, v| eval_context.local_variable_set(k, v) }

    eval(fragment('  elements["open-connection-settings"].addEventListener','  elements["open-speech-settings"].addEventListener'), eval_context)

    key_handler = nil
    s[:document][:addEventListener] = ->(name, fn) { key_handler = fn }

    eval(fragment('  document.addEventListener("keydown"','  elements["keep-speech-active"].addEventListener'), eval_context)

    s[:elements]['open-connection-settings'][:click].call
    assert_equal(false, s[:elements]['connection-settings-modal'][:hidden])
    assert_equal(s[:elements]['close-connection-settings'], s[:document][:activeElement])

    first = s[:elements]['close-connection-settings']
    last = s[:elements]['quick-recover-seconds']
    s[:elements]['connection-settings-modal'][:querySelectorAll] = -> { [first, last] }

    prevented = 0
    key_handler.call(key: 'Tab', shiftKey: true, preventDefault: -> { prevented += 1 })
    assert_equal(last, s[:document][:activeElement])

    key_handler.call(key: 'Tab', shiftKey: false, preventDefault: -> { prevented += 1 })
    assert_equal(first, s[:document][:activeElement])
    assert_equal(2, prevented)

    key_handler.call(key: 'Escape')
    assert_equal(true, s[:elements]['connection-settings-modal'][:hidden])
    assert_equal(s[:elements]['open-connection-settings'], s[:document][:activeElement])
  end
end
