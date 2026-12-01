// abstraction-provenance: {"artifact_sha256": "26ae2333bc5cf43901b8f6f68ec90275df6425acb5f61df579b3ffe3079e8565", "source_sha256": "eb81fd5b4d59611193f5e43707427445a9fe15c6e9cdd9b63e67b06cf29e3a88", "target_language": "cpp"}
// test_external_speech_filter.cjs — portiert nach cpp
// Quelle: javascript, Projects@vercel/install-and-configure-vercel-w-98sxlo:plugin-source/scripts/test_external_speech_filter.cjs
// Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

#include <cassert>
#include <string>
#include <vector>
#include <algorithm>
#include <iostream>

// Mock implementation of shouldFilterExternalSpeechTrigger function
bool shouldFilterExternalSpeechTrigger(const std::string& text, bool enabled) {
    if (!enabled) return false;
    
    // Trim leading whitespace
    size_t start = text.find_first_not_of(" \t\n\r\f\v");
    if (start == std::string::npos) return false; // string is all whitespace
    
    return text.substr(start).front() == '.';
}

int main() {
    std::vector<bool> enabled_values = {false, true};
    std::vector<std::string> texts = {".Text", ". Text", "  .Text", "\t\n. Text", "Normal", "Ein Satz. Noch einer", ""};
    
    for (bool enabled : enabled_values) {
        for (const std::string& text : texts) {
            bool expected = enabled && !text.empty() && 
                            text.substr(text.find_first_not_of(" \t\n\r\f\v")).front() == '.';
            
            bool result = shouldFilterExternalSpeechTrigger(text, enabled);
            
            std::cout << "Testing {enabled:" << (enabled ? "true" : "false") 
                      << ", text:\"" << text << "\"} -> " 
                      << (result ? "true" : "false") 
                      << (result == expected ? " ✓" : " ✗") 
                      << std::endl;
            
            assert(result == expected);
        }
    }
    
    std::cout << "All tests passed!" << std::endl;
    return 0;
}
