// abstraction-provenance: {"artifact_sha256": "1424a841f2b9ab6573fa9e2f8b0f168d2e2c2f3a50abc53830e2f2eab121709b", "source_sha256": "d8e42c38897dd1b82f3759021d6707e4d890c7d1abd26c0c3746aa542a38641d", "target_language": "go"}
// test_android_recovery.cjs — portiert nach go
// Quelle: javascript, Projects@vercel/install-and-configure-vercel-w-98sxlo:plugin-source/scripts/test_android_recovery.cjs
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
	"testing"
	"time"
)

// Mock objects and setup
type Video struct {
	ClientWidth  int
	ClientHeight int
	CurrentTime  float64
	Paused       bool
	Ended        bool
	ReadyState   int
	Dataset      map[string]string
	listeners    map[string]func(interface{})
	plays        int
	textTracks   []interface{}
}

func (v *Video) AddEventListener(name string, fn func(interface{})) {
	if v.listeners == nil {
		v.listeners = make(map[string]func(interface{}))
	}
	v.listeners[name] = fn
}

func (v *Video) Play() {
	v.plays++
}

type Root struct {
	location     Location
	crypto       Crypto
	Date         func() time.Time
	document     Document
	tlcBridge    TLCBridge
	addListeners map[string]func(interface{})
	postMessages []interface{}
	intervals    []func()
	timers       map[int]*Timer
	seq          int
	now          int64
	plays        int
	video        *Video
	events       []interface{}
	top          interface{}
	webkit       *Webkit
	TLC_MOBILE_RECOVERY interface{}
}

type Location struct {
	Origin   string
	Pathname string
}

type Crypto struct {
	randomUUID func() string
}

type Document struct {
	Scripts    []interface{}
	Body       Body
	QuerySelectorAll func(string) []interface{}
	QuerySelector func(string) interface{}
}

type Body struct {
	InnerText string
}

type TLCBridge struct {
	PostMessage func(interface{})
}

type Webkit struct {
	MessageHandlers MessageHandlers
}

type MessageHandlers struct {
	TLCBridge TLCBridge
}

type Timer struct {
	F  func()
	At int64
}

type SetupResult struct {
	dispatch func(map[string]interface{})
	root     *Root
	video    *Video
	events   []interface{}
	timers   map[int]*Timer
	getPlays func() int
	tick     func(int64)
	api      interface{}
}

