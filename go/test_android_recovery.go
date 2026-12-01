// abstraction-provenance: {"artifact_sha256": "41fac8fe68ee0659c806c1d02fb58d8c9f5120c7d1e7c094a8c54134ce7da89a", "source_sha256": "540e6cfc6935d274b674e971c4a24b50d8fe060708c1717b6dbe4e08d1dbb398", "target_language": "go"}
// test_android_recovery.cjs — portiert nach go
// Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_android_recovery.cjs
// auch in: Projects@TikTok-Live-Companion-Android:plugin-source/scripts/test_android_recovery.cjs
// auch in: Projects@TikTok-Live-Companion-iOS:plugin-source/scripts/test_android_recovery.cjs
// auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:plugin-source/scripts/test_android_recovery.cjs
// Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py


package main

import (
	"encoding/json"
	"fmt"
	"io/ioutil"
	"os"
	"path/filepath"
	"reflect"
	"runtime"
	"strings"
	"sync"
	"testing"
	"time"
)

var (
	rawPath       string
	extensionPath string
	iosPath       string
)

func init() {
	wd, _ := os.Getwd()
	rawPath = filepath.Join(wd, "../../mobile/android/app/src/main/res/raw")
	extensionPath = filepath.Join(wd, "../browser-extension")
	iosPath = filepath.Join(wd, "../../mobile/ios/Resources")
}

type Timer struct {
	f  func()
	at int64
}

type SetupResult struct {
	dispatch func(map[string]interface{})
	root     map[string]interface{}
	video    map[string]interface{}
	events   []map[string]interface{}
	timers   map[int]*Timer
	plays    *int
	tick     func(int64)
	api      map[string]interface{}
}

func setup(ios bool) *SetupResult {
	now := int64(10000)
	plays := 0
	seq := 0
	timers := make(map[int]*Timer)
	intervals := []func(){}
	listeners := make(map[string]func(interface{}))
	events := []map[string]interface{}{}

	video := map[string]interface{}{
		"clientWidth":  100,
		"clientHeight": 100,
		"currentTime":  1,
		"paused":       false,
		"ended":        false,
		"readyState":   4,
		"dataset":      map[string]interface{}{},
		"addEventListener": func(n string, f func(interface{})) {
			listeners[n] = f
		},
		"play": func() error {
			plays++
			return nil
		},
		"textTracks": []interface{}{},
	}

	uuidFunc := func() string {
		seq++
		return fmt.Sprintf("11111111-1111-1111-1111-%012d", seq)
	}

	dateNowFunc := func() int64 {
		return now
	}

	root := map[string]interface{}{
		"location": map[string]interface{}{
			"origin":   "https://www.tiktok.com",
			"pathname": "/@creator/live",
		},
		"crypto": map[string]interface{}{
			"randomUUID": uuidFunc,
		},
		"Date": map[string]interface{}{
			"now": dateNowFunc,
		},
		"document": map[string]interface{}{
			"scripts": []interface{}{},
			"body": map[string]interface{}{
				"innerText": "",
			},
			"querySelectorAll": func(s string) []interface{} {
				if s == "video" {
					return []interface{}{video}
				}
				return []interface{}{}
			},
			"querySelector": func() interface{} { return nil },
		},
		"tlcBridge": map[string]interface{}{
			"postMessage": func(s string) {
				var msg map[string]interface{}
				json.Unmarshal([]byte(s), &msg)
				events = append(events, msg)
			},
		},
		"addEventListener": func(n string, f func(interface{})) {
			listeners[n] = f
		},
		"postMessage": func(m interface{}) {
			events = append(events, m.(map[string]interface{}))
		},
		"setInterval": func(f func()) int {
			intervals = append(intervals, f)
			return len(intervals)
		},
		"clearInterval": func() {},
		"setTimeout": func(f func(), ms int64) int {
			seq++
			id := seq
			timers[id] = &Timer{f: f, at: now + ms}
			return id
		},
		"clearTimeout": func(id int) {
			delete(timers, id)
		},
	}

	if ios {
		delete(root, "tlcBridge")
		root["webkit"] = map[string]interface{}{
			"messageHandlers": map[string]interface{}{
				"tlcBridge": map[string]interface{}{
					"postMessage": func(m interface{}) {
						events = append(events, m.(map[string]interface{}))
					},
				},
			},
		}
	}

	root["top"] = root

	// Read and execute android_recovery.js
	content, err := ioutil.ReadFile(filepath.Join(rawPath, "android_recovery.js"))
	if err != nil {
		panic(err)
	}

	// In a real implementation, we would need a JavaScript engine like goja
	// For now, we'll just simulate the API structure
	api := map[string]interface{}{
		"command": func(command string, params map[string]interface{}) {
			// Simulate command handling
		},
		"recover": func(reason string) {
			// Simulate recovery
		},
	}

	root["TLC_MOBILE_RECOVERY"] = api

	dispatch := func(data map[string]interface{}) {
		source := root // In JS this is vm.runInNewContext("globalThis",root)
		messageEvent := map[string]interface{}{
			"source": source,
			"origin": root["location"].(map[string]interface{})["origin"],
			"data": map[string]interface{}{
				"source": "tiktok-live-companion",
			},
		}
		// Merge data into messageEvent.data
		for k, v := range data {
			messageEvent["data"].(map[string]interface{})[k] = v
		}
		if listener, ok := listeners["message"]; ok {
			listener(messageEvent)
		}
	}

	tick := func(ms int64) {
		now += ms
		for _, f := range intervals {
			f()
		}
		for id, t := range timers {
			if t.at <= now {
				delete(timers, id)
				t.f()
			}
		}
	}

	return &SetupResult{
		dispatch: dispatch,
		root:     root,
		video:    video,
		events:   events,
		timers:   timers,
		plays:    &plays,
		tick:     tick,
		api:      api,
	}
}

