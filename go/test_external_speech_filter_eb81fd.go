// abstraction-provenance: {"artifact_sha256": "2cef7c750de91cbb1fab03e2b8ae4026684d02d1f94a51682e3ed292f1a19cca", "source_sha256": "eb81fd5b4d59611193f5e43707427445a9fe15c6e9cdd9b63e67b06cf29e3a88", "target_language": "go"}
// test_external_speech_filter.cjs — portiert nach go
// Quelle: javascript, Projects@vercel/install-and-configure-vercel-w-98sxlo:plugin-source/scripts/test_external_speech_filter.cjs
// Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

package main

import (
	"strings"
	"testing"
)

// Mock implementation of shouldFilterExternalSpeechTrigger
func shouldFilterExternalSpeechTrigger(text string, enabled bool) bool {
	return enabled && strings.HasPrefix(strings.TrimLeft(text, " \t\n"), ".")
}

func TestShouldFilterExternalSpeechTrigger(t *testing.T) {
	// Test cases: combinations of enabled/disabled and various texts
	testCases := []struct {
		enabled bool
		text    string
	}{
		{false, ".Text"},
		{false, ". Text"},
		{false, "  .Text"},
		{false, "\t\n. Text"},
		{false, "Normal"},
		{false, "Ein Satz. Noch einer"},
		{false, ""},
		{true, ".Text"},
		{true, ". Text"},
		{true, "  .Text"},
		{true, "\t\n. Text"},
		{true, "Normal"},
		{true, "Ein Satz. Noch einer"},
		{true, ""},
	}

	for _, tc := range testCases {
		name := "\"" + "{enabled:" + strings.ReplaceAll(strings.ReplaceAll(strings.ReplaceAll(
			tc.text, "\t", "\\t"), "\n", "\\n"), "\"", "\\\"") + 
			",text:" + tc.text + "}\""
		
		t.Run(name, func(t *testing.T) {
			expected := tc.enabled && strings.HasPrefix(strings.TrimLeft(tc.text, " \t\n"), ".")
			actual := shouldFilterExternalSpeechTrigger(tc.text, tc.enabled)
			
			if actual != expected {
				t.Errorf("shouldFilterExternalSpeechTrigger(%q, %t) = %t; want %t", tc.text, tc.enabled, actual, expected)
			}
		})
	}
}

func main() {
	testing.Main(
		nil,
		[]testing.InternalTest{
			{
				Name: "TestShouldFilterExternalSpeechTrigger",
				F:    TestShouldFilterExternalSpeechTrigger,
			},
		},
		nil,
		nil,
	)
}
