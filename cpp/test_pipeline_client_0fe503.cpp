// abstraction-provenance: {"artifact_sha256": "a16eb0ec0af79f258d828efe9855313ac8652501cf44203bbd4a53117755dc10", "source_sha256": "0fe503378d960b547d45c597a390a046e4d115dc036760ca7ef605dec6f6f754", "target_language": "cpp"}
// test_pipeline_client.cjs — portiert nach cpp
// Quelle: javascript, Projects@vercel/install-and-configure-vercel-w-98sxlo:plugin-source/scripts/test_pipeline_client.cjs
// Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

#include <cassert>
#include <chrono>
#include <cstring>
#include <functional>
#include <future>
#include <iostream>
#include <map>
#include <memory>
#include <set>
#include <string>
#include <thread>
#include <vector>

// Mocking required classes and functions

class AbortSignal {};

class Crypto {
public:
    static Crypto& getInstance() {
        static Crypto instance;
        return instance;
    }
private:
    Crypto() {}
};

class IndexedDB {
public:
    class Database {
    public:
        class Transaction {
        public:
            class ObjectStore {
                std::map<std::string, std::map<std::string, std::string>>* rows;
            public:
                ObjectStore(std::map<std::string, std::map<std::string, std::string>>* r) : rows(r) {}

                void put(const std::map<std::string, std::string>& row) {
                    std::string eventId = row.at("eventId");
                    (*rows)[eventId] = row;
                }

                void remove(const std::string& id) {
                    rows->erase(id);
                }

                std::vector<std::map<std::string, std::string>> getAll() {
                    std::vector<std::map<std::string, std::string>> result;
                    for (const auto& pair : *rows) {
                        result.push_back(pair.second);
                    }
                    return result;
                }
            };

            ObjectStore objectStore() {
                return ObjectStore(&rows);
            }

        private:
            std::map<std::string, std::map<std::string, std::string>>& rows;
        };

        Transaction transaction() {
            return Transaction(rows);
        }

    private:
        std::map<std::string, std::map<std::string, std::string>>& rows;

    public:
        Database(std::map<std::string, std::map<std::string, std::string>>& r) : rows(r) {}
    };

    Database open() {
        return Database(rows);
    }

private:
    std::map<std::string, std::map<std::string, std::string>>& rows;

public:
    IndexedDB(std::map<std::string, std::map<std::string, std::string>>& r) : rows(r) {}
};

class Storage {
public:
    std::map<std::string, std::string> data;

    std::map<std::string, std::string> get(const std::vector<std::string>& keys) {
        std::map<std::string, std::string> result;
        for (const auto& key : keys) {
            if (data.find(key) != data.end()) {
                result[key] = data[key];
            }
        }
        return result;
    }

    void set(const std::map<std::string, std::string>& values) {
        for (const auto& pair : values) {
            data[pair.first] = pair.second;
        }
    }
};

class Chrome {
public:
    Storage local;
    Storage session;
    struct {
        std::string id = "self";
    } runtime;
    struct {
        void create() {}
        struct {
            void addListener(std::function<void()> listener) {}
        } onAlarm;
    } alarms;
};

class Context {
public:
    Crypto crypto;
    IndexedDB indexedDB;
    AbortSignal abortSignal;
    Chrome chrome;
    std::vector<std::map<std::string, std::string>> received;

    Context(IndexedDB& db, Chrome& ch) : indexedDB(db), chrome(ch) {}

    void fetch(const std::string& url, const std::string& body) {
        if (url.substr(url.length() - 7) == "/events") {
            // Simulate parsing JSON and adding to received
            std::map<std::string, std::string> row;
            // For simplicity, we'll just store the body as a string
            row["body"] = body;
            received.push_back(row);
        }
    }
};

// Placeholder for TLCPipelines API
class TLCPipelines {
public:
    Context& context;

    TLCPipelines(Context& ctx) : context(ctx) {}

    std::future<void> start(int tabId, const std::string& documentId) {
        // Simulate async operation
        return std::async(std::launch::deferred, [](){});
    }

    std::future<void> publish(int tabId, const std::string& pipeline, const std::map<std::string, std::string>& data,
                              const std::string& credential, const std::string& type, const std::string& documentId = "") {
        // Simulate async operation
        return std::async(std::launch::deferred, [](){});
    }

    std::future<void> flush() {
        // Simulate async operation
        return std::async(std::launch::deferred, [](){});
    }
};

struct ClientResult {
    TLCPipelines api;
    std::map<std::string, std::string> local;
    std::map<std::string, std::string> session;
    std::vector<std::map<std::string, std::string>> received;
    std::map<std::string, std::map<std::string, std::string>> rows;

    ClientResult(TLCPipelines& pipelines, const std::map<std::string, std::string>& l,
                 const std::map<std::string, std::string>& s,
                 const std::vector<std::map<std::string, std::string>>& r,
                 const std::map<std::string, std::map<std::string, std::string>>& rowMap)
        : api(pipelines), local(l), session(s), received(r), rows(rowMap) {}
};

ClientResult client() {
    std::map<std::string, std::string> local = {{"tlc-settings", "{\"universalCaptionApiKey\":\"universal-secret\",\"pairingCode\":\"pair-secret\"}"}};
    std::map<std::string, std::string> session;
    std::map<std::string, std::map<std::string, std::string>> rows;
    std::vector<std::map<std::string, std::string>> received;

    IndexedDB indexedDB(rows);
    Chrome chrome;
    chrome.local.data = local;
    Context context(indexedDB, chrome);
    TLCPipelines api(context);

    return ClientResult(api, local, session, received, rows);
}

void test_one_key_two_tabs_reload_and_delayed_old_document_events_stay_separate() {
    auto c = client();
    c.api.start(1, "doc-a").wait();
    c.api.start(2, "doc-b").wait();
    c.api.publish(1, "chat", {{"text", "first"}}, "pair-secret", "chat", "doc-a").wait();
    c.api.start(1, "doc-c").wait();
    c.api.publish(1, "chat", {{"text", "late"}}, "late", "chat", "doc-a").wait();
    c.api.publish(1, "chat", {{"text", "current"}}, "current", "chat").wait();

    for (int i = 0; i < 30; ++i) {
        std::this_thread::sleep_for(std::chrono::milliseconds(1));
        c.api.flush().wait();
    }

    assert(c.rows.size() == 0);

    std::vector<std::map<std::string, std::string>> chats;
    for (const auto& row : c.received) {
        if (row.at("pipeline") == "chat" && row.at("availability") == "available") {
            chats.push_back(row);
        }
    }

    std::vector<std::string> documentIds;
    for (const auto& chat : chats) {
        documentIds.push_back(chat.at("documentId"));
    }

    std::vector<std::string> expectedDocumentIds = {"doc-a", "doc-a", "doc-c"};
    assert(documentIds == expectedDocumentIds);

    assert(chats[0].at("raw") == "[credential removed]");
    assert(chats[0].at("credentialsRedacted") == "true");

    std::map<std::string, std::string> b;
    for (const auto& row : c.received) {
        if (row.at("documentId") == "doc-b") {
            b = row;
            break;
        }
    }

    assert(chats[0].at("tabId") != b.at("tabId"));
    assert(chats[0].at("clientId") == b.at("clientId"));

    std::set<std::string> eventIds;
    for (const auto& row : c.received) {
        eventIds.insert(row.at("eventId"));
    }
    assert(eventIds.size() == c.received.size());
}

int main() {
    test_one_key_two_tabs_reload_and_delayed_old_document_events_stay_separate();
    std::cout << "All tests passed!" << std::endl;
    return 0;
}
