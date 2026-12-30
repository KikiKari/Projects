// abstraction-provenance: {"artifact_sha256": "95dea14125c5ddf7fad9665518d96b7a2f014a411b53e4bb193a1784b9f81723", "source_sha256": "6f37af17fe377136e402f0aac2f480c9111ea1ae62877a98194b7e77c1f4a3e1", "target_language": "cpp"}
// gateway_transport.py — portiert nach cpp
// Quelle: python, OpenClaw@gateway1:skills/script-abstractions-manager/scripts/gateway_transport.py
// Erzeugt: 2026-12-30 durch ABSTRACTIONS_MANAGER.py

#include <nlohmann/json.hpp>
#include <curl/curl.h>
#include <filesystem>
#include <fstream>
#include <iostream>
#include <regex>
#include <chrono>
#include <thread>
#include <uuid/uuid.h>
#include <functional>
#include <stdexcept>
#include <string>
#include <vector>
#include <map>
#include <set>
#include <optional>
#include <cctype>
#include <algorithm>

namespace gateway_transport {

using json = nlohmann::json;
namespace fs = std::filesystem;
using Clock = std::chrono::steady_clock;
using TimePoint = Clock::time_point;
using Seconds = std::chrono::seconds;

class TransportUnresolved : public std::runtime_error {
public:
    explicit TransportUnresolved(const std::string& msg) : std::runtime_error(msg) {}
};

static const std::set<std::string> FAILURE_REASONS = {
    "provider_billing", "provider_authentication", "provider_permission",
    "provider_rate_limit", "provider_invalid_request", "provider_model_unavailable", "provider_server_error",
    "provider_timeout", "provider_transport", "provider_invalid_response", "provider_http_error",
    "provider_response_too_large", "provider_invalid_json", "provider_missing_fields",
    "provider_incomplete_finish", "provider_empty_content", "provider_usage_limit",
    "worker_failed", "worker_input_or_system", "worker_invalid_job", "worker_node_mismatch",
    "worker_credential_missing", "worker_invalid_settings", "worker_response_too_large", "worker_exit_nonzero",
    "worker_unavailable", "worker_job_already_admitted", "worker_capacity", "node_process_restarted",
    "worker_invalid_response", "source_correction_unsupported", "source_correction_source_hash_mismatch",
    "source_correction_corrected_hash_mismatch", "source_correction_rejected"
};

std::string failure_reason(const json& status) {
    if (!status.is_object()) return "unspecified";
    auto it = status.find("reason");
    if (it != status.end() && it->is_string() && FAILURE_REASONS.count(*it)) {
        return *it;
    }
    return "unspecified";
}

json safe_diagnostics(const json& status) {
    json result = json::array();
    if (!status.is_object()) return result;
    auto it = status.find("diagnostics");
    if (it == status.end() || !it->is_array()) return result;
    
    static const std::regex model_regex(R"([A-Za-z0-9_.:/-]{1,160})");
    static const std::set<std::string> providers = {"openai", "openrouter", "ollama", "docker"};
    
    int count = 0;
    for (const auto& item : *it) {
        if (count >= 48) break;
        if (!item.is_object()) continue;
        
        auto model_it = item.find("model");
        auto provider_it = item.find("provider");
        auto reason_it = item.find("reason");
        
        if (model_it == item.end() || !model_it->is_string() ||
            provider_it == item.end() || !provider_it->is_string() ||
            reason_it == item.end() || !reason_it->is_string()) {
            continue;
        }
        
        const std::string& model = *model_it;
        const std::string& provider = *provider_it;
        const std::string& reason = *reason_it;
        
        if (!std::regex_match(model, model_regex) ||
            !providers.count(provider) ||
            !FAILURE_REASONS.count(reason)) {
            continue;
        }
        
        json detail = {{"model", model}, {"provider", provider}, {"reason", reason}};
        auto code_it = item.find("http_status");
        if (code_it != item.end() && code_it->is_number_integer()) {
            int code = *code_it;
            if (code >= 100 && code <= 599) detail["http_status"] = code;
        }
        result.push_back(detail);
        ++count;
    }
    return result;
}

void log_diagnostics(const std::string& node, const json& status) {
    static const std::set<std::string> valid_nodes = {"node1", "node2", "node3", "node4", "node5", "node6"};
    if (!valid_nodes.count(node)) return;
    
    for (const auto& item : safe_diagnostics(status)) {
        std::cerr << "provider_detail node=" << node
                  << " model=" << item.value("model", "")
                  << " provider=" << item.value("provider", "")
                  << " reason=" << item.value("reason", "")
                  << " http=" << item.value("http_status", 0) << std::endl;
    }
}

std::string gateway_token() {
    const char* env_token = std::getenv("OPENCLAW_GATEWAY_TOKEN");
    if (env_token) {
        std::string token = env_token;
        token.erase(0, token.find_first_not_of(" \t\n\r"));
        token.erase(token.find_last_not_of(" \t\n\r") + 1);
        if (!token.empty()) return token;
    }
    
    fs::path config_path;
    const char* env_config = std::getenv("OPENCLAW_CONFIG_PATH");
    if (env_config) {
        config_path = env_config;
    } else {
        const char* home = std::getenv("HOME");
        if (home) config_path = fs::path(home) / ".openclaw" / "openclaw.json";
    }
    
    if (config_path.empty()) return "";
    
    try {
        std::ifstream file(config_path);
        if (!file) return "";
        json config = json::parse(file);
        auto gateway = config.find("gateway");
        if (gateway == config.end() || !gateway->is_object()) return "";
        auto auth = gateway->find("auth");
        if (auth == gateway->end() || !auth->is_object()) return "";
        auto token_it = auth->find("token");
        if (token_it == auth->end() || !token_it->is_string()) return "";
        std::string token = *token_it;
        token.erase(0, token.find_first_not_of(" \t\n\r"));
        token.erase(token.find_last_not_of(" \t\n\r") + 1);
        if (token.empty() || token.rfind("${", 0) == 0) return "";
        return token;
    } catch (...) {
        return "";
    }
}

// HTTP Client Interface
class HttpClient {
public:
    virtual ~HttpClient() = default;
    virtual std::string post(const std::string& url, const std::string& payload,
                             const std::map<std::string, std::string>& headers,
                             long timeout_seconds) = 0;
};

// libcurl implementation
class CurlHttpClient : public HttpClient {
public:
    std::string post(const std::string& url, const std::string& payload,
                     const std::map<std::string, std::string>& headers,
                     long timeout_seconds) override {
        CURL* curl = curl_easy_init();
        if (!curl) throw TransportUnresolved("Failed to initialize curl");
        
        std::string response;
        struct curl_slist* header_list = nullptr;
        
        for (const auto& [key, value] : headers) {
            header_list = curl_slist_append(header_list, (key + ": " + value).c_str());
        }
        
        curl_easy_setopt(curl, CURLOPT_URL, url.c_str());
        curl_easy_setopt(curl, CURLOPT_POSTFIELDS, payload.c_str());
        curl_easy_setopt(curl, CURLOPT_POSTFIELDSIZE, payload.size());
        curl_easy_setopt(curl, CURLOPT_HTTPHEADER, header_list);
        curl_easy_setopt(curl, CURLOPT_WRITEFUNCTION, write_callback);
        curl_easy_setopt(curl, CURLOPT_WRITEDATA, &response);
        curl_easy_setopt(curl, CURLOPT_TIMEOUT, timeout_seconds);
        curl_easy_setopt(curl, CURLOPT_FOLLOWLOCATION, 1L);
        curl_easy_setopt(curl, CURLOPT_MAXREDIRS, 5L);
        curl_easy_setopt(curl, CURLOPT_NOSIGNAL, 1L);
        
        CURLcode res = curl_easy_perform(curl);
        long http_code = 0;
        curl_easy_getinfo(curl, CURLINFO_RESPONSE_CODE, &http_code);
        
        curl_slist_free_all(header_list);
        curl_easy_cleanup(curl);
        
        if (res != CURLE_OK) {
            throw TransportUnresolved("CURL error: " + std::string(curl_easy_strerror(res)));
        }
        if (http_code < 200 || http_code >= 300) {
            throw TransportUnresolved("HTTP error: " + std::to_string(http_code));
        }
        return response;
    }
    
private:
    static size_t write_callback(void* contents, size_t size, size_t nmemb, void* userp) {
        ((std::string*)userp)->append((char*)contents, size * nmemb);
        return size * nmemb;
    }
};

// Forward declaration for can_retry_failed (from model_phases)
bool can_retry_failed(const json& entry, const std::optional<std::string>& model_phase);

class GatewayTransport {
public:
    using SaveCallback = std::function<void(json&)>;
    using ClockFn = std::function<TimePoint()>;
    using SleepFn = std::function<void(Seconds)>;
    