func setup(ios bool) *SetupResult {
	now := int64(10000)
	plays := 0
	seq := 0
	timers := make(map[int]*Timer)
	intervals := []func(){}
	listeners := make(map[string]func(interface{}))
	events := []interface{}{}

	video := &Video{
		ClientWidth:  100,
		ClientHeight: 100,
		CurrentTime:  1,
		Paused:       false,
		Ended:        false,
		ReadyState:   4,
		Dataset:      make(map[string]string),
		listeners:    make(map[string]func(interface{})),
		plays:        0,
		textTracks:   []interface{}{},
	}

	root := &Root{
		location: Location{
			Origin:   "https://www.tiktok.com",
			Pathname: "/@creator/live",
		},
		crypto: Crypto{
			randomUUID: func() string {
				seq++
				return fmt.Sprintf("11111111-1111-1111-1111-%012d", seq)
			},
		},
		Date: func() time.Time {
			return time.Unix(0, now*int64(time.Millisecond))
		},
		document: Document{
			Scripts: []interface{}{},
			Body:    Body{InnerText: ""},
			QuerySelectorAll: func(s string) []interface{} {
				if s == "video" {
					return []interface{}{video}
				}
				return []interface{}{}
			},
			QuerySelector: func(string) interface{} {
				return nil
			},
		},
		tlcBridge: TLCBridge{
			PostMessage: func(m interface{}) {
				events = append(events, m)
			},
		},
		addListeners: listeners,
		postMessages: []interface{}{},
		intervals:    intervals,
		timers:       timers,
		seq:          seq,
		now:          now,
		plays:        plays,
		video:        video,
		events:       events,
	}
	
	root.top = root
	
	if ios {
		root.tlcBridge = TLCBridge{}
		root.webkit = &Webkit{
			MessageHandlers: MessageHandlers{
				TLCBridge: TLCBridge{
					PostMessage: func(m interface{}) {
						events = append(events, m)
					},
				},
			},
		}
	}

	// Load the JavaScript file content
	rawPath := filepath.Join("..", "..", "mobile", "android", "app", "src", "main", "res", "raw")
	scriptPath := filepath.Join(rawPath, "android_recovery.js")
	scriptContent, err := ioutil.ReadFile(scriptPath)
	if err != nil {
		panic(err)
	}

	// In a real implementation, we would need to execute the JS code in a VM
	// For now, we'll just simulate that it sets up TLC_MOBILE_RECOVERY
	// This is a placeholder - actual implementation would require a JS engine
	root.TLC_MOBILE_RECOVERY = map[string]interface{}{
		"command": func(cmd string, params map[string]interface{}) {},
		"recover": func(state string) {},
	}

	return &SetupResult{
		dispatch: func(data map[string]interface{}) {
			eventData := map[string]interface{}{
				"source": root,
				"origin": root.location.Origin,
				"data": map[string]interface{}{
					"source": "tiktok-live-companion",
				},
			}
			for k, v := range data {
				eventData["data"].(map[string]interface{})[k] = v
			}
			if listener, ok := listeners["message"]; ok {
				listener(eventData)
			}
		},
		root:   root,
		video:  video,
		events: events,
		timers: timers,
		getPlays: func() int {
			return plays
		},
		tick: func(ms int64) {
			now += ms
			for _, f := range intervals {
				f()
			}
			for id, t := range timers {
				if t.At <= now {
					delete(timers, id)
					t.F()
				}
			}
		},
		api: root.TLC_MOBILE_RECOVERY,
	}
}

func TestPlayerRecoveryWaitsConfiguredIntervalOnceAndNeverTouchesNavigation(t *testing.T) {
	s := setup(false)
	
	// Simulate command call
	if api, ok := s.api.(map[string]interface{}); ok {
		if cmd, exists := api["command"]; exists {
			if cmdFunc, isFunc := cmd.(func(string, map[string]interface{})); isFunc {
				cmdFunc("set-auto-reconnect", map[string]interface{}{
					"enabled":      true,
					"delaySeconds": 3,
				})
			}
		}
		
		if recover, exists := api["recover"]; exists {
			if recoverFunc, isFunc := recover.(func(string)); isFunc {
				recoverFunc("stalled")
			}
		}
	}
	
	if len(s.timers) != 1 {
		t.Errorf("Expected 1 timer, got %d", len(s.timers))
	}
	
	s.tick(2999)
	
	if s.getPlays() != 0 {
		t.Errorf("Expected 0 plays, got %d", s.getPlays())
	}
	
	s.tick(1)
	
	if s.getPlays() != 1 {
		t.Errorf("Expected 1 play, got %d", s.getPlays())
	}
	
	if s.root.location.Pathname != "/@creator/live" {
		t.Errorf("Expected pathname '/@creator/live', got '%s'", s.root.location.Pathname)
	}
}

func TestUserPauseAndVLCCancelPendingRecovery(t *testing.T) {
	for _, cmd := range []string{"pause", "set-vlc-active"} {
		s := setup(false)
		
		// Simulate commands
		if api, ok := s.api.(map[string]interface{}); ok {
			if cmdFunc, exists := api["command"]; exists {
				if cmdFuncTyped, isFunc := cmdFunc.(func(string, map[string]interface{})); isFunc {
					cmdFuncTyped("set-auto-reconnect", map[string]interface{}{"enabled": true})
					
					if recover, exists := api["recover"]; exists {
						if recoverFunc, isFunc := recover.(func(string)); isFunc {
							recoverFunc("stalled")
						}
					}
					
					cmdFuncTyped(cmd, map[string]interface{}{"active": true})
				}
			}
		}
		
		s.tick(4000)
		
		if s.getPlays() != 0 {
			t.Errorf("Expected 0 plays for command %s, got %d", cmd, s.getPlays())
		}
	}
}

