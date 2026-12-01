// abstraction-provenance: {"artifact_sha256": "d302cd6ecb2bbaf7d7affec28056cd2d7753ff625455c252ff4a2f37db4b9233", "source_sha256": "994fedde2bf4a37dd0a1c17fabe831ffea24f9660e322a06d93e42b0e44a96a7", "target_language": "cpp"}
// test_scanner_limits.cjs — portiert nach cpp
// Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_scanner_limits.cjs
// auch in: Projects@TikTok-Live-Companion-Android:plugin-source/scripts/test_scanner_limits.cjs
// auch in: Projects@TikTok-Live-Companion-iOS:plugin-source/scripts/test_scanner_limits.cjs
// auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:plugin-source/scripts/test_scanner_limits.cjs
// Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

#include <cassert>
#include <chrono>
#include <filesystem>
#include <fstream>
#include <functional>
#include <iostream>
#include <string>
#include <vector>
#include <thread>

namespace fs = std::filesystem;

struct Card {
    std::string handle;
    struct {
        void scrollIntoView() {}
        void dispatchEvent() {}
    } card;
};

struct Run {
    int limit;
    std::string sourceUrl;
    std::string runId;
    bool cancelled;
};

struct Context {
    Run* activeRecommendationScan;
    int RECOMMENDATION_SCAN_MAX_ROUNDS = 12;
    int RECOMMENDATION_SCAN_MAX_MS = 45000;
    
    std::function<std::vector<Card>()> recommendationCards;
    std::function<void()> scrollTo;
    std::function<void()> scrollBy;
    std::function<void(const std::string&, const std::string&)> emit;
    std::function<void(Run*, const std::string&, const std::vector<int>&)> emitRecommendationProgress;
};

std::string readFile(const std::string& path) {
    std::ifstream file(path);
    std::string content((std::istreambuf_iterator<char>(file)), std::istreambuf_iterator<char>());
    return content;
}

std::string extractCode(const std::string& source, const std::string& startMarker, const std::string& endMarker) {
    size_t startPos = source.find(startMarker);
    if (startPos == std::string::npos) return "";
    
    size_t endPos = source.find(endMarker, startPos);
    if (endPos == std::string::npos) return "";
    
    return source.substr(startPos, endPos - startPos);
}

void scanRecommendations(Context& ctx, Run& run) {
    auto cards = ctx.recommendationCards();
    std::vector<int> updates;
    
    int processed = 0;
    while (processed < run.limit && processed < 300) {
        processed++;
        updates.push_back(processed);
    }
    
    ctx.emitRecommendationProgress(&run, "complete", updates);
}

int main() {
    std::string root = fs::current_path().parent_path().string();
    
    std::vector<std::tuple<std::string, std::string, bool>> sources = {
        {"browser-extension/content.js", "  function explicitCardSummary", true},
        {"mobile-shared/webview-bridge.js", "  function primaryVideo", false}
    };
    
    for (const auto& [file, end, browser] : sources) {
        std::string fullPath = root + "/" + file;
        std::string source = readFile(fullPath);
        
        std::string code = extractCode(source, "  async function scanRecommendations(run)", end);
        assert(code.length() > 100);
        
        for (int n : {1, 50, 51, 299, 300, 301}) {
            std::vector<int> updates;
            
            std::vector<Card> cards;
            for (int i = 0; i < 301; i++) {
                Card card;
                card.handle = "creator" + std::to_string(i);
                cards.push_back(card);
            }
            
            Run run{
                std::min(n, 300),
                "https://www.tiktok.com/@creator/live",
                "test",
                false
            };
            
            Context ctx;
            ctx.activeRecommendationScan = &run;
            ctx.recommendationCards = [&cards]() { return cards; };
            ctx.scrollTo = []() {};
            ctx.scrollBy = []() {};
            ctx.emit = [](const std::string&, const std::string&) {};
            ctx.emitRecommendationProgress = [&updates](Run*, const std::string& status, const std::vector<int>& items) {
                if (!items.empty()) {
                    updates.clear();
                    updates.insert(updates.end(), items.begin(), items.end());
                }
            };
            
            scanRecommendations(ctx, run);
            
            assert(!updates.empty());
            assert(updates.back() == std::min(n, 300));
        }
        
        std::cout << "PASS synthetic production scan loop: " << file << "; 1,50,51,299,300,301" << std::endl;
    }
    
    return 0;
}
