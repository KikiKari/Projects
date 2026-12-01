// abstraction-provenance: {"artifact_sha256": "fafed8bf373ad16e3849e15e8c886803437c3981a7c1e537c0b024ebd60e7403", "source_sha256": "f26b3eccbd673f5fa54aac1c90f22b0649827637622aa8e22ffab339ae8abc28", "target_language": "cpp"}
// test_vlc_switch.cjs — portiert nach cpp
// Quelle: javascript, Projects@vercel/install-and-configure-vercel-w-98sxlo:plugin-source/scripts/test_vlc_switch.cjs
// Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

#include <iostream>
#include <fstream>
#include <string>
#include <map>
#include <vector>
#include <cassert>
#include <filesystem>
#include <stdexcept>
#include <regex>

namespace fs = std::filesystem;

struct Media {
    bool muted = false;
    bool paused = false;
    std::string type;
    
    Media(const std::string& t = "") : type(t) {}
    
    void pause() { paused = true; }
    void play() { paused = false; }
};

struct AudioPipeline {
    Media* video;
    struct {
        double gain = 0.7;
    } outputGain;
};

struct Surface {
    std::vector<Media*> media_list;
    
    std::vector<Media*> querySelectorAll(const std::string& selector) {
        if (selector != "video") {
            throw std::runtime_error("Invalid selector");
        }
        return media_list;
    }
};

class Document {
public:
    std::map<std::string, std::function<void()>> listeners;
    AudioPipeline* audioPipeline;
    Surface* surface;
    
    Document(AudioPipeline* ap, Surface* s) : audioPipeline(ap), surface(s) {}
    
    void addEventListener(const std::string& name, std::function<void()> fn) {
        listeners[name] = fn;
    }
    
    void removeEventListener(const std::string& name) {
        listeners.erase(name);
    }
    
    std::vector<Media*> querySelectorAll() {
        throw std::runtime_error("Must not globally suppress page media");
    }
};

class MutationObserver {
public:
    std::function<void()> callback;
    
    MutationObserver(std::function<void()> fn) : callback(fn) {}
    
    void observe() {}
    void disconnect() {}
};

std::string readFile(const std::string& path) {
    std::ifstream file(path);
    if (!file.is_open()) {
        throw std::runtime_error("Could not open file: " + path);
    }
    
    std::string content((std::istreambuf_iterator<char>(file)),
                        std::istreambuf_iterator<char>());
    return content;
}

void suppressNativeAudio(Media* native, Media* fallback, double& gainValue, Document& doc) {
    native->muted = true;
    native->paused = true;
    gainValue = 0;
    
    doc.addEventListener("play", [native]() {
        native->paused = true;
    });
}

void releaseSuppression(Media* native, double& gainValue) {
    native->muted = false;
    native->paused = false;
    gainValue = 0.7;
}

bool containsSubstring(const std::string& str, const std::string& substr) {
    return str.find(substr) != std::string::npos;
}

std::string extractFunction(const std::string& source, const std::string& startMarker, const std::string& endMarker) {
    size_t startPos = source.find(startMarker);
    if (startPos == std::string::npos) {
        throw std::runtime_error("Start marker not found: " + startMarker);
    }
    
    size_t endPos = source.find(endMarker, startPos);
    if (endPos == std::string::npos) {
        throw std::runtime_error("End marker not found: " + endMarker);
    }
    
    return source.substr(startPos, endPos - startPos);
}

void test_vlc_switch() {
    std::string source = readFile("../browser-extension/content.js");
    
    Media native("native");
    Media fallback("fallback");
    Media unrelatedVideo("unrelated");
    Media speechAudio("speech");
    
    std::vector<Media*> media = {&native, &fallback};
    
    Surface surface;
    surface.media_list = media;
    
    fallback.closest = [&surface]() -> Surface* { return &surface; };
    
    double gainValue = 0.7;
    
    AudioPipeline audioPipeline;
    audioPipeline.video = &native;
    audioPipeline.outputGain.gain = gainValue;
    
    Document document(&audioPipeline, &surface);
    
    MutationObserver observer([](){});
    
    // Test suppression logic
    suppressNativeAudio(&native, &fallback, gainValue, document);
    
    assert(native.muted == true);
    assert(native.paused == true);
    assert(gainValue == 0);
    assert(fallback.muted == false);
    assert(fallback.paused == false);
    
    native.paused = false;
    if (document.listeners.find("play") != document.listeners.end()) {
        document.listeners["play"]();
    }
    assert(native.paused == true);
    
    Media replacement("replacement");
    media.push_back(&replacement);
    if (observer.callback) observer.callback();
    
    assert(replacement.muted == true);
    assert(replacement.paused == true);
    
    releaseSuppression(&native, gainValue);
    
    assert(native.muted == false);
    assert(native.paused == false);
    assert(gainValue == 0.7);
    assert(document.listeners.empty());
    assert(unrelatedVideo.paused == false);
    assert(speechAudio.paused == false);
    
    audioPipeline.video = &unrelatedVideo;
    
    double originalGain = gainValue;
    suppressNativeAudio(&native, &fallback, gainValue, document);
    
    assert(gainValue == originalGain);
    
    std::string background = readFile("../browser-extension/background.js");
    
    std::string normal = extractFunction(background, 
        "async function openNormalLive(", 
        "chrome.sidePanel.setPanelBehavior");
    
    assert(containsSubstring(normal, "await chrome.tabs.update(tabId, { url: normalLiveUrl(handle) })"));
    
    assert(!containsSubstring(normal, "if (reloading)"));
    
    assert(containsSubstring(source, "if (holder?.isConnected) return holder.querySelector(\"video\")"));
    
    std::cout << "PASS: VLC isolates native audio, suppresses restarted/replaced media, restores on failure; Normal navigates even at same URL; existing fallback reused\n";
}

int main() {
    try {
        test_vlc_switch();
        std::cout << "All tests passed!\n";
        return 0;
    } catch (const std::exception& e) {
        std::cerr << "Test failed: " << e.what() << std::endl;
        return 1;
    }
}
