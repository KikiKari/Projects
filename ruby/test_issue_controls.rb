#!/usr/bin/env ruby
# abstraction-provenance: {"artifact_sha256": "a14182e7dd743ce897a39938de35e3fd337838a68c0430ae73c3888fbb865567", "source_sha256": "34d5172d96c2bad84f1c838a20f8818310ef280a07c06f71b94160416a810aa7", "target_language": "ruby"}
# test_issue_controls.cjs — portiert nach ruby
# Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_issue_controls.cjs
# auch in: Projects@TikTok-Live-Companion-Android:plugin-source/scripts/test_issue_controls.cjs
# auch in: Projects@TikTok-Live-Companion-iOS:plugin-source/scripts/test_issue_controls.cjs
# auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:plugin-source/scripts/test_issue_controls.cjs
# Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

require 'minitest/autorun'
require 'pathname'

# Helper method to read file content
def read_file(file_path)
  File.read(file_path, encoding: 'UTF-8')
end

# Find substring between start and end markers
def fragment(source, start_marker, end_marker)
  start_index = source.index(start_marker)
  raise "Start marker not found: #{start_marker}" if start_index.nil?
  
  end_index = source.index(end_marker, start_index + start_marker.length)
  raise "End marker not found: #{end_marker}" if end_index.nil?
  
  source[start_index...end_index]
end

# Create mock controls structure
def controls
  document = { activeElement: nil }
  elements = Hash.new do |hash, id|
    hash[id] = {
      hidden: true,
      disabled: false,
      textContent: 'Off',
      checked: false,
      value: '',
      handlers: {},
      addEventListener: ->(name, fn) { self[:handlers][name] = fn },
      focus: -> { document[:activeElement] = self },
      click: -> { self[:handlers][:click]&.call({ target: self }) },
      querySelectorAll: ->(*) { [] }
    }
  end
  
  { elements: elements, document: document }
end

