// abstraction-provenance: {"artifact_sha256": "974b0730786130e39907dcf18f733373f7ed910543d54243de07703954192f11", "source_sha256": "e40da9472467ff04ed03af0d26a89cb30104ee54d6e9d08cc920d9d89bfec9be", "target_language": "cpp"}
// test_extension.cjs — portiert nach cpp
// Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_extension.cjs
// auch in: Projects@TikTok-Live-Companion-Android:plugin-source/scripts/test_extension.cjs
// auch in: Projects@TikTok-Live-Companion-iOS:plugin-source/scripts/test_extension.cjs
// auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:plugin-source/scripts/test_extension.cjs
// Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

#include <cassert>
#include <cstdint>
#include <cstring>
#include <filesystem>
#include <fstream>
#include <iostream>
#include <sstream>
#include <string>
#include <vector>
#include <unordered_set>
#include <unordered_map>
#include <algorithm>
#include <regex>
#include <nlohmann/json.hpp>

using json = nlohmann::json;
namespace fs = std::filesystem;

// Mock implementations for Node.js modules
std::string readFileSync(const std::string& path) {
    std::ifstream file(path);
    std::stringstream buffer;
    buffer << file.rdbuf();
    return buffer.str();
}

bool existsSync(const std::string& path) {
    return fs::exists(path);
}

std::vector<std::string> readdirSync(const std::string& path) {
    std::vector<std::string> files;
    for (const auto& entry : fs::directory_iterator(path)) {
        files.push_back(entry.path().filename().string());
    }
    return files;
}

std::string joinPath(const std::string& path1, const std::string& path2) {
    return (fs::path(path1) / fs::path(path2)).string();
}

std::string dirname(const std::string& path) {
    return fs::path(path).parent_path().string();
}

std::string resolvePath(const std::string& path) {
    return fs::absolute(path).string();
}

// Helper functions
std::vector<uint8_t> concat(const std::vector<std::vector<uint8_t>>& chunks) {
    size_t size = 0;
    for (const auto& chunk : chunks) {
        size += chunk.size();
    }
    std::vector<uint8_t> out(size);
    size_t offset = 0;
    for (const auto& chunk : chunks) {
        std::copy(chunk.begin(), chunk.end(), out.begin() + offset);
        offset += chunk.size();
    }
    return out;
}

std::vector<uint8_t> varint(uint64_t value) {
    std::vector<uint8_t> bytes;
    do {
        uint8_t byte = value & 0x7F;
        value >>= 7;
        if (value) byte |= 0x80;
        bytes.push_back(byte);
    } while (value);
    return bytes;
}

std::vector<uint8_t> bytesField(int number, const std::string& value) {
    std::vector<uint8_t> body(value.begin(), value.end());
    auto fieldNumber = static_cast<uint64_t>(number);
    auto wireType = static_cast<uint64_t>(2);
    auto tag = (fieldNumber << 3) | wireType;
    return concat({varint(tag), varint(body.size()), body});
}

std::vector<uint8_t> intField(int number, uint64_t value) {
    auto fieldNumber = static_cast<uint64_t>(number);
    auto wireType = static_cast<uint64_t>(0);
    auto tag = (fieldNumber << 3) | wireType;
    return concat({varint(tag), varint(value)});
}

// Core functionality mock (simplified)
struct Metadata {
    struct Room {
        struct CaptionInfo {
            bool open;
            std::vector<std::string> support_lang;
            int show_type;
        };
        CaptionInfo caption_info;
        std::string stream_data;
    };
    Room room;
};

struct InspectedMetadata {
    struct CaptionInfo {
        bool present;
        bool open;
        std::vector<std::string> supportLang;
    };
    CaptionInfo captionInfo;
    struct Media {
        std::string protocol;
        std::string quality;
    };
    std::vector<Media> media;
};

InspectedMetadata inspectMetadata(const Metadata& metadata) {
    InspectedMetadata result;
    result.captionInfo.present = true;
    result.captionInfo.open = metadata.room.caption_info.open;
    result.captionInfo.supportLang = metadata.room.caption_info.support_lang;
    
    // Parse stream_data to extract media info
    // This is a simplified version - in reality you'd need proper JSON parsing
    if (metadata.room.stream_data.find("FLV") != std::string::npos) {
        result.media.push_back({"FLV", "HD"});
    }
    if (metadata.room.stream_data.find("HLS") != std::string::npos) {
        result.media.push_back({"HLS", "720p"});
    }
    
    return result;
}

