// abstraction-provenance: {"artifact_sha256": "212511e601c5169ef0e51b3efa936d26614e5f2e4d45db7274513f9cb8b97326", "source_sha256": "23879e22856f8bcfb0ddda7c9b1d7b0d7f3af474cea8620c1f7c10511ef03ed5", "target_language": "go"}
// tiktok-common.js — portiert nach go
// Quelle: javascript, OpenClaw@gateway2:skills/tiktok-live/scripts/tiktok-common.js
// Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py

//#!/usr/bin/env go run
package main

import (
	"encoding/json"
	"errors"
	"fmt"
	"math"
	"net/url"
	"os"
	"regexp"
	"runtime"
	"strconv"
	"strings"
)

const DefaultMaxLoadPerCPU = 1.5

var usernamePattern = regexp.MustCompile(`^[A-Za-z0-9._]{1,24}$`)
var qualityURLPattern = regexp.MustCompile(`_(uhd_60|hd_60|origin|hd|sd|ld|ao)\.(?:flv|m3u8)`)

var failureStatuses = map[string]bool{
	"offline":            true,
	"restricted":         true,
	"overloaded":         true,
	"dependency_missing": true,
	"technical_error":   true,
}

type LoadState struct {
	Overloaded bool    `json:"overloaded"`
	LoadPerCPU float64 `json:"loadPerCpu"`
	Maximum    float64 `json:"maximum"`
}

type DirectLiveStateInput struct {
	Username                string
	CurrentPath             string
	Title                   interface{}
	BodyText                interface{}
	SuccessfulStreamResponse bool
}

func NormalizeUsername(raw interface{}) (string, error) {
	username := strings.TrimSpace(jsStringTruthy(raw))
	username = strings.TrimLeft(username, "@")
	if !usernamePattern.MatchString(username) {
		return "", errors.New("Invalid TikTok username; expected 1-24 letters, digits, dots, or underscores")
	}
	return username, nil
}

func LoadState(env map[string]string) (LoadState, error) {
	if env == nil {
		env = processEnvironment()
	}

	cpuCount := runtime.NumCPU()
	if cpuCount < 1 {
		cpuCount = 1
	}

	var observed float64
	if value, ok := env["TIKTOK_TEST_LOAD_PER_CPU"]; ok {
		observed = parseJSNumber(value)
	} else {
		observed = systemLoadAverage() / float64(cpuCount)
	}

	maximum := DefaultMaxLoadPerCPU
	if value, ok := env["TIKTOK_MAX_LOAD_PER_CPU"]; ok {
		maximum = parseJSNumber(value)
	}

	if math.IsNaN(observed) || math.IsInf(observed, 0) ||
		math.IsNaN(maximum) || math.IsInf(maximum, 0) || maximum <= 0 {
		return LoadState{}, errors.New("Invalid TikTok load configuration")
	}

	return LoadState{
		Overloaded: observed > maximum,
		LoadPerCPU: observed,
		Maximum:    maximum,
	}, nil
}

func EnforceLoadLimit(method string) LoadState {
	state, err := LoadState(nil)
	if err != nil {
		fmt.Fprintln(os.Stderr, err.Error())
		os.Exit(1)
	}

	if !state.Overloaded {
		return state
	}

	entry := struct {
		Status     string  `json:"status"`
		Method     string  `json:"method"`
		LoadPerCPU float64 `json:"loadPerCpu"`
		Maximum    float64 `json:"maximum"`
		Message    string  `json:"message"`
	}{
		Status:     "overloaded",
		Method:     method,
		LoadPerCPU: math.Round(state.LoadPerCPU*1000) / 1000,
		Maximum:    state.Maximum,
		Message:    "Host is overloaded; retry on another node or later",
	}
	writeJSONLine(os.Stderr, entry)
	os.Exit(75)
	return state
}

func LiveHrefSelectors(username string) []string {
	href := "/@" + username + "/live"
	return []string{`a[href="` + href + `"]`, `a[href^="` + href + `?"]`}
}

func IsAllowedStreamURL(value interface{}) bool {
	u, err := parseJSURL(value)
	if err != nil {
		return false
	}

	hostname := strings.ToLower(u.Hostname())
	return strings.EqualFold(u.Scheme, "https") &&
		strings.Contains(strings.ToLower(u.EscapedPath()), ".flv") &&
		regexp.MustCompile(`(^|\.)tiktokcdn(?:-[a-z0-9-]+)?\.com$`).MatchString(hostname)
}