    GatewayTransport(json& state, SaveCallback save, std::string url, std::string token,
                     Seconds timeout = Seconds(3900), Seconds interval = Seconds(3),
                     std::unique_ptr<HttpClient> http_client = nullptr,
                     ClockFn clock = [](){ return Clock::now(); },
                     SleepFn sleep = [](Seconds s){ std::this_thread::sleep_for(s); })
        : state_(state), save_(std::move(save)), url_(std::move(url)), token_(std::move(token)),
          timeout_(timeout), interval_(interval), clock_(std::move(clock)), sleep_(std::move(sleep)) {
        
        // Validate URL
        std::regex url_regex(R"(^(https?)://([^:/]+)(?::(\d+))?(/.*)?$)");
        std::smatch match;
        if (!std::regex_match(url_, match, url_regex)) {
            throw std::invalid_argument("invalid Gateway URL");
        }
        std::string scheme = match[1];
        std::string hostname = match[2];
        if (scheme == "http" && hostname != "127.0.0.1" && hostname != "localhost" && hostname != "::1") {
            throw std::invalid_argument("unencrypted Gateway must use loopback");
        }
        if (token_.empty() || timeout_ <= Seconds(0) || interval_ <= Seconds(0)) {
            throw std::invalid_argument("Gateway token and positive timeouts required");
        }
        
        http_client_ = http_client ? std::move(http_client) : std::make_unique<CurlHttpClient>();
    }
    