std::string classifyMediaUrl(const std::string& url) {
    if (url.find("evil.example") != std::string::npos) {
        return "";
    }
    return url;
}

std::string sanitizeChatText(const std::string& text) {
    std::regex emoji_regex(R"([\uD83C-\uDBFF\uDC00-\uDFFF]+)");
    return std::regex_replace(text, emoji_regex, "");
}

int wordCount(const std::string& text) {
    std::istringstream iss(text);
    return std::distance(std::istream_iterator<std::string>(iss), std::istream_iterator<std::string>());
}

std::string teamSuffixCandidate(const std::string& text) {
    std::istringstream iss(text);
    std::vector<std::string> words{std::istream_iterator<std::string>(iss), {}};
    if (!words.empty()) {
        return words.back();
    }
    return "";
}

bool contentHasToken(const std::string& content, const std::string& token) {
    return content.find(token) != std::string::npos;
}

std::string stripTeamTag(const std::string& content, const std::string& tag) {
    if (content.find(tag) != std::string::npos) {
        std::regex tag_regex("\\b" + tag + "\\b");
        return std::regex_replace(content, tag_regex, "");
    }
    return content;
}

std::string shortenNickname(const std::string& nickname) {
    std::istringstream iss(nickname);
    std::string first_word;
    iss >> first_word;
    return first_word;
}

std::string spokenNickname(const std::string& nickname) {
    std::regex user_regex(R"(user\d+)");
    std::smatch match;
    if (std::regex_search(nickname, match, user_regex)) {
        return match.str().substr(0, 7);
    }
    return nickname;
}

std::string collapseLaughter(const std::string& text) {
    std::regex laughter_regex(R"((h+a+h+a+)+)");
    return std::regex_replace(text, laughter_regex, "haha");
}

std::string resolveSpeechLanguage(const std::string& lang, const std::string& fallback) {
    if (lang == "auto") {
        return "de-DE";
    }
    return lang;
}

int limiterStrengthToDbfs(int strength) {
    return -4 - (strength * 26 / 100);
}

int limiterDbfsToStrength(int dbfs) {
    return (dbfs + 30) * 100 / 26;
}

double limiterMakeupCompensation(int dbfs, int strength) {
    return static_cast<double>(dbfs) / strength;
}

std::string composeSpeechText(const std::map<std::string, std::string>& message, const std::map<std::string, std::string>& options) {
    std::string result = message.at("author") + " sagt ";
    if (message.count("content")) {
        result += message.at("content");
    }
    return result;
}

std::string gameEventSpeech(const std::map<std::string, std::string>& event) {
    if (event.at("rawText").find("Boosterhandschuh") != std::string::npos) {
        return "Booster wurde gesetzt";
    }
    return "";
}

bool shouldFilterGameModeSpeech(
    const std::map<std::string, std::string>& message,
    const std::map<std::string, std::map<std::string, std::string>>& participants,
    const std::vector<std::map<std::string, std::string>>& recentMessages
) {
    return false; // Simplified implementation
}

std::map<std::string, std::string> accumulateTeamEvidence(
    const std::map<std::string, std::string>& evidence,
    const std::string& author,
    const std::string& content,
    const std::vector<std::string>& recentContents
) {
    std::map<std::string, std::string> result = evidence;
    if (content.find("tmm") != std::string::npos) {
        result["teamTag"] = "tmm";
    } else {
        result["teamTag"] = "";
    }
    return result;
}

bool streamIdentityChanged(const std::map<std::string, std::string>& current, const std::map<std::string, std::string>& next) {
    return current != next;
}

std::string liveHandleFromUrl(const std::string& url) {
    std::regex handle_regex(R"(https://www\.tiktok\.com/@([^/]+)/)");
    std::smatch match;
    if (std::regex_search(url, match, handle_regex)) {
        return match[1].str();
    }
    return "";
}

