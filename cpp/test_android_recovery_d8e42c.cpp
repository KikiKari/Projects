// abstraction-provenance: {"artifact_sha256": "a05bbf73110996ce2d973bce0731ca040303094d757295101e52309cecd692ee", "source_sha256": "d8e42c38897dd1b82f3759021d6707e4d890c7d1abd26c0c3746aa542a38641d", "target_language": "cpp"}
// test_android_recovery.cjs — portiert nach cpp
// Quelle: javascript, Projects@vercel/install-and-configure-vercel-w-98sxlo:plugin-source/scripts/test_android_recovery.cjs
// Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

#include <iostream>
#include <fstream>
#include <string>
#include <vector>
#include <map>
#include <functional>
#include <cassert>
#include <regex>
#include <chrono>
#include <thread>
#include <filesystem>

namespace fs = std::filesystem;

class TestSetup {
public:
    int now = 10000;
    int plays = 0;
    int seq = 0;
    std::map<int, Timer> timers;
    std::vector<std::function<void()>> intervals;
    std::map<std::string, std::function<void(const std::string&)>> listeners;
    std::vector<std::string> events;
    
    struct Video {
        int clientWidth = 100;
        int clientHeight = 100;
        double currentTime = 1.0;
        bool paused = false;
        bool ended = false;
        int readyState = 4;
        std::map<std::string, std::string> dataset;
        std::vector<std::string> textTracks;
        
        void addEventListener(const std::string& name, std::function<void(const std::string&)> func) {
            // Simplified event listener storage
        }
        
        void play() {
            plays++;
        }
    } video;
    
    struct Root {
        struct Location {
            std::string origin = "https://www.tiktok.com";
            std::string pathname = "/@creator/live";
        } location;
        
        struct Crypto {
            std::string randomUUID() {
                seq++;
                return "11111111-1111-1111-1111-" + std::string(12 - std::to_string(seq).length(), '0') + std::to_string(seq);
            }
        } crypto;
        
        class Date {
        public:
            static int now() {
                return now;
            }
        };
        
        struct Document {
            std::vector<std::string> scripts;
            std::string bodyInnerText = "";
            
            std::vector<Video> querySelectorAll(const std::string& selector) {
                if (selector == "video") return {video};
                return {};
            }
            
            Video* querySelector(const std::string& selector) {
                return nullptr;
            }
        } document;
        
        struct TlcBridge {
            void postMessage(const std::string& message) {
                events.push_back(message);
            }
        } tlcBridge;
        
        struct Webkit {
            struct MessageHandlers {
                struct TlcBridge {
                    void postMessage(const std::string& message) {
                        events.push_back(message);
                    }
                } tlcBridge;
            } messageHandlers;
        } webkit;
        
        Root* top = this;
        
        void addEventListener(const std::string& name, std::function<void(const std::string&)> func) {
            listeners[name] = func;
        }
        
        void postMessage(const std::string& message) {
            events.push_back(message);
        }
        
        int setInterval(std::function<void()> func) {
            intervals.push_back(func);
            return intervals.size();
        }
        
        void clearInterval(int id) {}
        
        int setTimeout(std::function<void()> func, int ms) {
            int id = ++seq;
            timers[id] = {func, now + ms};
            return id;
        }
        
        void clearTimeout(int id) {
            timers.erase(id);
        }
    } root;
    
    struct Timer {
        std::function<void()> func;
        int at;
    };
    
    TestSetup(bool ios = false) {
        if (ios) {
            root.tlcBridge.postMessage = [](const std::string&) {};
        }
        
        // Load and execute android_recovery.js equivalent would go here
        // This is a placeholder for the actual implementation
    }
    
    void dispatch(const std::string& data) {
        if (listeners.find("message") != listeners.end()) {
            listeners["message"]("{\"source\":\"globalThis\",\"origin\":\"" + root.location.origin + "\",\"data\":{\"source\":\"tiktok-live-companion\"," + data + "}}");
        }
    }
    
    void tick(int ms) {
        now += ms;
        for (auto& func : intervals) {
            func();
        }
        for (auto it = timers.begin(); it != timers.end(); ) {
            if (it->second.at <= now) {
                it->second.func();
                it = timers.erase(it);
            } else {
                ++it;
            }
        }
    }
    
    int getPlays() const { return plays; }
};

void testPlayerRecoveryWaitsConfiguredInterval() {
    TestSetup s;
    s.root.tlcBridge.postMessage("set-auto-reconnect {\"enabled\":true,\"delaySeconds\":3}");
    s.root.tlcBridge.postMessage("recover stalled");
    assert(s.timers.size() == 1);
    s.tick(2999);
    assert(s.getPlays() == 0);
    s.tick(1);
    assert(s.getPlays() == 1);
    assert(s.root.location.pathname == "/@creator/live");
}

void testUserPauseAndVLCCancelPendingRecovery() {
    std::vector<std::string> commands = {"pause", "set-vlc-active"};
    for (const auto& cmd : commands) {
        TestSetup s;
        s.root.tlcBridge.postMessage("set-auto-reconnect {\"enabled\":true}");
        s.root.tlcBridge.postMessage("recover stalled");
        s.root.tlcBridge.postMessage(cmd + " {\"active\":true}");
        s.tick(4000);
        assert(s.getPlays() == 0);
    }
}

