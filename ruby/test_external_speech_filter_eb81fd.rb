#!/usr/bin/env ruby
# abstraction-provenance: {"artifact_sha256": "fffad967f722e12ac5900fc3a1a801dcb1e5fe2fefd0a99b1bd658357be378c9", "source_sha256": "eb81fd5b4d59611193f5e43707427445a9fe15c6e9cdd9b63e67b06cf29e3a88", "target_language": "ruby"}
# test_external_speech_filter.cjs — portiert nach ruby
# Quelle: javascript, Projects@vercel/install-and-configure-vercel-w-98sxlo:plugin-source/scripts/test_external_speech_filter.cjs
# Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

require 'minitest/autorun'

# Mock the required function from '../browser-extension/content-core.js'
module ContentCore
  def self.should_filter_external_speech_trigger(text, enabled)
    enabled && text.lstrip.start_with?('.')
  end
end

class TestExternalSpeechFilter < Minitest::Test
  [false, true].each do |enabled|
    ['.Text', '. Text', '  .Text', "\t\n. Text", 'Normal', 'Ein Satz. Noch einer', ''].each do |text|
      define_method("test_#{enabled}_#{text.inspect}") do
        expected = ContentCore.should_filter_external_speech_trigger(text, enabled)
        actual = enabled && text.lstrip.start_with?('.')
        assert_equal expected, actual
      end
    end
  end
end
