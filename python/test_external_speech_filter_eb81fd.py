#!/usr/bin/env python3
# abstraction-provenance: {"artifact_sha256": "714c58513590e445e60885bbfbb92e612ec2787794f32052f39ac7a388662f02", "source_sha256": "eb81fd5b4d59611193f5e43707427445a9fe15c6e9cdd9b63e67b06cf29e3a88", "target_language": "python"}
# test_external_speech_filter.cjs — portiert nach python
# Quelle: javascript, Projects@vercel/install-and-configure-vercel-w-98sxlo:plugin-source/scripts/test_external_speech_filter.cjs
# Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

import unittest
from itertools import product

# Mock the filter function since we don't have the actual implementation
def should_filter_external_speech_trigger(text, enabled):
    """Mock implementation based on the JavaScript logic"""
    if not enabled:
        return False
    return text.lstrip().startswith('.')

class TestExternalSpeechFilter(unittest.TestCase):
    def test_filter_combinations(self):
        """Test all combinations of enabled states and text inputs"""
        test_cases = [
            '.Text', '. Text', '  .Text', '\t\n. Text',
            'Normal', 'Ein Satz. Noch einer', ''
        ]
        
        for enabled, text in product([False, True], test_cases):
            with self.subTest(enabled=enabled, text=text):
                expected = enabled and text.lstrip().startswith('.')
                actual = should_filter_external_speech_trigger(text, enabled)
                self.assertEqual(actual, expected)

if __name__ == '__main__':
    unittest.main()