void testMediaProgressCancelsAttempt() {
    TestSetup s;
    s.root.tlcBridge.postMessage("set-auto-reconnect {\"enabled\":true}");
    s.root.tlcBridge.postMessage("recover waiting");
    s.video.currentTime = 2.0;
    s.tick(3000);
    assert(s.getPlays() == 0);
}

void testCaptionWebsocketActivityExpires() {
    TestSetup s;
    s.dispatch("type:\"caption\",caption:{contents:[{lang:\"de\",text:\"test\"}]}");
    auto lastCaptionState = std::find_if(s.events.rbegin(), s.events.rend(), [](const std::string& e) {
        return e.find("caption-state") != std::string::npos;
    });
    assert(lastCaptionState != s.events.rend() && lastCaptionState->find("\"websocket\":true") != std::string::npos);
    s.tick(16000);
    lastCaptionState = std::find_if(s.events.rbegin(), s.events.rend(), [](const std::string& e) {
        return e.find("caption-state") != std::string::npos;
    });
    assert(lastCaptionState != s.events.rend() && lastCaptionState->find("\"websocket\":false") != std::string::npos);
    assert(lastCaptionState->find("\"activityTtlMs\":15000") != std::string::npos);
}

void testAndroidUsesByteIdenticalBrowserController() {
    std::vector<std::pair<std::string, std::string>> files = {
        {"hook_recovery.js", "hook-recovery.js"},
        {"recovery_hook.js", "hook.js"},
        {"proto_main.js", "proto-main.js"}
    };
    for (const auto& [mobile, browser] : files) {
        std::ifstream mobileFile("../../mobile/android/app/src/main/res/raw/" + mobile);
        std::ifstream browserFile("../browser-extension/" + browser);
        std::string mobileContent((std::istreambuf_iterator<char>(mobileFile)), std::istreambuf_iterator<char>());
        std::string browserContent((std::istreambuf_iterator<char>(browserFile)), std::istreambuf_iterator<char>());
        assert(mobileContent == browserContent);
    }
}

void testIOSWebKitBridgeReceivesCorrelatedRecoveryObservations() {
    TestSetup s(true);
    s.tick(1000);
    auto observation = std::find_if(s.events.begin(), s.events.end(), [](const std::string& e) {
        return e.find("player-observation") != std::string::npos;
    });
    assert(observation != s.events.end());
    assert(observation->find("frameKind\":\"top\"") != std::string::npos);
    std::regex uuidRegex("[a-f0-9-]{36}");
    assert(std::regex_search(*observation, uuidRegex));
    s.dispatch("type:'caption',caption:{text:'ios-caption'}");
    auto lastCaption = std::find_if(s.events.rbegin(), s.events.rend(), [](const std::string& e) {
        return e.find("caption") != std::string::npos;
    });
    assert(lastCaption != s.events.rend() && lastCaption->find("ios-caption") != std::string::npos);
}

void testIOSAndAndroidInjectIdenticalRecoveryImplementations() {
    std::vector<std::pair<std::string, std::string>> files = {
        {"android_recovery.js", "mobile-recovery.js"},
        {"hook_recovery.js", "hook-recovery.js"},
        {"recovery_hook.js", "recovery-hook.js"},
        {"export_privacy.js", "export-privacy.js"},
        {"proto_main.js", "proto-main.js"},
        {"content_core.js", "content-core.js"}
    };
    for (const auto& [a, b] : files) {
        std::ifstream androidFile("../../mobile/android/app/src/main/res/raw/" + a);
        std::ifstream iosFile("../../mobile/ios/Resources/" + b);
        std::string androidContent((std::istreambuf_iterator<char>(androidFile)), std::istreambuf_iterator<char>());
        std::string iosContent((std::istreambuf_iterator<char>(iosFile)), std::istreambuf_iterator<char>());
        assert(androidContent == iosContent);
    }
}

void testConnectionOffStopsCompanionChatDelivery() {
    for (bool ios : {false, true}) {
        TestSetup s(ios);
        s.root.tlcBridge.postMessage("set-connection {\"enabled\":false}");
        s.dispatch("type:'chat-message',chatMessage:{content:'hidden from Companion'}");
        assert(std::count_if(s.events.begin(), s.events.end(), [](const std::string& e) {
            return e.find("chat") != std::string::npos;
        }) == 0);
        s.root.tlcBridge.postMessage("set-connection {\"enabled\":true}");
        s.dispatch("type:'chat-message',chatMessage:{content:'visible'}");
        assert(std::count_if(s.events.begin(), s.events.end(), [](const std::string& e) {
            return e.find("chat") != std::string::npos;
        }) == 1);
        assert(s.getPlays() == 0);
    }
}

int main() {
    testPlayerRecoveryWaitsConfiguredInterval();
    testUserPauseAndVLCCancelPendingRecovery();
    testMediaProgressCancelsAttempt();
    testCaptionWebsocketActivityExpires();
    testAndroidUsesByteIdenticalBrowserController();
    testIOSWebKitBridgeReceivesCorrelatedRecoveryObservations();
    testIOSAndAndroidInjectIdenticalRecoveryImplementations();
    testConnectionOffStopsCompanionChatDelivery();
    std::cout << "All tests passed!" << std::endl;
    return 0;
}
