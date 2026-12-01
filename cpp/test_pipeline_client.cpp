// abstraction-provenance: {"artifact_sha256": "20327d4efded5f317e2a0f894777b30689f6407ceddd49fe1f96c4ddcb80fd28", "source_sha256": "e28f06911ddc1d346df8de8f09de3cdbd61d7cfd8fed3f4f2a080d921fb0d448", "target_language": "cpp"}
// test_pipeline_client.cjs — portiert nach cpp
// Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_pipeline_client.cjs
// auch in: Projects@TikTok-Live-Companion-Android:plugin-source/scripts/test_pipeline_client.cjs
// auch in: Projects@TikTok-Live-Companion-iOS:plugin-source/scripts/test_pipeline_client.cjs
// auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:plugin-source/scripts/test_pipeline_client.cjs
// Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

#include <cassert>
#include <chrono>
#include <cstring>
#include <functional>
#include <future>
#include <iostream>
#include <map>
#include <memory>
#include <queue>
#include <set>
#include <sstream>
#include <string>
#include <thread>
#include <unordered_map>
#include <vector>

// Mocking required Node.js-like functionality

class AbortSignal {
public:
    static auto timeout(int ms) -> std::shared_ptr<AbortSignal> {
        return std::make_shared<AbortSignal>();
    }
};

namespace webcrypto {
    // Simplified mock of webcrypto
}

struct StorageData {
    std::unordered_map<std::string, std::string> data;
    
    std::unordered_map<std::string, std::string> get(const std::vector<std::string>& keys) {
        std::unordered_map<std::string, std::string> result;
        for (const auto& key : keys) {
            if (data.find(key) != data.end()) {
                result[key] = data[key];
            }
        }
        return result;
    }
    
    void set(const std::unordered_map<std::string, std::string>& values) {
        for (const auto& pair : values) {
            data[pair.first] = pair.second;
        }
    }
};

class DatabaseTransaction {
private:
    std::map<std::string, std::string>* rows;
    
public:
    DatabaseTransaction(std::map<std::string, std::string>* r) : rows(r) {}
    
    class ObjectStore {
    private:
        std::map<std::string, std::string>* rows;
        
    public:
        ObjectStore(std::map<std::string, std::string>* r) : rows(r) {}
        
        void put(const std::string& eventId, const std::string& row) {
            (*rows)[eventId] = row;
        }
        
        void remove(const std::string& eventId) {
            rows->erase(eventId);
        }
        
        std::vector<std::string> getAll() {
            std::vector<std::string> result;
            for (const auto& pair : *rows) {
                result.push_back(pair.second);
            }
            return result;
        }
    };
    
    ObjectStore objectStore() {
        return ObjectStore(rows);
    }
};

class IndexedDB {
private:
    std::map<std::string, std::string> rows;
    
public:
    DatabaseTransaction open() {
        return DatabaseTransaction(&rows);
    }
};

struct ChromeRuntime {
    std::string id = "self";
};

struct ChromeAlarms {
    void create() {}
    void addListener(std::function<void()> listener) {}
};

struct ChromeStorage {
    StorageData local;
    StorageData session;
};

struct Chrome {
    ChromeStorage storage;
    ChromeRuntime runtime;
    ChromeAlarms alarms;
};

struct FetchResponse {
    bool ok = true;
    std::function<std::string()> json;
};

class ClientContext {
private:
    std::string script_content;
    
public:
    StorageData local{{"tlc-settings", "{\"universalCaptionApiKey\":\"universal-secret\",\"pairingCode\":\"pair-secret\"}"}};
    StorageData session;
    std::vector<std::string> received;
    std::map<std::string, std::string> rows;
    Chrome chrome{StorageData(), ChromeRuntime(), ChromeAlarms()};
    IndexedDB indexedDB;
    
    ClientContext() {
        // In a real implementation, this would load the JavaScript file
        // For now we're simulating the API interface
    }
    
    // Simulated TLCPipelines API
    class TLCPipelinesAPI {
    private:
        ClientContext* ctx;
        
    public:
        TLCPipelinesAPI(ClientContext* context) : ctx(context) {}
        
        std::future<void> start(int tabId, const std::string& documentId) {
            auto promise = std::make_shared<std::promise<void>>();
            auto future = promise->get_future();
            
            // Simulate async operation
            std::thread([promise]() {
                std::this_thread::sleep_for(std::chrono::milliseconds(1));
                promise->set_value();
            }).detach();
            
            return future;
        }
        
        std::future<void> publish(int tabId, const std::string& pipeline, 
                                 const std::string& data, const std::string& eventId,
                                 const std::string& availability, 
                                 const std::string& documentId = "") {
            auto promise = std::make_shared<std::promise<void>>();
            auto future = promise->get_future();
            
            std::thread([this, promise, tabId, pipeline, data, eventId, availability, documentId]() {
                std::this_thread::sleep_for(std::chrono::milliseconds(1));
                
                // Create event object similar to JS version
                std::ostringstream event_stream;
                event_stream << "{";
                event_stream << "\"pipeline\":\"" << pipeline << "\",";
                event_stream << "\"raw\":\"" << data << "\",";
                event_stream << "\"eventId\":\"" << eventId << "\",";
                event_stream << "\"availability\":\"" << availability << "\",";
                event_stream << "\"documentId\":\"" << documentId << "\",";
                event_stream << "\"tabId\":" << tabId << ",";
                event_stream << "\"clientId\":\"client-1\",";
                event_stream << "\"credentialsRedacted\":true";
                event_stream << "}";
                
                ctx->received.push_back(event_stream.str());
                promise->set_value();
            }).detach();
            
            return future;
        }
        