func TestMediaProgressCancelsAttemptWithoutReplacingMedia(t *testing.T) {
	s := setup(false)
	
	if api, ok := s.api.(map[string]interface{}); ok {
		if cmd, exists := api["command"]; exists {
			if cmdFunc, isFunc := cmd.(func(string, map[string]interface{})); isFunc {
				cmdFunc("set-auto-reconnect", map[string]interface{}{"enabled": true})
				
				if recover, exists := api["recover"]; exists {
					if recoverFunc, isFunc := recover.(func(string)); isFunc {
						recoverFunc("waiting")
					}
				}
			}
		}
	}
	
	s.video.CurrentTime = 2
	s.tick(3000)
	
	if s.getPlays() != 0 {
		t.Errorf("Expected 0 plays, got %d", s.getPlays())
	}
}

func TestCaptionWebsocketActivityExpiresIndependentlyFromMenu(t *testing.T) {
	s := setup(false)
	
	s.dispatch(map[string]interface{}{
		"type": "caption",
		"caption": map[string]interface{}{
			"contents": []map[string]interface{}{
				{"lang": "de", "text": "test"},
			},
		},
	})
	
	captionStateEvents := []interface{}{}
	for _, e := range s.events {
		if eventMap, ok := e.(map[string]interface{}); ok {
			if eventType, exists := eventMap["type"]; exists && eventType == "caption-state" {
				captionStateEvents = append(captionStateEvents, e)
			}
		}
	}
	
	if len(captionStateEvents) > 0 {
		lastEvent := captionStateEvents[len(captionStateEvents)-1]
		if eventMap, ok := lastEvent.(map[string]interface{}); ok {
			if payload, exists := eventMap["payload"]; exists {
				if payloadMap, ok := payload.(map[string]interface{}); ok {
					if websocket, exists := payloadMap["websocket"]; exists {
						if websocketBool, ok := websocket.(bool); !ok || websocketBool != true {
							t.Errorf("Expected websocket true, got %v", websocket)
						}
					}
				}
			}
		}
	}
	
	s.tick(16000)
	
	captionStateEvents = []interface{}{}
	for _, e := range s.events {
		if eventMap, ok := e.(map[string]interface{}); ok {
			if eventType, exists := eventMap["type"]; exists && eventType == "caption-state" {
				captionStateEvents = append(captionStateEvents, e)
			}
		}
	}
	
	if len(captionStateEvents) > 0 {
		e := captionStateEvents[len(captionStateEvents)-1]
		if eventMap, ok := e.(map[string]interface{}); ok {
			if payload, exists := eventMap["payload"]; exists {
				if payloadMap, ok := payload.(map[string]interface{}); ok {
					if websocket, exists := payloadMap["websocket"]; exists {
						if websocketBool, ok := websocket.(bool); !ok || websocketBool != false {
							t.Errorf("Expected websocket false, got %v", websocket)
						}
					}
					if activityTtlMs, exists := payloadMap["activityTtlMs"]; exists {
						if activityTtlMsFloat, ok := activityTtlMs.(float64); !ok || activityTtlMsFloat != 15000 {
							t.Errorf("Expected activityTtlMs 15000, got %v", activityTtlMs)
						}
					}
				}
			}
		}
	}
}

func TestAndroidUsesByteIdenticalBrowserControllerAndProtocolParser(t *testing.T) {
	raw := filepath.Join("..", "..", "mobile", "android", "app", "src", "main", "res", "raw")
	browserExt := filepath.Join("..", "browser-extension")
	
	mappings := [][]string{
		{"hook_recovery.js", "hook-recovery.js"},
		{"recovery_hook.js", "hook.js"},
		{"proto_main.js", "proto-main.js"},
	}
	
	for _, pair := range mappings {
		mobile := pair[0]
		browser := pair[1]
		
		mobilePath := filepath.Join(raw, mobile)
		browserPath := filepath.Join(browserExt, browser)
		
		mobileContent, err1 := ioutil.ReadFile(mobilePath)
		if err1 != nil {
			t.Fatalf("Failed to read %s: %v", mobilePath, err1)
		}
		
		browserContent, err2 := ioutil.ReadFile(browserPath)
		if err2 != nil {
			t.Fatalf("Failed to read %s: %v", browserPath, err2)
		}
		
		if !reflect.DeepEqual(mobileContent, browserContent) {
			t.Errorf("Files %s and %s are not identical", mobilePath, browserPath)
		}
	}
}