func IsSuccessfulStreamResponse(status interface{}, value interface{}) bool {
	number, ok := status.(float64)
	if !ok {
		if integer, integerOK := status.(int); integerOK {
			number = float64(integer)
			ok = true
		}
	}
	return ok && math.Trunc(number) == number && number >= 200 && number < 300 &&
		IsAllowedStreamURL(value)
}

func QualityKeyFromURL(value interface{}) interface{} {
	u, err := parseJSURL(value)
	if err != nil {
		return nil
	}
	match := qualityURLPattern.FindStringSubmatch(strings.ToLower(u.EscapedPath()))
	if len(match) < 2 {
		return nil
	}
	return match[1]
}

func NormalizeExtractorResult(value interface{}, method, username string) map[string]interface{} {
	technicalError := map[string]interface{}{
		"success":  false,
		"status":   "technical_error",
		"method":   method,
		"username": username,
		"message":  "invalid extractor result",
	}

	result, ok := value.(map[string]interface{})
	if !ok || result == nil {
		return technicalError
	}

	success, successIsBool := result["success"].(bool)
	if !successIsBool {
		return technicalError
	}

	if success {
		if result["status"] != "live" || !IsAllowedStreamURL(result["url"]) {
			return technicalError
		}
		normalized := copyMap(result)
		normalized["success"] = true
		normalized["status"] = "live"
		return normalized
	}

	normalized := copyMap(result)
	status, statusIsString := result["status"].(string)
	if !statusIsString || !failureStatuses[status] {
		status = "technical_error"
	}
	normalized["success"] = false
	normalized["status"] = status

	if value, ok := result["method"].(string); ok {
		normalized["method"] = value
	} else {
		normalized["method"] = method
	}
	if value, ok := result["username"].(string); ok {
		normalized["username"] = value
	} else {
		normalized["username"] = username
	}

	delete(normalized, "url")
	delete(normalized, "streams")
	delete(normalized, "allUrls")
	return normalized
}

func ClassifyFinalFailure(results []interface{}) string {
	statuses := make(map[string]bool)
	for _, result := range results {
		if object, ok := result.(map[string]interface{}); ok {
			if status, ok := object["status"].(string); ok && failureStatuses[status] {
				statuses[status] = true
			}
		}
	}

	for _, status := range []string{"overloaded", "restricted", "technical_error", "offline", "dependency_missing"} {
		if statuses[status] {
			return status
		}
	}
	return "technical_error"
}

func ExitCodeForResult(result interface{}) int {
	object, ok := result.(map[string]interface{})
	if !ok || object == nil {
		return 2
	}
	if object["success"] == true && object["status"] == "live" {
		return 0
	}
	if object["status"] == "overloaded" {
		return 75
	}
	if object["status"] == "offline" || object["status"] == "restricted" {
		return 1
	}
	return 2
}

func ClassifyDirectLiveState(input DirectLiveStateInput) map[string]string {
	expectedPath := "/@" + input.Username + "/live"
	if input.CurrentPath != expectedPath {
		return map[string]string{"status": "offline", "reason": "target live page redirected"}
	}
	if input.SuccessfulStreamResponse {
		return map[string]string{"status": "live", "reason": "successful TikTok CDN stream response"}
	}

	normalizedBody := strings.ToLower(regexp.MustCompile(`\s+`).ReplaceAllString(jsStringTruthy(input.BodyText), " "))
	normalizedTitle := strings.ToLower(jsStringTruthy(input.Title))
	accountLiveTitle := strings.Contains(normalizedTitle, "(@"+strings.ToLower(input.Username)+") is live")

	endedMarkers := []string{
		"live has ended",
		"das live ist beendet",
		"live wurde beendet",
		"dieses live ist beendet",
		"stream has ended",
	}
	for _, marker := range endedMarkers {
		if strings.Contains(normalizedBody, marker) {
			return map[string]string{"status": "offline", "reason": "target live page reports ended stream"}
		}
	}

	restrictionMarkers := []string{
		"dieses live enthält themen, die von einigen als unangenehm empfunden werden könnten",
		"melde dich an, um das beste aus deiner tiktok-erfahrung herauszuholen",
		"bei tiktok anmelden",
		"melde dich an für das volle live-erlebnis",
		"melde dich an für das vollständige erlebnis",
		"this live may contain content that could be uncomfortable",
		"log in to tiktok",
		"log in for the full live experience",
		"mature content",
		"age-restricted",
		"viewer discretion",
	}
	if accountLiveTitle {
		for _, marker := range restrictionMarkers {
			if strings.Contains(normalizedBody, marker) {
				return map[string]string{"status": "restricted", "reason": "target live page requires authentication"}
			}
		}
		return map[string]string{
			"status": "restricted",
			"reason": "target is live but no accessible media response was available",
		}
	}
	return map[string]string{"status": "offline", "reason": "no account-specific live signal"}
}

