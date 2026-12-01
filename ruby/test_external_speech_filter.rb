#!/usr/bin/env ruby
# abstraction-provenance: {"artifact_sha256": "15c6e46fb32d9aa8d1df6905324dcd244b8c405e7ac6d0a4fef879eeb3120fa5", "source_sha256": "ad39bfb7acec201e543f6b887810028c781e7a859c40ee60c600ec5fca3e3cd2", "target_language": "ruby"}
# test_external_speech_filter.cjs — portiert nach ruby
# Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_external_speech_filter.cjs
# auch in: Projects@TikTok-Live-Companion-Android:plugin-source/scripts/test_external_speech_filter.cjs
# auch in: Projects@TikTok-Live-Companion-iOS:plugin-source/scripts/test_external_speech_filter.cjs
# auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:plugin-source/scripts/test_external_speech_filter.cjs
# Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

require 'minitest/autorun'

# Helper methods to simulate the JavaScript functions
def should_filter_external_speech_trigger(text, enabled, prefixes = '.')
  return false unless enabled

  trimmed_text = text.lstrip
  prefixes.chars.any? { |prefix| trimmed_text.start_with?(prefix) }
end

def normalize_external_speech_trigger_characters(input)
  return '.' if input.nil?

  # Remove leading/trailing whitespace and quotes
  sanitized = input.strip.gsub(/["']/, '')

  # Take only the first 5 characters, excluding any exclamation marks
  sanitized.chars.reject { |char| char == '!' }.first(5).join('')
end

# Test cases
class TestExternalSpeechFilter < Minitest::Test
  def test_filter_cases
    [false, true].each do |enabled|
      ['.Text', '. Text', '  .Text', "\t\n. Text", 'Normal', 'Ein Satz. Noch einer', ''].each do |text|
        expected = enabled && text.lstrip.start_with?('.')
        assert_equal expected, should_filter_external_speech_trigger(text, enabled),
                     "Failed for enabled=#{enabled}, text='#{text}'"
      end
    end
  end

  def test_literal_prefixes_and_separators
    [false, true].each do |enabled|
      ['.Hallo', ',Hallo', '- Hallo', '  , Hallo'].each do |text|
        assert_equal enabled, should_filter_external_speech_trigger(text, enabled, '.,-'),
                     "Failed for enabled=#{enabled}, text='#{text}', prefixes='.,-'"
      end

      ['Hallo, zusammen.', 'Normal-Text', 'Hallo', '.'].each do |text|
        assert_equal false, should_filter_external_speech_trigger(text, enabled, ',-'),
                     "Failed for enabled=#{enabled}, text='#{text}', prefixes=','-'"
      end

      assert_equal enabled, should_filter_external_speech_trigger(';Hallo', enabled, ';'),
                   "Failed for enabled=#{enabled}, text=';Hallo', prefixes=';'"

      assert_equal enabled, should_filter_external_speech_trigger('[Hallo', enabled, '['),
                   "Failed for enabled=#{enabled}, text='[Hallo', prefixes='['"

      assert_equal false, should_filter_external_speech_trigger('Hallo', enabled, '['),
                   "Failed for enabled=#{enabled}, text='Hallo', prefixes='['"
    end
  end

  def test_unicode_triggers_and_normalization
    assert_equal '.', normalize_external_speech_trigger_characters(nil)
    assert_equal '', normalize_external_speech_trigger_characters('')
    assert_equal '.,-;:', normalize_external_speech_trigger_characters('.,-;:!')
    assert_equal '.,-', normalize_external_speech_trigger_characters(" a1 \"'.,- ")
    assert_equal '😀😁😂😃😄', normalize_external_speech_trigger_characters('😀😁😂😃😄😅')
    assert_equal true, should_filter_external_speech_trigger('😀Hallo', true, '😀')
    assert_equal false, should_filter_external_speech_trigger('.Hallo', true, '')
    assert_equal false, should_filter_external_speech_trigger('.Hallo', true, ',')
  end
end