    json available() {
        json request = {{"operation", "availability"}};
        json result = request_node("node1", request);
        if (!result.is_object()) throw TransportUnresolved("invalid node availability");
        return result;
    }
    
    void release_pending() {
        auto& auftraege = state_["auftraege"];
        if (!auftraege.is_object()) return;
        for (auto& [key, entry] : auftraege.items()) {
            if (entry.is_object() && entry.contains("status") && entry.contains("job")) {
                std::string status = entry["status"];
                if (status == "completed" || status == "rejected" || status == "failed") {
                    release_entry(entry);
                }
            }
        }
    }
    
    void reject(const json& job, const std::string& reason) {
        std::string key = job.value("source_sha256", "") + ":" + job.value("target_language", "");
        auto& auftraege = state_["auftraege"];
        if (!auftraege.is_object()) return;
        auto it = auftraege.find(key);
        if (it == auftraege.end() || !it->is_object()) return;
        json& entry = *it;
        if (entry.value("status", "") != "completed") return;
        if (entry["job"].value("attempt_id", "") != job.value("attempt_id", "")) {
            throw TransportUnresolved("rejected attempt identity mismatch");
        }
        entry["status"] = "rejected";
        entry["validation_error"] = reason.substr(0, 500);
        save_(state_);
    }
    
    json operator()(const json& job) {
        if (!job.contains("source_sha256") || !job.contains("target_language") || !job.contains("selected_device_id")) {
            throw std::invalid_argument("missing source identity");
        }
        std::string key = job["source_sha256"].get<std::string>() + ":" + job["target_language"].get<std::string>();
        auto& auftraege = state_["auftraege"];
        if (!auftraege.is_object()) auftraege = json::object();
        
        json* entry_ptr = auftraege.contains(key) ? &auftraege[key] : nullptr;
        json* entry = entry_ptr;
        
        std::optional<std::string> model_phase;
        if (job.contains("model_phase") && job["model_phase"].is_string()) {
            model_phase = job["model_phase"].get<std::string>();
        }
        
        bool fresh = false;
        if (entry && entry->is_object()) {
            std::string status = entry->value("status", "");
            bool next_phase = can_retry_failed(*entry, model_phase);
            if (status == "rejected" || next_phase) {
                release_entry(*entry);
                if (!entry->value("released", false)) {
                    throw TransportUnresolved("previous attempt release is unresolved");
                }
                json previous = *entry;
                json original = job;
                original["attempt_id"] = generate_uuid();
                *entry = {
                    {"job", original},
                    {"status", "submitted"},
                    {"previous_attempts", previous.value("previous_attempts", json::array()) + json::array({
                        {
                            {"job_id", previous["job"].value("job_id", "")},
                            {"attempt_id", previous["job"].value("attempt_id", "")},
                            {"selected_node", previous["job"].value("selected_node", "")},
                            {"status", previous.value("status", "")},
                            {"model_phase", previous["job"].value("model_phase", "")},
                            {"validation_error", previous.value("validation_error", "")}
                        }
                    })}
                };
                save_(state_);
                fresh = true;
            } else {
                fresh = false;
            }
        } else {
            fresh = true;
        }
        
        if (!entry || !entry->is_object()) {
            json original = job;
            original["attempt_id"] = generate_uuid();
            *entry = {{"job", original}, {"status", "submitted"}};
            save_(state_);
        }
        
        json& original = (*entry)["job"];
        // Update caller's job reference (in C++ we return the response, caller updates)
        
        if (entry->contains("response")) {
            release_entry(original, *entry);
            return (*entry)["response"];
        }
        
        if (entry->value("status", "") == "failed") {
            throw TransportUnresolved("attempt requires reconciliation");
        }
        
        std::optional<json> status;
        if (fresh) {
            try {
                json request = {{"operation", "execute"}, {"job", original}};
                status = request_node(original["selected_node"].get<std::string>(), request,
                                      original["selected_device_id"].get<std::string>());
            } catch (const TransportUnresolved&) {
                // Request may have been accepted. Query, never resend.
            }
        }
        
        TimePoint deadline = clock_() + timeout_;
        while (true) {
            if (!status.has_value()) {
                json request = {{"operation", "status"},
                                {"job_id", original["job_id"]},
                                {"attempt_id", original["attempt_id"]}};
                status = request_node(original["selected_node"].get<std::string>(), request,
                                      original["selected_device_id"].get<std::string>());
            }
            
            if (!status->is_object()) {
                throw TransportUnresolved("attempt is not known by the node");
            }
            
            for (const std::string& k : {"job_id", "attempt_id", "selected_node", "target_language"}) {
                if ((*status)[k] != original[k]) {
                    throw TransportUnresolved("status identity mismatch");
                }
            }
            
            std::string state_str = status->value("status", "");
            if (state_str == "completed") {
                json response = status->value("response", json::object());
                if (!response.is_object() || response.value("status", "") != "ok" ||
                    response.value("job_id", "") != original["job_id"] ||
                    response.value("selected_node", "") != original["selected_node"] ||
                    response.value("target_language", "") != original["target_language"] ||
                    !response.contains("code") || !response["code"].is_string() ||
                    response["code"].get<std::string>().empty()) {
                    throw TransportUnresolved("invalid translation result");
                }
                (*entry)["response"] = response;
                (*entry)["status"] = "completed";
                save_(state_);
                log_diagnostics(original["selected_node"].get<std::string>(), response);
                release_entry(original, *entry);
                return response;
            }
            
            if (state_str == "failed" || state_str == "unknown") {
                (*entry)["status"] = state_str;
                (*entry)["failure_reason"] = failure_reason(*status);
                (*entry)["diagnostics"] = safe_diagnostics(*status);
                if (state_str == "failed") {
                    (*entry)["failed_at"] = std::time(nullptr);
                }
                save_(state_);
                log_diagnostics(original["selected_node"].get<std::string>(), *status);
                if (state_str == "failed") {
                    release_entry(original, *entry);
                }
                throw TransportUnresolved("worker_" + state_str + ":" + (*entry)["failure_reason"].get<std::string>());
            }
            
            if (state_str != "running" || clock_() >= deadline) {
                throw TransportUnresolved("attempt is unresolved");
            }
            
            sleep_(interval_);
            status.reset();
        }
    }

private:
    json& state_;
    SaveCallback save_;
    std::string url_;
    std::string token_;
    Seconds timeout_;
    Seconds interval_;
    ClockFn clock_;
    SleepFn sleep_;
    std::unique_ptr<HttpClient> http_client_;
    