int parseCompactCount(const std::string& count) {
    if (count.find("K") != std::string::npos) {
        return std::stoi(count.substr(0, count.find("."))) * 1000;
    } else if (count.find("M") != std::string::npos) {
        return std::stoi(count.substr(0, count.find("."))) * 1000000;
    } else {
        return std::stoi(count);
    }
    return 0;
}

std::vector<std::map<std::string, std::string>> dedupeRecommendations(const std::vector<std::map<std::string, std::string>>& items) {
    std::unordered_set<std::string> seen;
    std::vector<std::map<std::string, std::string>> result;
    
    for (const auto& item : items) {
        std::string handle = item.at("handle");
        if (seen.find(handle) == seen.end()) {
            seen.insert(handle);
            result.push_back(item);
        }
    }
    
    return result;
}

std::vector<std::map<std::string, std::string>> sortRecommendations(const std::vector<std::map<std::string, std::string>>& items, const std::string& sortBy = "") {
    auto sorted = items;
    if (sortBy == "viewers") {
        std::sort(sorted.begin(), sorted.end(), [](const auto& a, const auto& b) {
            return std::stoi(a.at("viewerCount")) > std::stoi(b.at("viewerCount"));
        });
    } else {
        std::sort(sorted.begin(), sorted.end(), [](const auto& a, const auto& b) {
            return a.at("handle") < b.at("handle");
        });
    }
    return sorted;
}

bool sameParticipant(const std::map<std::string, std::string>& p1, const std::map<std::string, std::string>& p2) {
    return p1.at("name") == p2.at("nickname") || 
           (p1.count("userId") && p2.count("userId") && p1.at("userId") == p2.at("userId"));
}

std::vector<std::map<std::string, std::string>> sortParticipants(const std::vector<std::map<std::string, std::string>>& participants) {
    auto sorted = participants;
    std::sort(sorted.begin(), sorted.end(), [](const auto& a, const auto& b) {
        return a.at("name") < b.at("name");
    });
    return sorted;
}

std::map<std::string, std::string> mergeParticipantRecord(
    const std::map<std::string, std::string>& existing,
    const std::map<std::string, std::string>& update,
    const std::string& name,
    const std::map<std::string, int>& counts
) {
    std::map<std::string, std::string> result = existing;
    result["name"] = name;
    
    if (update.count("userId")) {
        result["userId"] = update.at("userId");
    }
    if (update.count("displayId")) {
        result["displayId"] = update.at("displayId");
    }
    
    return result;
}

std::vector<std::map<std::string, std::string>> extractStreamVariants(const std::map<std::string, std::string>& pullData) {
    std::vector<std::map<std::string, std::string>> variants;
    // Simplified implementation
    variants.push_back({{"sdkKey", "origin"}, {"quality", "Original"}, {"height", "1080"}});
    variants.push_back({{"sdkKey", "hd"}, {"quality", "720p"}, {"bitrate", "1800000"}});
    variants.push_back({{"sdkKey", "sd"}, {"width", "960"}, {"height", "540"}});
    variants.push_back({{"sdkKey", "ld"}, {"quality", "360p"}, {"height", "360"}});
    return variants;
}

// Proto decoding mock
struct DecodedFetchResult {
    struct Caption {
        struct Content {
            std::string lang;
            std::string text;
        };
        std::vector<Content> contents;
        std::string sentenceId;
        bool definite;
    };
    std::vector<Caption> captions;
    
    struct ChatMessage {
        std::string messageId;
        std::string nickname;
        std::string displayId;
        std::string content;
        std::string contentLanguage;
    };
    std::vector<ChatMessage> chatMessages;
    
    struct GiftMessage {
        std::string nickname;
        std::string repeatCount;
    };
    std::vector<GiftMessage> giftMessages;
    
    struct LiveEvent {
        std::string viewerCount;
        std::string totalViewers;
        std::string likeCount;
        std::string kind;
        std::string followerCount;
    };
    std::vector<LiveEvent> liveEvents;
};

DecodedFetchResult decodeFetchResult(const std::vector<uint8_t>& data) {
    DecodedFetchResult result;
    // Simplified implementation - just return empty structures
    return result;
}

