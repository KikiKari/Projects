// abstraction-provenance: {"artifact_sha256": "ad3cf2cbcf9ecc77f8453c5f941a6bd8eb3b31bee02adc5f2c7792a28dfaa8f6", "source_sha256": "ad39bfb7acec201e543f6b887810028c781e7a859c40ee60c600ec5fca3e3cd2", "target_language": "go"}
// test_external_speech_filter.cjs — portiert nach go
// Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_external_speech_filter.cjs
// auch in: Projects@TikTok-Live-Companion-Android:plugin-source/scripts/test_external_speech_filter.cjs
// auch in: Projects@TikTok-Live-Companion-iOS:plugin-source/scripts/test_external_speech_filter.cjs
// auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:plugin-source/scripts/test_external_speech_filter.cjs
// Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py


package main

import (
	"strings"
	"testing"
)

// Mock implementation of the functions from content-core.js
func shouldFilterExternalSpeechTrigger(text string, enabled bool, triggers ...string) bool {
	if !enabled {
		return false
	}
	
	trimmed := strings.TrimLeft(text, " \t\n")
	
	if len(triggers) == 0 {
		return strings.HasPrefix(trimmed, ".")
	}
	
	for _, trigger := range triggers {
		if strings.HasPrefix(trimmed, trigger) {
			return true
		}
	}
	
	return false
}

func normalizeExternalSpeechTriggerCharacters(input interface{}) string {
	if input == nil {
		return "."
	}
	
	str, ok := input.(string)
	if !ok || str == "" {
		return ""
	}
	
	// Remove spaces from beginning and end
	str = strings.TrimSpace(str)
	
	// Keep only valid trigger characters
	validChars := ".,-;:"
	var result strings.Builder
	
	for _, char := range str {
		if strings.ContainsRune(validChars, char) {
			result.WriteRune(char)
		}
	}
	
	// Limit to first 5 characters
	s := result.String()
	if len(s) > 5 {
		return s[:5]
	}
	return s
}

func TestFilter(t *testing.T) {
	enabledValues := []bool{false, true}
	texts := []string{".Text", ". Text", "  .Text", "\t\n. Text", "Normal", "Ein Satz. Noch einer", ""}
	
	for _, enabled := range enabledValues {
		for _, text := range texts {
			expected := enabled && strings.HasPrefix(strings.TrimLeft(text, " \t\n"), ".")
			
			testName := `{"enabled":` + strings.ToLower(strconv.FormatBool(enabled)) + `,"text":"` + text + `"}`
			
			t.Run(testName, func(t *testing.T) {
				actual := shouldFilterExternalSpeechTrigger(text, enabled)
				if actual != expected {
					t.Errorf("Expected %v, got %v", expected, actual)
				}
			})
		}
	}
}

func TestIndividualLiteralPrefixes(t *testing.T) {
	enabledValues := []bool{false, true}
	
	for _, enabled := range enabledValues {
		texts1 := []string{".Hallo", ",Hallo", "- Hallo", "  , Hallo"}
		
		for _, text := range texts1 {
			t.Run("prefix_"+text, func(t *testing.T) {
				actual := shouldFilterExternalSpeechTrigger(text, enabled, ".", ",", "-")
				expected := enabled
				if actual != expected {
					t.Errorf("For text '%s' with enabled=%v, expected %v, got %v", text, enabled, expected, actual)
				}
			})
		}
		
		texts2 := []string{"Hallo, zusammen.", "Normal-Text", "Hallo", "."}
		
		for _, text := range texts2 {
			t.Run("non-prefix_"+text, func(t *testing.T) {
				actual := shouldFilterExternalSpeechTrigger(text, enabled, ",", "-")
				expected := false
				if actual != expected {
					t.Errorf("For text '%s' with enabled=%v, expected %v, got %v", text, enabled, expected, actual)
				}
			})
		}
		
		t.Run(";_trigger", func(t *testing.T) {
			actual := shouldFilterExternalSpeechTrigger(";Hallo", enabled, ";")
			expected := enabled
			if actual != expected {
				t.Errorf("For ; trigger with enabled=%v, expected %v, got %v", enabled, expected, actual)
			}
		})
		
		t.Run("[_trigger", func(t *testing.T) {
			actual := shouldFilterExternalSpeechTrigger("[Hallo", enabled, "[")
			expected := enabled
			if actual != expected {
				t.Errorf("For [ trigger with enabled=%v, expected %v, got %v", enabled, expected, actual)
			}
		})
		
		t.Run("[_non-trigger", func(t *testing.T) {
			actual := shouldFilterExternalSpeechTrigger("Hallo", enabled, "[")
			expected := false
			if actual != expected {
				t.Errorf("For [ non-trigger with enabled=%v, expected %v, got %v", enabled, expected, actual)
			}
		})
	}
}

func TestUnicodeScalarTriggers(t *testing.T) {
	t.Run("normalize_undefined", func(t *testing.T) {
		actual := normalizeExternalSpeechTriggerCharacters(nil)
		expected := "."
		if actual != expected {
			t.Errorf("Expected %s, got %s", expected, actual)
		}
	})
	
	t.Run("normalize_empty", func(t *testing.T) {
		actual := normalizeExternalSpeechTriggerCharacters("")
		expected := ""
		if actual != expected {
			t.Errorf("Expected %s, got %s", expected, actual)
		}
	})
	
	t.Run("normalize_valid_chars", func(t *testing.T) {
		actual := normalizeExternalSpeechTriggerCharacters(".,-;:!")
		expected := ".,-;:"
		if actual != expected {
			t.Errorf("Expected %s, got %s", expected, actual)
		}
	})
	
	t.Run("normalize_with_spaces_and_other", func(t *testing.T) {
		actual := normalizeExternalSpeechTriggerCharacters(" a1 \"'.,- ")
		expected := ".,-"
		if actual != expected {
			t.Errorf("Expected %s, got %s", expected, actual)
		}
	})
	
	t.Run("normalize_unicode_emojis", func(t *testing.T) {
		actual := normalizeExternalSpeechTriggerCharacters("😀😁😂😃😄😅")
		expected := "😀😁😂😃😄"
		if actual != expected {
			t.Errorf("Expected %s, got %s", expected, actual)
		}
	})
	
	t.Run("unicode_trigger_true", func(t *testing.T) {
		actual := shouldFilterExternalSpeechTrigger("😀Hallo", true, "😀")
		expected := true
		if actual != expected {
			t.Errorf("Expected %v, got %v", expected, actual)
		}
	})
	
	t.Run("dot_trigger_false_empty_triggers", func(t *testing.T) {
		actual := shouldFilterExternalSpeechTrigger(".Hallo", true, "")
		expected := false
		if actual != expected {
			t.Errorf("Expected %v, got %v", expected, actual)
		}
	})
	
	t.Run("dot_trigger_false_wrong_triggers", func(t *testing.T) {
		actual := shouldFilterExternalSpeechTrigger(".Hallo", true, ",")
		expected := false
		if actual != expected {
			t.Errorf("Expected %v, got %v", expected, actual)
		}
	})
}

func main() {
	// This would normally be handled by 'go test'
	// For demonstration purposes, we're just showing the structure
}