class TestIssueControls < Minitest::Test
  def setup
    @base_dir = Pathname.new(__FILE__).dirname.parent
    @source = read_file(@base_dir / 'browser-extension' / 'sidepanel.js')
    @core = require_relative('../browser-extension/content-core.js')
  end

  def test_175_manual_and_automatic_speech_reject_raw_point_triggers_before_author_prefixes
    [false, true].each do |enabled|
      spoken = []
      s = {
        core: @core,
        filterExternalSpeechTriggers: enabled,
        externalSpeechTriggerCharacters: '.',
        speechEnabled: true,
        speechQueue: [],
        elements: { 'speech-status' => {} },
        pumpSpeech: -> {},
        speechText: ->(item) { "Autor sagt #{item[:content]}" },
        speechLang: -> { 'de' },
        serviceSpeech: ->(text) { spoken.push(text) },
        browserSpeech: -> { raise 'unexpected fallback' }
      }

      # Execute relevant code fragments in context
      eval(fragment(@source, '  async function speakItem(', '  async function pumpSpeech('), s)
      eval(fragment(@source, '  function enqueueSpeech(', '  function '), s)

      ['.Text', '. Text', '  .Text', 'Normal', 'Ein Satz. Noch einer'].each do |content|
        s[:speakItem].call({ content: content })
        s[:enqueueSpeech].call({ content: content })
      end

      assert_equal(enabled ? 2 : 5, spoken.length)
      assert_equal(enabled ? 2 : 5, s[:speechQueue].length)
    end
  end

  def test_187_input_truncates_pasted_values_and_checkbox_preserves_selection
    calls = []
    s = controls.merge({
      core: @core,
      filterExternalSpeechTriggers: false,
      externalSpeechTriggerCharacters: '.',
      send: ->(type, payload) { calls.push({ type: type }.merge(payload)) }
    })

    # Run the event listener code
    eval(fragment(@source, '  elements["filter-external-speech-triggers"].addEventListener', '  elements["game-mode"].addEventListener'), s)

    input = s[:elements]['external-speech-trigger-characters']
    input[:value] = '.,-;:!'
    input[:handlers][:input].call
    assert_equal('.,-;:', input[:value])
    assert_equal('.,-;:', calls.last[:externalSpeechTriggerCharacters])

    toggle = s[:elements]['filter-external-speech-triggers']
    toggle[:checked] = true
    toggle[:handlers][:change].call

    toggle[:checked] = false
    toggle[:handlers][:change].call
    assert_equal('.,-;:', input[:value])
    assert_equal(false, input[:disabled])
    assert_equal(false, calls.last[:filterExternalSpeechTriggers])

    input[:value] = '😀😁😂😃😄😅'
    input[:handlers][:input].call
    assert_equal('😀😁😂😃😄', input[:value])

    input[:value] = ''
    input[:handlers][:input].call
    assert_equal('', calls.last[:externalSpeechTriggerCharacters])
  end

  def test_187_custom_prefixes_apply_to_manual_and_automatic_speech_before_author_prefixes
    [false, true].each do |enabled|
      spoken = []
      s = {
        core: @core,
        filterExternalSpeechTriggers: enabled,
        externalSpeechTriggerCharacters: '.,-',
        speechEnabled: true,
        speechQueue: [],
        elements: { 'speech-status' => {} },
        pumpSpeech: -> {},
        speechText: ->(item) { "Autor sagt #{item[:content]}" },
        speechLang: -> { 'de' },
        serviceSpeech: ->(text) { spoken.push(text) },
        browserSpeech: -> { raise 'unexpected fallback' }
      }

      # Execute relevant code fragments in context
      eval(fragment(@source, '  async function speakItem(', '  async function pumpSpeech('), s)
      eval(fragment(@source, '  function enqueueSpeech(', '  function '), s)

      ['.Hallo', ',Hallo', '- Hallo', 'Hallo, zusammen.'].each do |content|
        s[:speakItem].call({ content: content })
        s[:enqueueSpeech].call({ content: content })
      end

      assert_equal(enabled ? 1 : 4, spoken.length)
      assert_equal(enabled ? 1 : 4, s[:speechQueue].length)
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

    # Run the event listener code
    eval(fragment(@source, '  elements["toggle-speech"].addEventListener', '  elements["speech-volume"].addEventListener'), s)

    s[:elements]['toggle-speech'].click
    assert_equal(true, s[:speechEnabled])

    s[:send] = -> { raise 'failed' }
    s[:elements]['toggle-speech'].click
    assert_equal(true, s[:speechEnabled])
    assert_match(/failed/, s[:elements]['speech-status'][:textContent])

    s[:send] = -> {}
    s[:elements]['toggle-speech'].click
    assert_equal(false, s[:speechEnabled])
  end

  def test_176_connection_selects_both_commands_and_preserves_state_on_rejection
    calls = []
    s = controls.merge({
      currentState: { hook: { armed: false } },
      send: ->(cmd) { calls.push(cmd) },
      refresh: -> { s[:currentState][:hook][:armed] = !s[:currentState][:hook][:armed] }
    })

    # Run the event listener code
    eval(fragment(@source, '  elements["toggle-hook"].addEventListener', '  elements["reset-tab"].addEventListener'), s)

    s[:elements]['toggle-hook'].click
    s[:elements]['toggle-hook'].click
    assert_equal(['TLC_ENABLE_HOOK', 'TLC_DISABLE_HOOK'], calls)

    s[:send] = -> { raise 'failed' }
    s[:elements]['toggle-hook'].click
    assert_equal(false, s[:currentState][:hook][:armed])
    assert_match(/failed/, s[:elements][:notice][:textContent])
  end

  def test_176_connection_dialog_returns_focus_and_traps_tab_in_both_directions
    s = controls
    eval(fragment(@source, '  elements["open-connection-settings"].addEventListener', '  elements["open-speech-settings"].addEventListener'), s)

    key_handler = nil
    s[:document][:addEventListener] = ->(name, fn) { key_handler = fn }

    eval(fragment(@source, '  document.addEventListener("keydown"', '  elements["keep-speech-active"].addEventListener'), s)

    s[:elements]['open-connection-settings'].click
    assert_equal(false, s[:elements]['connection-settings-modal'][:hidden])
    assert_equal(s[:elements]['close-connection-settings'], s[:document][:activeElement])

    first = s[:elements]['close-connection-settings']
    last = s[:elements]['quick-recover-seconds']
    s[:elements]['connection-settings-modal'][:querySelectorAll] = ->(*) { [first, last] }

    prevented = 0
    key_handler.call({ key: 'Tab', shiftKey: true, preventDefault: -> { prevented += 1 } })
    assert_equal(last, s[:document][:activeElement])

    key_handler.call({ key: 'Tab', shiftKey: false, preventDefault: -> { prevented += 1 } })
    assert_equal(first, s[:document][:activeElement])
    assert_equal(2, prevented)

    key_handler.call({ key: 'Escape' })
    assert_equal(true, s[:elements]['connection-settings-modal'][:hidden])
    assert_equal(s[:elements]['open-connection-settings'], s[:document][:activeElement])
  end
end