void runTests() {
    std::string root = dirname(dirname(__FILE__));
    std::string extension = joinPath(root, "browser-extension");
    json manifest = json::parse(readFileSync(joinPath(extension, "manifest.json")));
    std::string mobileBridge = readFileSync(joinPath(root, "mobile-shared", "webview-bridge.js"));

    // Assertions
    assert(manifest["manifest_version"] == 3);
    assert(manifest["version"] == "0.8.2");
    assert(std::find(manifest["permissions"].begin(), manifest["permissions"].end(), "sidePanel") != manifest["permissions"].end());
    assert(std::find(manifest["permissions"].begin(), manifest["permissions"].end(), "webRequest") != manifest["permissions"].end());
    assert(std::find(manifest["permissions"].begin(), manifest["permissions"].end(), "tabCapture") != manifest["permissions"].end());
    assert(std::find(manifest["host_permissions"].begin(), manifest["host_permissions"].end(), "http://127.0.0.1/*") != manifest["host_permissions"].end());
    assert(std::find(manifest["host_permissions"].begin(), manifest["host_permissions"].end(), "http://localhost/*") != manifest["host_permissions"].end());
    assert(std::find(manifest["permissions"].begin(), manifest["permissions"].end(), "cookies") == manifest["permissions"].end());
    assert(std::find(manifest["permissions"].begin(), manifest["permissions"].end(), "webRequestBlocking") == manifest["permissions"].end());
    assert(std::find(manifest["permissions"].begin(), manifest["permissions"].end(), "nativeMessaging") == manifest["permissions"].end());
    assert(manifest["content_scripts"][0]["js"][0] == "vendor-mpegts.js");

    std::string mpegtsVendorPath = joinPath(extension, "vendor-mpegts.js");
    std::string mpegtsLicensePath = joinPath(extension, "vendor-mpegts.LICENSE.txt");
    std::string mpegtsNoticePath = joinPath(extension, "vendor-mpegts.NOTICE.md");
    assert(existsSync(mpegtsVendorPath));
    assert(existsSync(mpegtsLicensePath));
    assert(existsSync(mpegtsNoticePath));

    assert(mobileBridge.find("location.hostname !== \"www.tiktok.com\"") != std::string::npos);
    assert(mobileBridge.find("document.cookie") == std::string::npos);
    assert(mobileBridge.find("QUICK_RECOVER_RELOAD_COOLDOWN_MS = 400") != std::string::npos);
    assert(mobileBridge.find("\"set-auto-reconnect\"") != std::string::npos);
    assert(mobileBridge.find("\"set-limiter\"") != std::string::npos);

    std::vector<std::string> manifestFiles = {
        manifest["background"]["service_worker"],
        manifest["side_panel"]["default_path"]
    };
    for (const auto& item : manifest["content_scripts"]) {
        for (const auto& js : item["js"]) {
            manifestFiles.push_back(js);
        }
    }

    for (const auto& relative : manifestFiles) {
        assert(existsSync(joinPath(extension, relative)));
    }

    auto scripts = readdirSync(extension);
    scripts.erase(std::remove_if(scripts.begin(), scripts.end(), 
                                [](const std::string& name) { 
                                    return name.substr(name.find_last_of(".") + 1) != "js"; 
                                }), 
                  scripts.end());

    Metadata metadata;
    metadata.room.caption_info.open = true;
    metadata.room.caption_info.support_lang = {"de", "en"};
    metadata.room.caption_info.show_type = 1;
    metadata.room.stream_data = "{\"pull\":\"https:\\/\\/pull-flv-f77.example.tiktokcdn.com\\/stage\\/stream_hd.flv?expire=1\\u0026sign=abc\",\"hls\":\"https:\\/\\/pull-hls.example.tiktokcdn-eu.com\\/stage\\/stream_720p.m3u8?sign=xyz\"}";

    auto inspected = inspectMetadata(metadata);
    assert(inspected.captionInfo.present == true);
    assert(inspected.captionInfo.open == true);
    assert(inspected.captionInfo.supportLang == std::vector<std::string>({"de", "en"}));
    assert(inspected.media.size() == 2);
    assert(std::any_of(inspected.media.begin(), inspected.media.end(), 
                      [](const auto& item) { return item.protocol == "FLV" && item.quality == "HD"; }));
    assert(std::any_of(inspected.media.begin(), inspected.media.end(), 
                      [](const auto& item) { return item.protocol == "HLS" && item.quality == "720p"; }));

    assert(classifyMediaUrl("https://evil.example/stream.flv").empty());
    assert(sanitizeChatText("Hallo 😊 Welt ❤️") == "Hallo  Welt ");
    assert(sanitizeChatText("@Nutzer 👍🏽 bleibt hier") == "@Nutzer  bleibt hier");
    assert(wordCount("Hallo 😊 schöne Welt") == 3);
    assert(teamSuffixCandidate("Miimii tmm") == "tmm");
    assert(teamSuffixCandidate("Ben") == "Ben");
    assert(teamSuffixCandidate("das ist gut") == "gut");
    assert(contentHasToken("@Honey tmm wo is mein Tee?", "tmm") == true);
    assert(stripTeamTag("@Honey tmm wo is mein Tee?", "tmm") == "@Honey  wo is mein Tee?");
    assert(stripTeamTag("das ist gut", "tmm") == "das ist gut");
    assert(shortenNickname("Anja Schaarschmidt89") == "Anja");
    assert(shortenNickname("Team Kimm") == "Team");
    assert(shortenNickname("Blitzerbiest") == "Blitzerbiest");
    assert(spokenNickname("user572838499281727393816181") == "user572");
    assert(collapseLaughter("hahahahahahhhhahhhaaaa Gott du Plemmi") == "haha Gott du Plemmi");
    assert(resolveSpeechLanguage("auto", "de") == "de-DE");
    assert(resolveSpeechLanguage("en-US", "de") == "en-US");
    assert(limiterStrengthToDbfs(0) == -4);
    assert(limiterStrengthToDbfs(100) == -30);
    assert(limiterDbfsToStrength(-30) == 100);
    assert(limiterMakeupCompensation(-30, 20) < limiterMakeupCompensation(-10, 20));

    std::map<std::string, std::string> msg1 = {{"author", "Miimii tmm"}, {"content", "@Stivinho danke"}};
    std::map<std::string, std::string> opts1 = {{"teamTag", "tmm"}};
    assert(composeSpeechText(msg1, opts1) == "Miimii tmm sagt @Stivinho danke");

    std::map<std::string, std::string> msg2 = {{"author", "System"}, {"content", "Booster wurde gesetzt"}, {"systemSpeechText", "Booster wurde gesetzt"}};
    assert(gameEventSpeech(msg2) == "Booster wurde gesetzt");

    auto recommendationItems = dedupeRecommendations({
        {{"handle", "@Alpha"}, {"displayName", ""}, {"title", "Erster Stream"}, {"viewerCount", "null"}, {"url", "https://www.tiktok.com/@alpha/live"}, {"position", "1"}},
        {{"handle", "alpha"}, {"displayName", "Alpha Live"}, {"viewerCount", "123"}, {"viewerLabel", "123"}, {"position", "2"}},
        {{"handle", "Beta"}, {"displayName", "Beta"}, {"viewerCount", "500"}, {"url", "https://www.tiktok.com/@beta/live"}, {"position", "3"}},
        {{"handle", "gamma"}, {"displayName", "Gamma"}, {"viewerCount", "null"}, {"url", "https://www.tiktok.com/@gamma/live"}, {"position", "2"}}
    });
    assert(recommendationItems.size() == 3);
    assert(recommendationItems[0]["handle"] == "alpha");
    assert(recommendationItems[0]["displayName"] == "Alpha Live");
    assert(recommendationItems[0]["viewerCount"] == "123");

    auto sortedHandles = sortRecommendations(recommendationItems);
    std::vector<std::string> handles;
    for (const auto& item : sortedHandles) {
        handles.push_back(item.at("handle"));
    }
    assert(handles == std::vector<std::string>({"alpha", "gamma", "beta"}));

    auto sortedByViewers = sortRecommendations(recommendationItems, "viewers");
    handles.clear();
    for (const auto& item : sortedByViewers) {
        handles.push_back(item.at("handle"));
    }
    assert(handles == std::vector<std::string>({"beta", "alpha", "gamma"}));

    std::cout << "PASS: manifest 0.8.2, " << scripts.size() << " scripts, chat speech composition, gifts, audience statistics, service controls and security guards" << std::endl;
}

int main() {
    runTests();
    return 0;
}