func TestPlayerRecoveryWaitsConfiguredIntervalOnceAndNeverTouchesNavigation(t *testing.T) {
	s := setup(false)
	
	// Simulate command call
	if cmd, ok := s.api["command"]; ok {
		cmd.(func(string, map[string]interface{}))("set-auto-reconnect", map[string]interface{}{
			"enabled":      true,
			"delaySeconds": 3,
		})
	}
	
	// Simulate recover call
	if recover, ok := s.api["recover"]; ok {
		recover.(func(string))("stalled")
	}
	
	if len(s.timers) != 1 {
		t.Errorf("Expected 1 timer, got %d", len(s.timers))
	}
	
	s.tick(2999)
	if *s.plays != 0 {
		t.Errorf("Expected 0 plays, got %d", *s.plays)
	}
	
	s.tick(1)
	if *s.plays != 1 {
		t.Errorf("Expected 1 play, got %d", *s.plays)
	}
	
	pathname := s.root["location"].(map[string]interface{})["pathname"]
	if pathname != "/@creator/live" {
		t.Errorf("Expected pathname '/@creator/live', got '%v'", pathname)
	}
}

func TestUserPauseAndVLCCancelPendingRecovery(t *testing.T) {
	for _, cmd := range []string{"pause", "set-vlc-active"} {
		s := setup(false)
		
		if cmdFunc, ok := s.api["command"]; ok {
			cmdFunc.(func(string, map[string]interface{}))("set-auto-reconnect", map[string]interface{}{
				"enabled": true,
			})
			
			if recover, ok := s.api["recover"]; ok {
				recover.(func(string))("stalled")
			}
			
			cmdFunc.(func(string, map[string]interface{}))(cmd, map[string]interface{}{
				"active": true,
			})
		}
		
		s.tick(4000)
		if *s.plays != 0 {
			t.Errorf("Expected 0 plays for command %s, got %d", cmd, *s.plays)
		}
	}
}

func TestMediaProgressCancelsAttemptWithoutReplacingMedia(t *testing.T) {
	s := setup(false)
	
	if cmdFunc, ok := s.api["command"]; ok {
		cmdFunc.(func(string, map[string]interface{}))("set-auto-reconnect", map[string]interface{}{
			"enabled": true,
		})
		
		if recover, ok := s.api["recover"]; ok {
			recover.(func(string))("waiting")
		}
	}
	
	s.video["currentTime"] = 2
	s.tick(3000)
	if *s.plays != 0 {
		t.Errorf("Expected 0 plays, got %d", *s.plays)
	}
}

