// abstraction-provenance: {"artifact_sha256": "f3bbdebfc768b3dd4a04c0f614f7652fba4edeca6d6351e327b7078dd8beab8f", "source_sha256": "6f37af17fe377136e402f0aac2f480c9111ea1ae62877a98194b7e77c1f4a3e1", "target_language": "java"}
// gateway_transport.py — portiert nach java
// Quelle: python, OpenClaw@gateway1:skills/script-abstractions-manager/scripts/gateway_transport.py
// Erzeugt: 2026-12-06 durch ABSTRACTIONS_MANAGER.py

import java.util.*;
import java.util.regex.Pattern;
import java.net.URI;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import java.time.Duration;
import java.util.concurrent.TimeUnit;
import java.util.logging.Logger;
import java.util.logging.Level;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.node.ObjectNode;
import com.fasterxml.jackson.databind.node.ArrayNode;

// Mocking model_phases.can_retry_failed as it is an external dependency
class ModelPhases {
    public static boolean canRetryFailed(Map<String, Object> entry, String modelPhase) {
        // Implementation depends on the original Python logic
        return false; 
    }
}

class TransportUnresolved extends RuntimeException {
    public TransportUnresolved(String message) { super(message); }
    public TransportUnresolved(String message, Throwable cause) { super(message, cause); }
}

public class GatewayTransport {
    private static final Logger LOGGER = Logger.getLogger("abstractions");
    private static final Set<String> FAILURE_REASONS = Set.of(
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
    );

    private static final Pattern MODEL_PATTERN = Pattern.compile("^[A-Za-z0-9_.:/-]{1,160}$");
    private static final Set<String> PROVIDERS = Set.of("openai", "openrouter", "ollama", "docker");

    private final Map<String, Object> state;
    private final java.util.function.Consumer<Map<String, Object>> save;
    private final String url;
    private final String token;
    private final long timeout;
    private final long interval;
    private final HttpClient httpClient;
    private final ObjectMapper mapper = new ObjectMapper();

    public GatewayTransport(Map<String, Object> state, java.util.function.Consumer<Map<String, Object>> save, 
                            String url, String token, long timeout, long interval) {
        try {
            URI uri = new URI(url);
            if (!uri.getScheme().equals("http") && !uri.getScheme().equals("https")) {
                throw new IllegalArgumentException("invalid Gateway URL");
            }
            if (uri.getScheme().equals("http") && !Set.of("127.0.0.1", "localhost", "0:0:0:0:0:0:0:1").contains(uri.getHost())) {
                throw new IllegalArgumentException("unencrypted Gateway must use loopback");
            }
            if (token == null || token.trim().isEmpty() || timeout <= 0 || interval <= 0) {
                throw new IllegalArgumentException("Gateway token and positive timeouts required");
            }
        } catch (Exception e) {
            throw new IllegalArgumentException("invalid Gateway URL", e);
        }

        this.state = state;
        this.save = save;
        this.url = url;
        this.token = token.trim();
        this.timeout = timeout;
        this.interval = interval;
        this.httpClient = HttpClient.newBuilder()
                .connectTimeout(Duration.ofSeconds(10))
                .build();
    }

    private String failureReason(Map<String, Object> status) {
        Object reason = status.get("reason");
        if (reason instanceof String && FAILURE_REASONS.contains(reason)) {
            return (String) reason;
        }
        return "unspecified";
    }

    private List<Map<String, Object>> safeDiagnostics(Map<String, Object> status) {
        Object rawObj = status.get("diagnostics");
        if (!(rawObj instanceof List)) return Collections.emptyList();
        List<?> raw = (List<?>) rawObj;
        List<Map<String, Object>> result = new ArrayList<>();

        for (int i = 0; i < Math.min(raw.size(), 48); i++) {
            Object itemObj = raw.get(i);
            if (!(itemObj instanceof Map)) continue;
            Map<String, Object> item = (Map<String, Object>) itemObj;

            String model = (String) item.get("model");
            String provider = (String) item.get("provider");
            String reason = (String) item.get("reason");

            if (model == null || !MODEL_PATTERN.matcher(model).matches() ||
                !PROVIDERS.contains(provider) || !FAILURE_REASONS.contains(reason)) {
                continue;
            }

            Map<String, Object> detail = new HashMap<>();
            detail.put("model", model);
            detail.put("provider", provider);
            detail.put("reason", reason);

            Object code = item.get("http_status");
            if (code instanceof Integer) {
                int c = (Integer) code;
                if (c >= 100 && c <= 599) detail.put("http_status", c);
            }
            result.add(detail);
        }
        return result;
    }

    private void logDiagnostics(String node, Map<String, Object> status) {
        if (!Set.of("node1", "node2", "node3", "node4", "node5", "node6").contains(node)) return;
        for (Map<String, Object> item : safeDiagnostics(status)) {
            LOGGER.log(Level.WARNING, "provider_detail node={0} model={1} provider={2} reason={3} http={4}",
                    new Object[]{node, item.get("model"), item.get("provider"), item.get("reason"), item.getOrDefault("http_status", 0)});
        }
    }