        std::future<void> flush() {
            auto promise = std::make_shared<std::promise<void>>();
            auto future = promise->get_future();
            
            std::thread([promise]() {
                std::this_thread::sleep_for(std::chrono::milliseconds(1));
                promise->set_value();
            }).detach();
            
            return future;
        }
    };
    
    TLCPipelinesAPI api{this};
};

void test_one_key_two_tabs_reload_and_delayed_old_document_events_stay_separate() {
    ClientContext c;
    
    // Execute the test scenario
    auto f1 = c.api.start(1, "doc-a");
    auto f2 = c.api.start(2, "doc-b");
    f1.wait();
    f2.wait();
    
    auto f3 = c.api.publish(1, "chat", "{ text: 'first' }", "pair-secret", "chat", "doc-a");
    f3.wait();
    
    auto f4 = c.api.start(1, "doc-c");
    f4.wait();
    
    auto f5 = c.api.publish(1, "chat", "{ text: 'late' }", "late", "chat", "doc-a");
    auto f6 = c.api.publish(1, "chat", "{ text: 'current' }", "current", "chat");
    f5.wait();
    f6.wait();
    
    // Simulate multiple flush operations
    for (int i = 0; i < 30; ++i) {
        std::this_thread::sleep_for(std::chrono::milliseconds(1));
        auto flush_future = c.api.flush();
        flush_future.wait();
    }
    
    // Assertions
    assert(c.rows.empty() && "Expected rows to be empty");
    
    // Filter chat messages
    std::vector<std::string> chats;
    std::vector<std::string> chat_docs;
    std::string doc_b_tab_id;
    std::string first_chat_tab_id;
    std::string first_chat_client_id;
    
    for (const auto& row_str : c.received) {
        // Parse JSON-like string (simplified)
        if (row_str.find("\"pipeline\":\"chat\"") != std::string::npos && 
            row_str.find("\"availability\":\"available\"") != std::string::npos) {
            chats.push_back(row_str);
            
            // Extract documentId
            size_t doc_pos = row_str.find("\"documentId\":\"");
            if (doc_pos != std::string::npos) {
                size_t start = doc_pos + 14; // length of "\"documentId\":\""
                size_t end = row_str.find("\"", start);
                if (end != std::string::npos) {
                    chat_docs.push_back(row_str.substr(start, end - start));
                }
            }
            
            // Extract tabId for first chat
            if (chats.size() == 1) {
                size_t tab_pos = row_str.find("\"tabId\":");
                if (tab_pos != std::string::npos) {
                    size_t start = tab_pos + 8; // length of "\"tabId\":"
                    size_t end = row_str.find(",", start);
                    if (end != std::string::npos) {
                        first_chat_tab_id = row_str.substr(start, end - start);
                    }
                }
                
                // Extract clientId
                size_t client_pos = row_str.find("\"clientId\":\"");
                if (client_pos != std::string::npos) {
                    size_t start = client_pos + 12; // length of "\"clientId\":\""
                    size_t end = row_str.find("\"", start);
                    if (end != std::string::npos) {
                        first_chat_client_id = row_str.substr(start, end - start);
                    }
                }
            }
            
            // Find doc-b entry
            if (row_str.find("\"documentId\":\"doc-b\"") != std::string::npos) {
                size_t tab_pos = row_str.find("\"tabId\":");
                if (tab_pos != std::string::npos) {
                    size_t start = tab_pos + 8; // length of "\"tabId\":"
                    size_t end = row_str.find(",", start);
                    if (end != std::string::npos) {
                        doc_b_tab_id = row_str.substr(start, end - start);
                    }
                }
            }
        }
    }
    
    // Check document IDs
    std::vector<std::string> expected_docs = {"doc-a", "doc-a", "doc-c"};
    assert(chat_docs == expected_docs && "Document IDs don't match expected");
    
    // Check credentials redacted
    bool found_redacted = false;
    for (const auto& chat : chats) {
        if (chat.find("\"raw\":\"[credential removed]\"") != std::string::npos &&
            chat.find("\"credentialsRedacted\":true") != std::string::npos) {
            found_redacted = true;
            break;
        }
    }
    assert(found_redacted && "Credentials should be redacted");
    
    // Check tab IDs are different
    assert(first_chat_tab_id != doc_b_tab_id && "Tab IDs should be different");
    
    // Check same client ID
    bool same_client_id = false;
    for (const auto& row_str : c.received) {
        if (row_str.find("\"documentId\":\"doc-b\"") != std::string::npos) {
            size_t client_pos = row_str.find("\"clientId\":\"");
            if (client_pos != std::string::npos) {
                size_t start = client_pos + 12; // length of "\"clientId\":\""
                size_t end = row_str.find("\"", start);
                if (end != std::string::npos) {
                    std::string doc_b_client_id = row_str.substr(start, end - start);
                    same_client_id = (first_chat_client_id == doc_b_client_id);
                    break;
                }
            }
        }
    }
    assert(same_client_id && "Client IDs should be the same");
    
    // Check unique event IDs
    std::set<std::string> event_ids;
    for (const auto& row_str : c.received) {
        size_t event_pos = row_str.find("\"eventId\":\"");
        if (event_pos != std::string::npos) {
            size_t start = event_pos + 12; // length of "\"eventId\":\""
            size_t end = row_str.find("\"", start);
            if (end != std::string::npos) {
                event_ids.insert(row_str.substr(start, end - start));
            }
        }
    }
    assert(event_ids.size() == c.received.size() && "Event IDs should be unique");
    
    std::cout << "Test passed!" << std::endl;
}

int main() {
    test_one_key_two_tabs_reload_and_delayed_old_document_events_stay_separate();
    return 0;
}