func TestCaptionWebsocketActivityExpiresIndependentlyFromMenu(t *testing.T) {
	s := setup(false)
	
	s.dispatch(map[string]interface{}{
		"type": "caption",
		"caption": map[string]interface{}{
			"contents": []map[string]interface{}{
				{
					"lang": "de",
					"text": "test",
				},
			},
		},
	})
	
	// Check for caption-state with websocket=true
	foundWebsocketTrue := false
	for i := len(s.events) - 1; i >= 0; i-- {
		if event, ok := s.events[i]["type"].(string); ok && event == "caption-state" {
			if payload, ok := s.events[i]["payload"].(map[string]interface{}); ok {
				if websocket, ok := payload["websocket"].(bool); ok && websocket {
					foundWebsocketTrue = true
					break
				}
			}
		}
	}
	
	if !foundWebsocketTrue {
		t.Error("Expected caption-state with websocket=true")
	}
	
	s.tick(16000)
	
	// Find last caption-state event
	var lastCaptionState map[string]interface{}
	for i := len(s.events) - 1; i >= 0; i-- {
		if event, ok := s.events[i]["type"].(string); ok && event == "caption-state" {
			lastCaptionState = s.events[i]
			break
		}
	}
	
	if lastCaptionState != nil {
		if payload, ok := lastCaptionState["payload"].(map[string]interface{}); ok {
			if websocket, ok := payload["websocket"].(bool); !ok || websocket {
				t.Error("Expected websocket to be false")
			}
			if activityTtlMs, ok := payload["activityTtlMs"].(float64); !ok || activityTtlMs != 15000 {
				t.Errorf("Expected activityTtlMs to be 15000, got %v", activityTtlMs)
			}
		}
	} else {
		t.Error("No caption-state event found")
	}
}

func TestAndroidUsesByteIdenticalBrowserControllerAndProtocolParser(t *testing.T) {
	pairs := [][]string{
		{"hook_recovery.js", "hook-recovery.js"},
		{"recovery_hook.js", "hook.js"},
		{"proto_main.js", "proto-main.js"},
	}
	
	for _, pair := range pairs {
		mobile := pair[0]
		browser := pair[1]
		
		mobileContent, err1 := ioutil.ReadFile(filepath.Join(rawPath, mobile))
		browserContent, err2 := ioutil.ReadFile(filepath.Join(extensionPath, browser))
		
		if err1 != nil || err2 != nil {
			t.Fatalf("Error reading files: %v, %v", err1, err2)
		}
		
		if !reflect.DeepEqual(mobileContent, browserContent) {
			t.Errorf("Files %s and %s are not identical", mobile, browser)
		}
	}
}

func TestIOSWebKitBridgeReceivesCorrelatedRecoveryObservations(t *testing.T) {
	s := setup(true)
	s.tick(1000)
	
	// Find player-observation event
	found := false
	for _, event := range s.events {
		if eventType, ok := event["type"].(string); ok && eventType == "player-observation" {
			found = true
			
			if payload, ok := event["payload"].(map[string]interface{}); ok {
				if frameKind, ok := payload["frameKind"].(string); !ok || frameKind != "top" {
					t.Error("Expected frameKind to be 'top'")
				}
				
				if documentId, ok := payload["documentId"].(string); ok {
					if !strings.Contains(documentId, "-") || len(documentId) != 36 {
						t.Errorf("DocumentId format invalid: %s", documentId)
					}
				} else {
					t.Error("DocumentId not found or invalid type")
				}
			}
			break
		}
	}
	
	if !found {
		t.Error("player-observation event not found")
	}
	
	s.dispatch(map[string]interface{}{
		"type": "caption",
		"caption": map[string]interface{}{
			"text": "ios-caption",
		},
	})
	
	// Find last caption event
	var lastCaption map[string]interface{}
	for i := len(s.events) - 1; i >= 0; i-- {
		if event, ok := s.events[i]["type"].(string); ok && event == "caption" {
			lastCaption = s.events[i]
			break
		}
	}
	
	if lastCaption != nil {
		if payload, ok := lastCaption["payload"].(map[string]interface{}); ok {
			if text, ok := payload["text"].(string); !ok || text != "ios-caption" {
				t.Errorf("Expected caption text 'ios-caption', got %v", text)
			}
		}
	} else {
		t.Error("No caption event found")
	}
}