    private Map<String, Object> _request(String node, Map<String, Object> request, String deviceId) {
        try {
            Map<String, Object> payloadMap = new HashMap<>();
            payloadMap.put("node", node);
            payloadMap.put("device_id", deviceId);
            payloadMap.put("request", request);
            String payload = mapper.writeValueAsString(payloadMap);

            int timeoutSec = node.equals("node4") ? 150 : 40;
            HttpRequest httpRequest = HttpRequest.newBuilder()
                    .uri(URI.create(this.url))
                    .header("Authorization", "Bearer " + this.token)
                    .header("Content-Type", "application/json")
                    .timeout(Duration.ofSeconds(timeoutSec))
                    .POST(HttpRequest.BodyPublishers.ofString(payload))
                    .build();

            HttpResponse<byte[]> response = httpClient.send(httpRequest, HttpResponse.BodyHandlers.ofByteArray());
            byte[] body = response.body();

            if (body.length > 4_000_000) {
                throw new IllegalArgumentException("response too large");
            }

            Map<String, Object> data = mapper.readValue(body, Map.class);
            if (!data.containsKey("result")) {
                throw new IllegalArgumentException("invalid gateway response");
            }
            if (deviceId != null && !deviceId.equals(data.get("device_id"))) {
                throw new IllegalArgumentException("gateway device identity mismatch");
            }

            return (Map<String, Object>) data.get("result");
        } catch (Exception e) {
            throw new TransportUnresolved("Gateway request failed", e);
        }
    }

    public Map<String, Object> available() {
        Map<String, Object> result = _request("node1", Map.of("operation", "availability"), null);
        if (!(result instanceof Map)) {
            throw new TransportUnresolved("invalid node availability");
        }
        return result;
    }

    private void _release(Map<String, Object> original, Map<String, Object> entry) {
        if (Boolean.TRUE.equals(entry.get("released"))) return;
        try {
            Map<String, Object> req = new HashMap<>();
            req.put("operation", "release");
            req.put("job_id", original.get("job_id"));
            req.put("attempt_id", original.get("attempt_id"));

            Map<String, Object> result = _request((String) original.get("selected_node"), req, (String) original.get("selected_device_id"));

            if (result instanceof Map) {
                Map<String, Object> resMap = (Map<String, Object>) result;
                if ("released".equals(resMap.get("status"))) {
                    boolean match = true;
                    for (String key : List.of("job_id", "attempt_id", "selected_node", "target_language")) {
                        if (!Objects.equals(resMap.get(key), original.get(key))) {
                            match = false;
                            break;
                        }
                    }
                    if (match) {
                        entry.put("released", true);
                        this.save.accept(this.state);
                    }
                }
            }
        } catch (TransportUnresolved e) {
            // Retry cleanup later
        }
    }

    public void releasePending() {
        Map<String, Object> auftraege = (Map<String, Object>) state.getOrDefault("auftraege", Collections.emptyMap());
        for (Map<String, Object> entry : auftraege.values()) {
            if (entry instanceof Map) {
                Map<String, Object> e = (Map<String, Object>) entry;
                String status = (String) e.get("status");
                if (Set.of("completed", "rejected", "failed").contains(status) && e.get("job") instanceof Map) {
                    _release((Map<String, Object>) e.get("job"), e);
                }
            }
        }
    }

    public void reject(Map<String, Object> job, Object reason) {
        String key = job.get("source_sha256") + ":" + job.get("target_language");
        Map<String, Object> auftraege = (Map<String, Object>) state.getOrDefault("auftraege", Collections.emptyMap());
        Map<String, Object> entry = auftraege.get(key);

        if (entry == null || !"completed".equals(entry.get("status"))) return;

        Map<String, Object> entryJob = (Map<String, Object>) entry.get("job");
        if (!Objects.equals(entryJob.get("attempt_id"), job.get("attempt_id"))) {
            throw new TransportUnresolved("rejected attempt identity mismatch");
        }

        entry.put("status", "rejected");
        String reasonStr = reason.toString();
        entry.put("validation_error", reasonStr.substring(0, Math.min(reasonStr.length(), 500)));
        this.save.accept(this.state);
    }

