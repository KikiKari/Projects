// abstraction-provenance: {"artifact_sha256": "74ffc426b88a0eabf1403bc0a590c7c8a6b5a1de77d3f6fd7f28200834d1a664", "source_sha256": "6f37af17fe377136e402f0aac2f480c9111ea1ae62877a98194b7e77c1f4a3e1", "target_language": "go"}
// gateway_transport.py — portiert nach go
// Quelle: python, OpenClaw@gateway1:skills/script-abstractions-manager/scripts/gateway_transport.py
// Erzeugt: 2026-12-21 durch ABSTRACTIONS_MANAGER.py

package gatewaytransport

import (
	"bytes"
	"encoding/json"
	"fmt"
	"io"
	"log"
	"net"
	"net/http"
	"net/url"
	"os"
	"path/filepath"
	"reflect"
	"regexp"
	"strings"
	"time"

	"github.com/google/uuid"
)

type TransportUnresolved struct {
	Message string
}

func (e *TransportUnresolved) Error() string {
	return e.Message
}

func unresolved(message string) error {
	return &TransportUnresolved{Message: message}
}

var failureReasons = map[string]struct{}{
	"provider_billing": {},
	"provider_authentication": {},
	"provider_permission": {},
	"provider_rate_limit": {},
	"provider_invalid_request": {},
	"provider_model_unavailable": {},
	"provider_server_error": {},
	"provider_timeout": {},
	"provider_transport": {},
	"provider_invalid_response": {},
	"provider_http_error": {},
	"provider_response_too_large": {},
	"provider_invalid_json": {},
	"provider_missing_fields": {},
	"provider_incomplete_finish": {},
	"provider_empty_content": {},
	"provider_usage_limit": {},
	"worker_failed": {},
	"worker_input_or_system": {},
	"worker_invalid_job": {},
	"worker_node_mismatch": {},
	"worker_credential_missing": {},
	"worker_invalid_settings": {},
	"worker_response_too_large": {},
	"worker_exit_nonzero": {},
	"worker_unavailable": {},
	"worker_job_already_admitted": {},
	"worker_capacity": {},
	"node_process_restarted": {},
	"worker_invalid_response": {},
	"source_correction_unsupported": {},
	"source_correction_source_hash_mismatch": {},
	"source_correction_corrected_hash_mismatch": {},
	"source_correction_rejected": {},
}

var modelPattern = regexp.MustCompile(`^[A-Za-z0-9_.:/-]{1,160}$`)

func failureReason(status any) string {
	m, ok := status.(map[string]any)
	if !ok {
		return "unspecified"
	}
	reason, ok := m["reason"].(string)
	if !ok {
		return "unspecified"
	}
	if _, exists := failureReasons[reason]; !exists {
		return "unspecified"
	}
	return reason
}

func safeDiagnostics(status any) []map[string]any {
	m, ok := status.(map[string]any)
	if !ok {
		return nil
	}
	raw, ok := m["diagnostics"].([]any)
	if !ok {
		return nil
	}

	result := make([]map[string]any, 0, 48)
	if len(raw) > 48 {
		raw = raw[:48]
	}
	for _, item := range raw {
		detail, ok := item.(map[string]any)
		if !ok {
			continue
		}
		model, modelOK := detail["model"].(string)
		provider, providerOK := detail["provider"].(string)
		reason, reasonOK := detail["reason"].(string)
		if !modelOK || !modelPattern.MatchString(model) || !providerOK || !reasonOK {
			continue
		}
		if provider != "openai" && provider != "openrouter" && provider != "ollama" && provider != "docker" {
			continue
		}
		if _, exists := failureReasons[reason]; !exists {
			continue
		}

		safe := map[string]any{
			"model":    model,
			"provider": provider,
			"reason":   reason,
		}
		if code, ok := integerValue(detail["http_status"]); ok && code >= 100 && code <= 599 {
			safe["http_status"] = code
		}
		result = append(result, safe)
	}
	return result
}