func TestIOSAndAndroidInjectIdenticalRecoveryImplementations(t *testing.T) {
	pairs := [][]string{
		{"android_recovery.js", "mobile-recovery.js"},
		{"hook_recovery.js", "hook-recovery.js"},
		{"recovery_hook.js", "recovery-hook.js"},
		{"export_privacy.js", "export-privacy.js"},
		{"proto_main.js", "proto-main.js"},
		{"content_core.js", "content-core.js"},
	}
	
	for _, pair := range pairs {
		a := pair[0]
		b := pair[1]
		
		aContent, err1 := ioutil.ReadFile(filepath.Join(rawPath, a))
		bContent, err2 := ioutil.ReadFile(filepath.Join(iosPath, b))
		
		if err1 != nil || err2 != nil {
			t.Fatalf("Error reading files: %v, %v", err1, err2)
		}
		
		if !reflect.DeepEqual(aContent, bContent) {
			t.Errorf("Files %s and %s are not identical", a, b)
		}
	}
}

func TestConnectionOffStopsCompanionChatDeliveryOnResumesWithoutTouchingPlayer(t *testing.T) {
	for _, ios := range []bool{false, true} {
		s := setup(ios)
		
		if cmdFunc, ok := s.api["command"]; ok {
			// Connection off
			cmdFunc.(func(string, map[string]interface{}))("set-connection", map[string]interface{}{
				"enabled": false,
			})
		}
		
		s.dispatch(map[string]interface{}{
			"type": "chat-message",
			"chatMessage": map[string]interface{}{
				"content": "hidden from Companion",
			},
		})
		
		chatCount := 0
		for _, event := range s.events {
			if eventType, ok := event["type"].(string); ok && eventType == "chat" {
				chatCount++
			}
		}
		
		if chatCount != 0 {
			t.Errorf("Expected 0 chat events, got %d", chatCount)
		}
		
		if cmdFunc, ok := s.api["command"]; ok {
			// Connection on
			cmdFunc.(func(string, map[string]interface{}))("set-connection", map[string]interface{}{
				"enabled": true,
			})
		}
		
		s.dispatch(map[string]interface{}{
			"type": "chat-message",
			"chatMessage": map[string]interface{}{
				"content": "visible",
			},
		})
		
		chatCount = 0
		for _, event := range s.events {
			if eventType, ok := event["type"].(string); ok && eventType == "chat" {
				chatCount++
			}
		}
		
		if chatCount != 1 {
			t.Errorf("Expected 1 chat event, got %d", chatCount)
		}
		
		if *s.plays != 0 {
			t.Errorf("Expected 0 plays, got %d", *s.plays)
		}
	}
}

func main() {
	testing.Init()
	tests := []testing.InternalTest{
		{
			Name: "TestPlayerRecoveryWaitsConfiguredIntervalOnceAndNeverTouchesNavigation",
			F:    TestPlayerRecoveryWaitsConfiguredIntervalOnceAndNeverTouchesNavigation,
		},
		{
			Name: "TestUserPauseAndVLCCancelPendingRecovery",
			F:    TestUserPauseAndVLCCancelPendingRecovery,
		},
		{
			Name: "TestMediaProgressCancelsAttemptWithoutReplacingMedia",
			F:    TestMediaProgressCancelsAttemptWithoutReplacingMedia,
		},
		{
			Name: "TestCaptionWebsocketActivityExpiresIndependentlyFromMenu",
			F:    TestCaptionWebsocketActivityExpiresIndependentlyFromMenu,
		},
		{
			Name: "TestAndroidUsesByteIdenticalBrowserControllerAndProtocolParser",
			F:    TestAndroidUsesByteIdenticalBrowserControllerAndProtocolParser,
		},
		{
			Name: "TestIOSWebKitBridgeReceivesCorrelatedRecoveryObservations",
			F:    TestIOSWebKitBridgeReceivesCorrelatedRecoveryObservations,
		},
		{
			Name: "TestIOSAndAndroidInjectIdenticalRecoveryImplementations",
			F:    TestIOSAndAndroidInjectIdenticalRecoveryImplementations,
		},
		{
			Name: "TestConnectionOffStopsCompanionChatDeliveryOnResumesWithoutTouchingPlayer",
			F:    TestConnectionOffStopsCompanionChatDeliveryOnResumesWithoutTouchingPlayer,
		},
	}
	
	matchAll := func(pat, str string) (bool, error) { return true, nil }
	testing.Main(matchAll, tests, nil, nil)
}