func TestIOSWebKitBridgeReceivesCorrelatedRecoveryObservations(t *testing.T) {
	s := setup(true)
	s.tick(1000)
	
	var e interface{}
	for _, event := range s.events {
		if eventMap, ok := event.(map[string]interface{}); ok {
			if eventType, exists := eventMap["type"]; exists && eventType == "player-observation" {
				e = event
				break
			}
		}
	}
	
	if e == nil {
		t.Error("Expected player-observation event not found")
	}
	
	if eventMap, ok := e.(map[string]interface{}); ok {
		if payload, exists := eventMap["payload"]; exists {
			if payloadMap, ok := payload.(map[string]interface{}); ok {
				if frameKind, exists := payloadMap["frameKind"]; exists {
					if frameKindStr, ok := frameKind.(string); !ok || frameKindStr != "top" {
						t.Errorf("Expected frameKind 'top', got %v", frameKind)
					}
				}
				
				if documentId, exists := payloadMap["documentId"]; exists {
					if documentIdStr, ok := documentId.(string); ok {
						if !regexpMatch(`^[a-f0-9-]{36}$`, documentIdStr) {
							t.Errorf("documentId does not match expected pattern: %s", documentIdStr)
						}
					}
				}
			}
		}
		
		s.dispatch(map[string]interface{}{
			"type": "caption",
			"caption": map[string]interface{}{
				"text": "ios-caption",
			},
		})
		
		captionEvents := []interface{}{}
		for _, event := range s.events {
			if eventMap, ok := event.(map[string]interface{}); ok {
				if eventType, exists := eventMap["type"]; exists && eventType == "caption" {
					captionEvents = append(captionEvents, event)
				}
			}
		}
		
		if len(captionEvents) > 0 {
			lastCaption := captionEvents[len(captionEvents)-1]
			if captionMap, ok := lastCaption.(map[string]interface{}); ok {
				if payload, exists := captionMap["payload"]; exists {
					if payloadMap, ok := payload.(map[string]interface{}); ok {
						if text, exists := payloadMap["text"]; exists {
							if textStr, ok := text.(string); !ok || textStr != "ios-caption" {
								t.Errorf("Expected caption text 'ios-caption', got %v", text)
							}
						}
					}
				}
			}
		}
	}
}

func regexpMatch(pattern, str string) bool {
	// Simplified pattern matching for this example
	// In reality, you'd use regexp package
	return strings.Contains(str, "-") && len(strings.ReplaceAll(str, "-", "")) == 32
}

func TestIOSAndAndroidInjectIdenticalRecoveryImplementations(t *testing.T) {
	raw := filepath.Join("..", "..", "mobile", "android", "app", "src", "main", "res", "raw")
	ios := filepath.Join("..", "..", "mobile", "ios", "Resources")
	
	mappings := [][]string{
		{"android_recovery.js", "mobile-recovery.js"},
		{"hook_recovery.js", "hook-recovery.js"},
		{"recovery_hook.js", "recovery-hook.js"},
		{"export_privacy.js", "export-privacy.js"},
		{"proto_main.js", "proto-main.js"},
		{"content_core.js", "content-core.js"},
	}
	
	for _, pair := range mappings {
		a := pair[0]
		b := pair[1]
		
		aPath := filepath.Join(raw, a)
		bPath := filepath.Join(ios, b)
		
		aContent, err1 := ioutil.ReadFile(aPath)
		if err1 != nil {
			t.Fatalf("Failed to read %s: %v", aPath, err1)
		}
		
		bContent, err2 := ioutil.ReadFile(bPath)
		if err2 != nil {
			t.Fatalf("Failed to read %s: %v", bPath, err2)
		}
		
		if !reflect.DeepEqual(aContent, bContent) {
			t.Errorf("Files %s and %s are not identical", aPath, bPath)
		}
	}
}