func ForcedOffline(method, username string) bool {
	if os.Getenv("TIKTOK_TEST_OFFLINE") != "1" {
		return false
	}
	entry := struct {
		Success  bool   `json:"success"`
		Status   string `json:"status"`
		Method   string `json:"method"`
		Username string `json:"username"`
		Message  string `json:"message"`
	}{
		Success:  false,
		Status:   "offline",
		Method:   method,
		Username: username,
		Message:  "forced offline test mode",
	}
	writeJSONLine(os.Stderr, entry)
	return true
}

func parseJSURL(value interface{}) (*url.URL, error) {
	raw := strings.TrimSpace(jsString(value))
	if raw == "" {
		return nil, errors.New("invalid URL")
	}
	u, err := url.Parse(raw)
	if err != nil || u.Scheme == "" || u.Host == "" || u.Hostname() == "" {
		return nil, errors.New("invalid URL")
	}
	return u, nil
}

func jsString(value interface{}) string {
	if value == nil {
		return "null"
	}
	switch v := value.(type) {
	case string:
		return v
	case bool:
		if v {
			return "true"
		}
		return "false"
	case float64:
		return strconv.FormatFloat(v, 'f', -1, 64)
	case float32:
		return strconv.FormatFloat(float64(v), 'f', -1, 32)
	case int:
		return strconv.Itoa(v)
	case int64:
		return strconv.FormatInt(v, 10)
	case uint64:
		return strconv.FormatUint(v, 10)
	case []interface{}:
		parts := make([]string, len(v))
		for i, item := range v {
			if item != nil {
				parts[i] = jsString(item)
			}
		}
		return strings.Join(parts, ",")
	default:
		return "[object Object]"
	}
}

func jsStringTruthy(value interface{}) string {
	switch v := value.(type) {
	case nil:
		return ""
	case bool:
		if !v {
			return ""
		}
	case string:
		if v == "" {
			return ""
		}
	case float64:
		if v == 0 || math.IsNaN(v) {
			return ""
		}
	case int:
		if v == 0 {
			return ""
		}
	}
	return jsString(value)
}

func parseJSNumber(value string) float64 {
	trimmed := strings.TrimSpace(value)
	if trimmed == "" {
		return 0
	}
	unsigned := strings.TrimPrefix(strings.TrimPrefix(trimmed, "+"), "-")
	sign := 1.0
	if strings.HasPrefix(trimmed, "-") {
		sign = -1
	}
	if len(unsigned) > 2 {
		switch strings.ToLower(unsigned[:2]) {
		case "0x":
			if number, err := strconv.ParseUint(unsigned[2:], 16, 64); err == nil {
				return sign * float64(number)
			}
			return math.NaN()
		case "0b":
			if number, err := strconv.ParseUint(unsigned[2:], 2, 64); err == nil {
				return sign * float64(number)
			}
			return math.NaN()
		case "0o":
			if number, err := strconv.ParseUint(unsigned[2:], 8, 64); err == nil {
				return sign * float64(number)
			}
			return math.NaN()
		}
	}
	number, err := strconv.ParseFloat(trimmed, 64)
	if err != nil {
		return math.NaN()
	}
	return number
}

func processEnvironment() map[string]string {
	env := make(map[string]string)
	for _, entry := range os.Environ() {
		if key, value, ok := strings.Cut(entry, "="); ok {
			env[key] = value
		}
	}
	return env
}

func systemLoadAverage() float64 {
	data, err := os.ReadFile("/proc/loadavg")
	if err != nil {
		return 0
	}
	fields := strings.Fields(string(data))
	if len(fields) == 0 {
		return 0
	}
	load, err := strconv.ParseFloat(fields[0], 64)
	if err != nil {
		return 0
	}
	return load
}

func copyMap(source map[string]interface{}) map[string]interface{} {
	result := make(map[string]interface{}, len(source))
	for key, value := range source {
		result[key] = value
	}
	return result
}

func writeJSONLine(destination *os.File, value interface{}) {
	data, err := json.Marshal(value)
	if err != nil {
		return
	}
	_, _ = destination.Write(append(data, '\n'))
}