    public Map<String, Object> call(Map<String, Object> job) {
        if (job.get("source_sha256") == null || job.get("target_language") == null || job.get("selected_device_id") == null) {
            throw new IllegalArgumentException("missing source identity");
        }

        String key = job.get("source_sha256") + ":" + job.get("target_language");
        Map<String, Object> auftraege = (Map<String, Object>) state.computeIfAbsent("auftraege", k -> new HashMap<String, Object>());
        Map<String, Object> entry = (Map<String, Object>) auftraege.get(key);

        boolean nextPhase = ModelPhases.canRetryFailed(entry, (String) job.get("model_phase"));
        boolean isTerminal = entry != null && ("rejected".equals(entry.get("status")) || nextPhase);

        boolean fresh = false;
        if (isTerminal) {
            _release((Map<String, Object>) entry.get("job"), entry);
            if (!Boolean.TRUE.equals(entry.get("released"))) {
                throw new TransportUnresolved("previous attempt release is unresolved");
            }
            Map<String, Object> previous = new HashMap<>(entry);
            Map<String, Object> originalJob = new HashMap<>(job);
            originalJob.put("attempt_id", UUID.randomUUID().toString());

            List<Map<String, Object>> prevAttempts = (List<Map<String, Object>>) previous.getOrDefault("previous_attempts", new ArrayList<Map<String, Object>>());
            Map<String, Object> prevAttemptRecord = new HashMap<>();
            Map<String, Object> prevJob = (Map<String, Object>) previous.get("job");
            prevAttemptRecord.put("job_id", prevJob.get("job_id"));
            prevAttemptRecord.put("attempt_id", prevJob.get("attempt_id"));
            prevAttemptRecord.put("selected_node", prevJob.get("selected_node"));
            prevAttemptRecord.put("status", previous.get("status"));
            prevAttemptRecord.put("model_phase", prevJob.get("model_phase"));
            prevAttemptRecord.put("validation_error", previous.get("validation_error"));
            prevAttempts.add(prevAttemptRecord);

            Map<String, Object> newEntry = new HashMap<>();
            newEntry.put("job", originalJob);
            newEntry.put("status", "submitted");
            newEntry.put("previous_attempts", prevAttempts);
            
            entry = newEntry;
            auftraege.put(key, entry);
            this.save.accept(this.state);
            fresh = true;
        } else {
            fresh = (entry == null);
        }

        if (entry == null) {
            Map<String, Object> originalJob = new HashMap<>(job);
            originalJob.put("attempt_id", UUID.randomUUID().toString());
            entry = new HashMap<>();
            entry.put("job", originalJob);
            entry.put("status", "submitted");
            auftraege.put(key, entry);
            this.save.accept(this.state);
        }

        Map<String, Object> original = (Map<String, Object>) entry.get("job");
        job.putAll(original);

        if (entry.get("response") != null) {
            _release(original, entry);
            return (Map<String, Object>) entry.get("response");
        }

        if ("failed".equals(entry.get("status"))) {
            throw new TransportUnresolved("attempt requires reconciliation");
        }

        Map<String, Object> status = null;
        if (fresh) {
            try {
                Map<String, Object> req = new HashMap<>();
                req.put("operation", "execute");
                req.put("job", original);
                status = _request((String) original.get("selected_node"), req, (String) original.get("selected_device_id"));
            } catch (TransportUnresolved e) {
                // Request may have been accepted
            }
        }

        long deadline = System.currentTimeMillis() + (timeout * 1000); // Simplified clock

        while (true) {
            if (status == null) {
                Map<String, Object> req = new HashMap<>();
                req.put("operation", "status");
                req.put("job_id", original.get("job_id"));
                req.put("attempt_id", original.get("attempt_id"));
                status = _request((String) original.get("selected_node"), req, (String) original.get("selected_device_id"));
            }

            if (!(status instanceof Map)) {
                throw new TransportUnresolved("attempt is not known by the node");
            }

            Map<String, Object> statusMap = (Map<String, Object>) status;
            for (String k : List.of("job_id", "attempt_id", "selected_node", "target_language")) {
                if (!Objects.equals(statusMap.get(k), original.get(k))) {
                    throw new TransportUnresolved("status identity mismatch");
                }
            }

            String state = (String) statusMap.get("status");
            if ("completed".equals(state)) {
                Map<String, Object> response = (Map<String, Object>) statusMap.get("response");
                if (response == null || !"ok".equals(response.get("status")) ||
                    !Objects.equals(response.get("job_id"), original.get("job_id")) ||
                    !Objects.equals(response.get("selected_node"), original.get("selected_node")) ||
                    !Objects.equals(response.get("target_language"), original.get("target_language")) ||
                    !(response.get("code") instanceof String) || ((String) response.get("code")).trim().isEmpty()) {
                    throw new TransportUnresolved("invalid translation result");
                }
                entry.put("response", response);
                entry.put("status", "completed");
                this.save.accept(this.state);
                logDiagnostics((String) original.get("selected_node"), response);
                _release(original, entry);
                return response;
            }

            if ("failed".equals(state) || "unknown".equals(state)) {
                entry.put("status", state);
                entry.put("failure_reason", failureReason(statusMap));
                entry.put("diagnostics", safeDiagnostics(statusMap));
                if ("failed".equals(state)) {
                    entry.put("failed_at", System.currentTimeMillis() / 1000.0);
                }
                this.save.accept(this.state);
                logDiagnostics((String) original.get("selected_node"), statusMap);
                if ("failed".equals(state)) {
                    _release(original, entry);
                }
                throw new TransportUnresolved("worker_" + state + ":" + entry.get("failure_reason"));
            }

            if (!"running".equals(state) || System.currentTimeMillis() >= deadline) {
                throw new TransportUnresolved("attempt is unresolved");
            }

            try {
                TimeUnit.SECONDS.sleep(interval);
            } catch (InterruptedException e) {
                Thread.currentThread().interrupt();
                throw new TransportUnresolved("attempt interrupted");
            }
            status = null;
        }
    }
}