func integerValue(value any) (int64, bool) {
	switch n := value.(type) {
	case int:
		return int64(n), true
	case int8:
		return int64(n), true
	case int16:
		return int64(n), true
	case int32:
		return int64(n), true
	case int64:
		return n, true
	case uint:
		return int64(n), true
	case uint8:
		return int64(n), true
	case uint16:
		return int64(n), true
	case uint32:
		return int64(n), true
	case uint64:
		if n <= uint64(^uint64(0)>>1) {
			return int64(n), true
		}
	}
	return 0, false
}

func logDiagnostics(node string, status any) {
	switch node {
	case "node1", "node2", "node3", "node4", "node5", "node6":
	default:
		return
	}
	for _, item := range safeDiagnostics(status) {
		httpStatus, _ := integerValue(item["http_status"])
		log.Printf("abstractions: provider_detail node=%s model=%s provider=%s reason=%s http=%d",
			node, item["model"], item["provider"], item["reason"], httpStatus)
	}
}

// GatewayToken uses the local Gateway credential without changing its configuration.
func GatewayToken() string {
	token := strings.TrimSpace(os.Getenv("OPENCLAW_GATEWAY_TOKEN"))
	if token != "" {
		return token
	}

	path := os.Getenv("OPENCLAW_CONFIG_PATH")
	if path == "" {
		home, err := os.UserHomeDir()
		if err != nil {
			return ""
		}
		path = filepath.Join(home, ".openclaw", "openclaw.json")
	}

	raw, err := os.ReadFile(path)
	if err != nil {
		return ""
	}
	var config map[string]any
	if err := json.Unmarshal(raw, &config); err != nil {
		return ""
	}
	gateway, ok := config["gateway"].(map[string]any)
	if !ok {
		return ""
	}
	auth, ok := gateway["auth"].(map[string]any)
	if !ok {
		return ""
	}
	token, ok = auth["token"].(string)
	if !ok || strings.HasPrefix(token, "${") {
		return ""
	}
	return strings.TrimSpace(token)
}

type SaveFunc func(state map[string]any) error

type GatewayTransport struct {
	state    map[string]any
	save     SaveFunc
	url      string
	token    string
	timeout  time.Duration
	interval time.Duration
	client   *http.Client
	clock    func() time.Time
	sleep    func(time.Duration)
	canRetry func(entry map[string]any, modelPhase any) bool
}

type Option func(*GatewayTransport)

func WithTimeout(timeout time.Duration) Option {
	return func(t *GatewayTransport) { t.timeout = timeout }
}

func WithInterval(interval time.Duration) Option {
	return func(t *GatewayTransport) { t.interval = interval }
}

func WithHTTPClient(client *http.Client) Option {
	return func(t *GatewayTransport) {
		if client != nil {
			t.client = client
		}
	}
}

func WithClock(clock func() time.Time) Option {
	return func(t *GatewayTransport) {
		if clock != nil {
			t.clock = clock
		}
	}
}

func WithSleep(sleep func(time.Duration)) Option {
	return func(t *GatewayTransport) {
		if sleep != nil {
			t.sleep = sleep
		}
	}
}

// WithCanRetryFailed supplies the model-phase retry policy.
func WithCanRetryFailed(policy func(entry map[string]any, modelPhase any) bool) Option {
	return func(t *GatewayTransport) {
		if policy != nil {
			t.canRetry = policy
		}
	}
}