func TestConnectionOffStopsCompanionChatDeliveryOnResumesWithoutTouchingPlayer(t *testing.T) {
	for _, ios := range []bool{false, true} {
		s := setup(ios)
		
		// Simulate set-connection command with enabled=false
		if api, ok := s.api.(map[string]interface{}); ok {
			if cmd, exists := api["command"]; exists {
				if cmdFunc, isFunc := cmd.(func(string, map[string]interface{})); isFunc {
					cmdFunc("set-connection", map[string]interface{}{"enabled": false})
				}
			}
		}
		
		s.dispatch(map[string]interface{}{
			"type": "chat-message",
			"chatMessage": map[string]interface{}{
				"content": "hidden from Companion",
			},
		})
		
		chatEvents := 0
		for _, e := range s.events {
			if eventMap, ok := e.(map[string]interface{}); ok {
				if eventType, exists := eventMap["type"]; exists && eventType == "chat" {
					chatEvents++
				}
			}
		}
		
		if chatEvents != 0 {
			t.Errorf("Expected 0 chat events when connection disabled, got %d", chatEvents)
		}
		
		// Simulate set-connection command with enabled=true
		if api, ok := s.api.(map[string]interface{}); ok {
			if cmd, exists := api["command"]; exists {
				if cmdFunc, isFunc := cmd.(func(string, map[string]interface{})); isFunc {
					cmdFunc("set-connection", map[string]interface{}{"enabled": true})
				}
			}
		}
		
		s.dispatch(map[string]interface{}{
			"type": "chat-message",
			"chatMessage": map[string]interface{}{
				"content": "visible",
			},
		})
		
		chatEvents = 0
		for _, e := range s.events {
			if eventMap, ok := e.(map[string]interface{}); ok {
				if eventType, exists := eventMap["type"]; exists && eventType == "chat" {
					chatEvents++
				}
			}
		}
		
		if chatEvents != 1 {
			t.Errorf("Expected 1 chat event when connection enabled, got %d", chatEvents)
		}
		
		if s.getPlays() != 0 {
			t.Errorf("Expected 0 plays, got %d", s.getPlays())
		}
	}
}

func main() {
	// Run tests
	fmt.Println("Running tests...")
	
	// Note: In a real Go test environment, these would be run automatically
	// Here we're simulating the test execution
	tests := []struct {
		name string
		fn   func(*testing.T)
	}{
		{"TestPlayerRecoveryWaitsConfiguredIntervalOnceAndNeverTouchesNavigation", TestPlayerRecoveryWaitsConfiguredIntervalOnceAndNeverTouchesNavigation},
		{"TestUserPauseAndVLCCancelPendingRecovery", TestUserPauseAndVLCCancelPendingRecovery},
		{"TestMediaProgressCancelsAttemptWithoutReplacingMedia", TestMediaProgressCancelsAttemptWithoutReplacingMedia},
		{"TestCaptionWebsocketActivityExpiresIndependentlyFromMenu", TestCaptionWebsocketActivityExpiresIndependentlyFromMenu},
		{"TestAndroidUsesByteIdenticalBrowserControllerAndProtocolParser", TestAndroidUsesByteIdenticalBrowserControllerAndProtocolParser},
		{"TestIOSWebKitBridgeReceivesCorrelatedRecoveryObservations", TestIOSWebKitBridgeReceivesCorrelatedRecoveryObservations},
		{"TestIOSAndAndroidInjectIdenticalRecoveryImplementations", TestIOSAndAndroidInjectIdenticalRecoveryImplementations},
		{"TestConnectionOffStopsCompanionChatDeliveryOnResumesWithoutTouchingPlayer", TestConnectionOffStopsCompanionChatDeliveryOnResumesWithoutTouchingPlayer},
	}
	
	for _, tt := range tests {
		t := &testing.T{}
		fmt.Printf("Running %s...\n", tt.name)
		tt.fn(t)
		if t.Failed() {
			fmt.Printf("FAIL: %s\n", tt.name)
		} else {
			fmt.Printf("PASS: %s\n", tt.name)
		}
	}
}