    static std::string generate_uuid() {
        uuid_t uuid;
        uuid_generate_random(uuid);
        char buf[37];
        uuid_unparse_lower(uuid, buf);
        return std::string(buf);
    }
    
    json request_node(const std::string& node, const json& request, const std::string& device_id = "") {
        json payload = {{"node", node}, {"request", request}};
        if (!device_id.empty()) payload["device_id"] = device_id;
        std::string payload_str = payload.dump();
        
        std::map<std::string, std::string> headers = {
            {"Authorization", "Bearer " + token_},
            {"Content-Type", "application/json"}
        };
        
        long timeout = (node == "node4") ? 150 : 40;
        std::string response_str = http_client_->post(url_, payload_str, headers, timeout);
        
        if (response_str.size() > 4'000'000) {
            throw TransportUnresolved("response too large");
        }
        
        json data = json::parse(response_str);
        if (!data.is_object() || !data.contains("result")) {
            throw TransportUnresolved("invalid gateway response");
        }
        if (!device_id.empty() && data.value("device_id", "") != device_id) {
            throw TransportUnresolved("gateway device identity mismatch");
        }
        return data["result"];
    }
    
    void release_entry(const json& original, json& entry) {
        if (entry.value("released", false)) return;
        try {
            json request = {{"operation", "release"},
                            {"job_id", original["job_id"]},
                            {"attempt_id", original["attempt_id"]}};
            json result = request_node(original["selected_node"].get<std::string>(), request,
                                       original["selected_device_id"].get<std::string>());
            if (result.is_object() && result.value("status", "") == "released" &&
                result.value("job_id", "") == original["job_id"] &&
                result.value("attempt_id", "") == original["attempt_id"] &&
                result.value("selected_node", "") == original["selected_node"] &&
                result.value("target_language", "") == original["target_language"]) {
                entry["released"] = true;
                save_(state_);
            }
        } catch (const TransportUnresolved&) {
            // Retry cleanup later; the result is durable in manager state.
        }
    }
};

// Stub for model_phases::can_retry_failed - user must provide actual implementation
bool can_retry_failed(const json& entry, const std::optional<std::string>& model_phase) {
    // This is a placeholder. The actual implementation should be provided by the model_phases module.
    // For compilation, we return false.
    (void)entry;
    (void)model_phase;
    return false;
}

} // namespace gateway_transport