func NewGatewayTransport(state map[string]any, save SaveFunc, gatewayURL, token string, options ...Option) (*GatewayTransport, error) {
	parsed, err := url.Parse(gatewayURL)
	if err != nil || (parsed.Scheme != "http" && parsed.Scheme != "https") || parsed.Hostname() == "" {
		return nil, fmt.Errorf("invalid Gateway URL")
	}
	if parsed.Scheme == "http" {
		host := parsed.Hostname()
		if host != "127.0.0.1" && host != "localhost" && host != "::1" {
			return nil, fmt.Errorf("unencrypted Gateway must use loopback")
		}
	}
	if strings.TrimSpace(token) == "" {
		return nil, fmt.Errorf("Gateway token and positive timeouts required")
	}
	if state == nil {
		state = make(map[string]any)
	}
	if save == nil {
		return nil, fmt.Errorf("save function is required")
	}

	transport := &GatewayTransport{
		state:    state,
		save:     save,
		url:      gatewayURL,
		token:    strings.TrimSpace(token),
		timeout:  3900 * time.Second,
		interval: 3 * time.Second,
		client:   &http.Client{},
		clock:    time.Now,
		sleep:    time.Sleep,
		canRetry: func(map[string]any, any) bool { return false },
	}
	for _, option := range options {
		option(transport)
	}
	if transport.timeout <= 0 || transport.interval <= 0 {
		return nil, fmt.Errorf("Gateway token and positive timeouts required")
	}
	return transport, nil
}

func (t *GatewayTransport) request(node string, request map[string]any, deviceID any) (any, error) {
	payload, err := json.Marshal(map[string]any{
		"node":      node,
		"device_id": deviceID,
		"request":   request,
	})
	if err != nil {
		return nil, unresolved("Gateway request failed")
	}

	req, err := http.NewRequest(http.MethodPost, t.url, bytes.NewReader(payload))
	if err != nil {
		return nil, unresolved("Gateway request failed")
	}
	req.Header.Set("Authorization", "Bearer "+t.token)
	req.Header.Set("Content-Type", "application/json")

	client := t.client
	timeout := 40 * time.Second
	if node == "node4" {
		timeout = 150 * time.Second
	}
	requestClient := *client
	requestClient.Timeout = timeout

	response, err := requestClient.Do(req)
	if err != nil {
		return nil, unresolved("Gateway request failed")
	}
	defer response.Body.Close()
	if response.StatusCode < 200 || response.StatusCode >= 300 {
		return nil, unresolved("Gateway request failed")
	}

	raw, err := io.ReadAll(io.LimitReader(response.Body, 4_000_001))
	if err != nil || len(raw) > 4_000_000 {
		return nil, unresolved("Gateway request failed")
	}

	var data map[string]any
	if err := json.Unmarshal(raw, &data); err != nil {
		return nil, unresolved("Gateway request failed")
	}
	result, exists := data["result"]
	if !exists {
		return nil, unresolved("Gateway request failed")
	}
	if deviceID != nil && !reflect.DeepEqual(data["device_id"], deviceID) {
		return nil, unresolved("Gateway request failed")
	}
	return result, nil
}

func (t *GatewayTransport) Available() (map[string]any, error) {
	result, err := t.request("node1", map[string]any{"operation": "availability"}, nil)
	if err != nil {
		return nil, err
	}
	availability, ok := result.(map[string]any)
	if !ok {
		return nil, unresolved("invalid node availability")
	}
	return availability, nil
}

func (t *GatewayTransport) release(original, entry map[string]any) error {
	if truthy(entry["released"]) {
		return nil
	}
	node, _ := original["selected_node"].(string)
	result, err := t.request(node, map[string]any{
		"operation":  "release",
		"job_id":     original["job_id"],
		"attempt_id": original["attempt_id"],
	}, original["selected_device_id"])
	if err != nil {
		return nil // Retry cleanup later; the result is durable in manager state.
	}

	response, ok := result.(map[string]any)
	if !ok || response["status"] != "released" {
		return nil
	}
	for _, key := range []string{"job_id", "attempt_id", "selected_node", "target_language"} {
		if !reflect.DeepEqual(response[key], original[key]) {
			return nil
		}
	}
	entry["released"] = true
	return t.save(t.state)
}

