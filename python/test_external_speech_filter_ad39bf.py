#!/usr/bin/env python3
# abstraction-provenance: {"artifact_sha256": "a8f05014f096128d8e12e44243e1d37a2446842ba752d9f1479f9cbc576db709", "source_sha256": "ad39bfb7acec201e543f6b887810028c781e7a859c40ee60c600ec5fca3e3cd2", "target_language": "python"}
# test_external_speech_filter.cjs — portiert nach python
# Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_external_speech_filter.cjs
# auch in: Projects@TikTok-Live-Companion-Android:plugin-source/scripts/test_external_speech_filter.cjs
# auch in: Projects@TikTok-Live-Companion-iOS:plugin-source/scripts/test_external_speech_filter.cjs
# auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:plugin-source/scripts/test_external_speech_filter.cjs
# Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

import unittest

# Mocking the required functions from content-core.js
def normalize_external_speech_trigger_characters(text):
    """Normalize external speech trigger characters."""
    if text is None:
        return '.'
    if not text:
        return ''
    
    # Remove spaces and quotes from start and end
    cleaned = text.strip(' \t\n')
    if not cleaned:
        return ''
        
    # Keep only valid trigger characters (.,-;:) and emoji-style characters
    result = ''
    valid_chars = '.,-;:'
    for char in cleaned:
        if char in valid_chars or ord(char) > 127:  # ASCII control chars excluded, but unicode allowed
            result += char
    return result[:5]  # Limit to first 5 characters as per original logic


def should_filter_external_speech_trigger(text, enabled, prefixes='.'):
    """Check if external speech should be filtered based on prefix rules."""
    if not enabled:
        return False
    
    if not isinstance(text, str):
        return False
        
    # Trim leading whitespace
    trimmed_text = text.lstrip()
    
    # Check each prefix
    for prefix in prefixes:
        if trimmed_text.startswith(prefix):
            return True
    return False


class TestExternalSpeechFilter(unittest.TestCase):
    
    def test_basic_filtering(self):
        """Test basic filtering functionality with different texts and enabled states."""
        test_cases = [
            False, True
        ]
        texts = [
            '.Text', '. Text', '  .Text', '\t\n. Text',
            'Normal', 'Ein Satz. Noch einer', ''
        ]
        
        for enabled in test_cases:
            for text in texts:
                with self.subTest(enabled=enabled, text=text):
                    expected = enabled and text.lstrip().startswith('.')
                    actual = should_filter_external_speech_trigger(text, enabled)
                    self.assertEqual(actual, expected)

    def test_individual_literal_prefixes(self):
        """Test individual literal prefixes, commas and semicolons are not separators."""
        # Test cases where prefixes should match
        positive_cases = [
            ('.Hallo', '.'),
            (',Hallo', ','),
            ('- Hallo', '-'),
            ('  , Hallo', ',')
        ]
        
        # Test cases where prefixes should not match
        negative_cases = [
            ('Hallo, zusammen.', ','),
            ('Normal-Text', '-'),
            ('Hallo', '['),
            ('.', '')
        ]
        
        for enabled in [False, True]:
            # Positive cases
            for text, prefix in positive_cases:
                with self.subTest(f"positive: {text}, prefix: {prefix}, enabled: {enabled}"):
                    result = should_filter_external_speech_trigger(text, enabled, prefix)
                    expected = enabled
                    self.assertEqual(result, expected)
            
            # Negative cases
            for text, prefix in negative_cases:
                with self.subTest(f"negative: {text}, prefix: {prefix}, enabled: {enabled}"):
                    result = should_filter_external_speech_trigger(text, enabled, prefix)
                    self.assertFalse(result)
                    
            # Additional specific tests
            with self.subTest(f"; prefix test, enabled: {enabled}"):
                self.assertEqual(
                    should_filter_external_speech_trigger(';Hallo', enabled, ';'), 
                    enabled
                )
                
            with self.subTest(f"[ prefix test, enabled: {enabled}"):
                self.assertEqual(
                    should_filter_external_speech_trigger('[Hallo', enabled, '['), 
                    enabled
                )
                
            with self.subTest(f"[ prefix no match test, enabled: {enabled}"):
                self.assertEqual(
                    should_filter_external_speech_trigger('Hallo', enabled, '['), 
                    False
                )

    def test_unicode_triggers_and_normalization(self):
        """Test five Unicode scalar triggers, paste sanitization and explicit empty selection."""
        # Normalization tests
        self.assertEqual(normalize_external_speech_trigger_characters(None), '.')
        self.assertEqual(normalize_external_speech_trigger_characters(''), '')
        self.assertEqual(normalize_external_speech_trigger_characters('.,-;:'), '.,-;:')
        self.assertEqual(normalize_external_speech_trigger_characters(' a1 "\'.,- '), '.,-')
        
        # Unicode emoji-style characters (first 5 maintained)
        self.assertEqual(
            normalize_external_speech_trigger_characters('😀😁😂😃😄😅'), 
            '😀😁😂😃😄'
        )
        
        # Filter tests with unicode
        self.assertTrue(should_filter_external_speech_trigger('😀Hallo', True, '😀'))
        self.assertFalse(should_filter_external_speech_trigger('.Hallo', True, ''))
        self.assertFalse(should_filter_external_speech_trigger('.Hallo', True, ','))


if __name__ == '__main__':
    unittest.main()