func (t *GatewayTransport) ReleasePending() error {
	entries, _ := t.state["auftraege"].(map[string]any)
	for _, value := range entries {
		entry, ok := value.(map[string]any)
		if !ok {
			continue
		}
		status, _ := entry["status"].(string)
		if status != "completed" && status != "rejected" && status != "failed" {
			continue
		}
		job, ok := entry["job"].(map[string]any)
		if !ok {
			continue
		}
		if err := t.release(job, entry); err != nil {
			return err
		}
	}
	return nil
}

// Reject records a completed response rejected by validation, before retrying it.
func (t *GatewayTransport) Reject(job map[string]any, reason any) error {
	key := stringValue(job["source_sha256"]) + ":" + stringValue(job["target_language"])
	entries, _ := t.state["auftraege"].(map[string]any)
	entry, ok := entries[key].(map[string]any)
	if !ok || entry["status"] != "completed" {
		return nil
	}
	original, _ := entry["job"].(map[string]any)
	if !reflect.DeepEqual(original["attempt_id"], job["attempt_id"]) {
		return unresolved("rejected attempt identity mismatch")
	}
	entry["status"] = "rejected"
	entry["validation_error"] = truncate(fmt.Sprint(reason), 500)
	return t.save(t.state)
}

// Call submits or reconciles a job and returns its durable translation response.
func (t *GatewayTransport) Call(job map[string]any) (map[string]any, error) {
	if !truthy(job["source_sha256"]) || !truthy(job["target_language"]) || !truthy(job["selected_device_id"]) {
		return nil, fmt.Errorf("missing source identity")
	}

	key := stringValue(job["source_sha256"]) + ":" + stringValue(job["target_language"])
	entries, ok := t.state["auftraege"].(map[string]any)
	if !ok {
		entries = make(map[string]any)
		t.state["auftraege"] = entries
	}

	entry, _ := entries[key].(map[string]any)
	nextPhase := t.canRetry(entry, job["model_phase"])
	fresh := false

	if entry != nil && (entry["status"] == "rejected" || nextPhase) {
		previousJob, _ := entry["job"].(map[string]any)
		if err := t.release(previousJob, entry); err != nil {
			return nil, err
		}
		if !truthy(entry["released"]) {
			return nil, unresolved("previous attempt release is unresolved")
		}

		previous := entry
		original := copyMap(job)
		original["attempt_id"] = uuid.NewString()
		previousAttempts, _ := previous["previous_attempts"].([]any)
		history := append([]any{}, previousAttempts...)
		history = append(history, map[string]any{
			"job_id":          previousJob["job_id"],
			"attempt_id":      previousJob["attempt_id"],
			"selected_node":   previousJob["selected_node"],
			"status":          previous["status"],
			"model_phase":     previousJob["model_phase"],
			"validation_error": previous["validation_error"],
		})
		entry = map[string]any{
			"job":              original,
			"status":           "submitted",
			"previous_attempts": history,
		}
		entries[key] = entry
		if err := t.save(t.state); err != nil {
			return nil, err
		}
		fresh = true
	} else {
		fresh = entry == nil
	}

	if entry == nil {
		original := copyMap(job)
		original["attempt_id"] = uuid.NewString()
		entry = map[string]any{
			"job":    original,
			"status": "submitted",
		}
		entries[key] = entry
		// If this write fails there must be no remote submission.
		if err := t.save(t.state); err != nil {
			return nil, err
		}
	}

	original, ok := entry["job"].(map[string]any)
	if !ok {
		return nil, unresolved("attempt is unresolved")
	}
	for key, value := range original {
		job[key] = value
	}

	if response, exists := entry["response"]; exists && response != nil {
		if err := t.release(original, entry); err != nil {
			return nil, err
		}
		result, ok := response.(map[string]any)
		if !ok {
			return nil, unresolved("invalid translation result")
		}
		return result, nil
	}
	if entry["status"] == "failed" {
		return nil, unresolved("attempt requires reconciliation")
	}

	var status any
	if fresh {
		node, _ := original["selected_node"].(string)
		status, _ = t.request(node, map[string]any{
			"operation": "execute",
			"job":       original,
		}, original["selected_device_id"])
	}

	deadline := t.clock().Add(t.timeout)
	for {
		if status == nil {
			node, _ := original["selected_node"].(string)
			var err error
			status, err = t.request(node, map[string]any{
				"operation":  "status",
				"job_id":     original["job_id"],
				"attempt_id": original["attempt_id"],
			}, original["selected_device_id"])
			if err != nil {
				return nil, err
			}
		}

		statusMap, ok := status.(map[string]any)
		if !ok {
			return nil, unresolved("attempt is not known by the node")
		}
		for _, key := range []string{"job_id", "attempt_id", "selected_node", "target_language"} {
			if !reflect.DeepEqual(statusMap[key], original[key]) {
				return nil, unresolved("status identity mismatch")
			}
		}

		state, _ := statusMap["status"].(string)
		if state == "completed" {
			response, ok := statusMap["response"].(map[string]any)
			if !ok || response["status"] != "ok" {
				return nil, unresolved("invalid translation result")
			}
			for _, key := range []string{"job_id", "selected_node", "target_language"} {
				if !reflect.DeepEqual(response[key], original[key]) {
					return nil, unresolved("invalid translation result")
				}
			}
			code, ok := response["code"].(string)
			if !ok || strings.TrimSpace(code) == "" {
				return nil, unresolved("invalid translation result")
			}

			entry["response"] = response
			entry["status"] = "completed"
			if err := t.save(t.state); err != nil {
				return nil, err
			}
			logDiagnostics(stringValue(original["selected_node"]), response)
			if err := t.release(original, entry); err != nil {
				return nil, err
			}
			return response, nil
		}

		if state == "failed" || state == "unknown" {
			entry["status"] = state
			reason := failureReason(statusMap)
			entry["failure_reason"] = reason
			entry["diagnostics"] = safeDiagnostics(statusMap)
			if state == "failed" {
				entry["failed_at"] = float64(time.Now().UnixNano()) / float64(time.Second)
			}
			if err := t.save(t.state); err != nil {
				return nil, err
			}
			logDiagnostics(stringValue(original["selected_node"]), statusMap)
			if state == "failed" {
				if err := t.release(original, entry); err != nil {
					return nil, err
				}
			}
			return nil, unresolved("worker_" + state + ":" + reason)
		}

		if state != "running" || !t.clock().Before(deadline) {
			return nil, unresolved("attempt is unresolved")
		}
		t.sleep(t.interval)
		status = nil
	}
}

func (t *GatewayTransport) canRetry(entry map[string]any, modelPhase any) bool {
	if entry == nil {
		return t.canRetry(entry, modelPhase)
	}
	return t.canRetry(entry, modelPhase)
}

func copyMap(source map[string]any) map[string]any {
	result := make(map[string]any, len(source)+1)
	for key, value := range source {
		result[key] = value
	}
	return result
}

func stringValue(value any) string {
	if value == nil {
		return ""
	}
	if str, ok := value.(string); ok {
		return str
	}
	return fmt.Sprint(value)
}

func truthy(value any) bool {
	if value == nil {
		return false
	}
	switch v := value.(type) {
	case bool:
		return v
	case string:
		return v != ""
	case int:
		return v != 0
	case int8:
		return v != 0
	case int16:
		return v != 0
	case int32:
		return v != 0
	case int64:
		return v != 0
	case uint:
		return v != 0
	case uint8:
		return v != 0
	case uint16:
		return v != 0
	case uint32:
		return v != 0
	case uint64:
		return v != 0
	case float32:
		return v != 0
	case float64:
		return v != 0
	}
	return true
}

func truncate(value string, limit int) string {
	if len(value) <= limit {
		return value
	}
	return value[:limit]
}

var _ = net.IPv4len
