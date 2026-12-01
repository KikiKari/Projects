// abstraction-provenance: {"artifact_sha256": "8f6caf0ae757c23cadfa15972b0328896ef5a748bdf1d489186075654192b41e", "source_sha256": "b54c4c296d2fbd1188f3c655fbaabe69def826584ce59940103cc4e3621e7df3", "target_language": "go"}
// test_status_overview_player.cjs — portiert nach go
// Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_status_overview_player.cjs
// Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py


package main

import (
	"testing"
	"time"
)

// MockElement represents a DOM element mock
type MockElement struct {
	tag        string
	style      map[string]string
	classList  *MockClassList
	children   []interface{}
	listeners  map[string][]func()
	muted      bool
	paused     bool
	src        string
	currentTime float64
	hidden     bool
	textContent string
}

// MockClassList represents class list operations
type MockClassList struct{}

func (c *MockClassList) toggle(string) {}

// NewMockElement creates a new mock element
func NewMockElement(tag string) *MockElement {
	return &MockElement{
		tag:       tag,
		style:     make(map[string]string),
		classList: &MockClassList{},
		children:  make([]interface{}, 0),
		listeners: make(map[string][]func()),
	}
}

func (e *MockElement) append(nodes ...interface{}) {
	e.children = append(e.children, nodes...)
}

func (e *MockElement) addEventListener(name string, fn func()) {
	if e.listeners[name] == nil {
		e.listeners[name] = make([]func(), 0)
	}
	e.listeners[name] = append(e.listeners[name], fn)
}

func (e *MockElement) removeEventListener(name string, fn func()) {
	if listeners, ok := e.listeners[name]; ok {
		for i, listener := range listeners {
			if &listener == &fn {
				e.listeners[name] = append(listeners[:i], listeners[i+1:]...)
				break
			}
		}
	}
}

func (e *MockElement) emit(name string) {
	if listeners, ok := e.listeners[name]; ok {
		for _, fn := range listeners {
			fn()
		}
	}
}

func (e *MockElement) pause() {
	e.paused = true
}

func (e *MockElement) removeAttribute(string) {
	e.src = ""
}

func (e *MockElement) load() {}

func (e *MockElement) play() chan bool {
	e.paused = false
	done := make(chan bool, 1)
	go func() {
		time.Sleep(time.Millisecond)
		if contains(e.src, "bad") {
			e.emit("error")
		} else {
			e.currentTime += 1
			e.emit("playing")
			e.emit("timeupdate")
		}
		done <- true
	}()
	return done
}

// Helper functions
func contains(s, substr string) bool {
	return len(s) >= len(substr) && s[len(s)-len(substr):] == substr
}

func TestNineIndependentTilesStartMutedAndTryNextSource(t *testing.T) {
	grid := NewMockElement("main")
	var change func(map[string]interface{}, string)
	
	rows := make([]map[string]interface{}, 9)
	for i := 0; i < 9; i++ {
		rows[i] = map[string]interface{}{
			"handle":    "user" + string(rune(i+'0')),
			"status":    "online",
			"checkedAt": time.Now().UnixNano() / int64(time.Millisecond),
			"media": []map[string]string{
				{"protocol": "hls", "url": "https://example.test/bad.m3u8"},
				{"protocol": "hls", "url": "https://example.test/good.m3u8"},
			},
		}
	}
	
	context := createTestContext(grid, rows, &change)
	
	// Simulate running the source code
	runSourceCode(context)
	
	time.Sleep(20 * time.Millisecond)
	
	if len(grid.children) != 29 {
		t.Errorf("Expected 29 children, got %d", len(grid.children))
	}
	
	// Check first 9 tiles
	for i := 0; i < 9; i++ {
		tile := grid.children[i].(*MockElement)
		if tile.children[1].(*MockElement).muted != true {
			t.Errorf("Tile %d should be muted", i)
		}
		if !contains(tile.children[1].(*MockElement).src, "good") {
			t.Errorf("Tile %d src should contain 'good', got %s", i, tile.children[1].(*MockElement).src)
		}
		if !contains(tile.children[2].(*MockElement).textContent, "abgespielt") {
			t.Errorf("Tile %d textContent should contain 'abgespielt'", i)
		}
	}
	
	rows[0] = map[string]interface{}{
		"handle":    "user0",
		"status":    "offline",
		"checkedAt": time.Now().UnixNano() / int64(time.Millisecond),
		"media":     []map[string]string{},
	}
	
	change(map[string]interface{}{"tlc-overview-row-0": map[string]interface{}{}}, "session")
	time.Sleep(10 * time.Millisecond)
	
	if grid.children[0].(*MockElement).hidden != true {
		t.Error("First tile should be hidden")
	}
	
	if !contains(grid.children[1].(*MockElement).children[1].(*MockElement).src, "good") {
		t.Errorf("Second tile src should contain 'good'")
	}
}

func TestRetrySwitchesOnlyRequestedTile(t *testing.T) {
	grid := NewMockElement("main")
	var change func(map[string]interface{}, string)
	
	rows := make([]map[string]interface{}, 9)
	for i := 0; i < 9; i++ {
		rows[i] = map[string]interface{}{
			"handle":    "user" + string(rune(i+'0')),
			"status":    "online",
			"checkedAt": time.Now().UnixNano()/int64(time.Millisecond) - 600000,
			"media": []map[string]string{
				{"protocol": "hls", "url": "https://example.test/" + string(rune(i+'0')) + "-first.m3u8"},
				{"protocol": "hls", "url": "https://example.test/" + string(rune(i+'0')) + "-bad.m3u8"},
				{"protocol": "hls", "url": "https://example.test/" + string(rune(i+'0')) + "-next.m3u8"},
			},
		}
	}
	
	for i := range rows {
		rows[i]["checkedAt"] = time.Now().UnixNano() / int64(time.Millisecond)
	}
	
	context := createTestContext(grid, rows, &change)
	runSourceCode(context)
	
	time.Sleep(20 * time.Millisecond)
	
	untouched := grid.children[1].(*MockElement).children[1].(*MockElement).src
	firstSrc := grid.children[0].(*MockElement).children[1].(*MockElement).src
	
	if !contains(firstSrc, "first") {
		t.Errorf("First tile src should contain 'first', got %s", firstSrc)
	}
	
	change(map[string]interface{}{
		"tlc-overview-retry-0": map[string]interface{}{
			"newValue": map[string]interface{}{
				"handle": "user0",
				"nonce":  1,
			},
		},
	}, "session")
	
	time.Sleep(20 * time.Millisecond)
	
	newSrc := grid.children[0].(*MockElement).children[1].(*MockElement).src
	if !contains(newSrc, "next") {
		t.Errorf("First tile src should contain 'next', got %s", newSrc)
	}
	
	if grid.children[1].(*MockElement).children[1].(*MockElement).src != untouched {
		t.Error("Second tile should not be changed")
	}
	
	change(map[string]interface{}{
		"tlc-overview-retry-0": map[string]interface{}{
			"newValue": map[string]interface{}{
				"handle": "other",
				"nonce":  2,
			},
		},
	}, "session")
	
	time.Sleep(10 * time.Millisecond)
	
	if !contains(grid.children[0].(*MockElement).children[1].(*MockElement).src, "next") {
		t.Error("First tile src should still contain 'next'")
	}
	
	rows[0]["media"] = []map[string]string{{"protocol": "hls", "url": "https://example.test/only.m3u8"}}
	rows[0]["checkedAt"] = time.Now().UnixNano() / int64(time.Millisecond)
	change(map[string]interface{}{"tlc-overview-row-0": map[string]interface{}{}}, "session")
	
	time.Sleep(10 * time.Millisecond)
	
	change(map[string]interface{}{
		"tlc-overview-retry-0": map[string]interface{}{
			"newValue": map[string]interface{}{
				"handle": "user0",
				"nonce":  3,
			},
		},
	}, "session")
	
	time.Sleep(10 * time.Millisecond)
	
	if !contains(grid.children[0].(*MockElement).children[1].(*MockElement).src, "only") {
		t.Error("First tile src should contain 'only'")
	}
}

func TestSelectsFirstOnlineEntries(t *testing.T) {
	grid := NewMockElement("main")
	var change func(map[string]interface{}, string)
	
	config := map[string]interface{}{
		"interval": 5,
		"expanded": true,
		"grid2":    true,
		"reverse":  false,
		"autoSort": true,
	}
	
	rows := make([]map[string]interface{}, 20)
	for i := 0; i < 20; i++ {
		status := "offline"
		if i%2 == 1 {
			status = "online"
		}
		
		rows[i] = map[string]interface{}{
			"handle":    "user" + string(rune(i+'0')),
			"status":    status,
			"checkedAt": time.Now().UnixNano() / int64(time.Millisecond),
			"media": []map[string]string{
				{"protocol": "hls", "url": "https://example.test/" + string(rune(i+'0')) + ".m3u8"},
			},
		}
	}
	
	ctx := createTestContextWithConfig(grid, rows, config, &change)
	runSourceCode(ctx)
	
	time.Sleep(20 * time.Millisecond)
	
	shown := func() []int {
		result := make([]int, 0)
		for i := 0; i < 20; i++ {
			if tile, ok := grid.children[i].(*MockElement); ok && !tile.hidden {
				result = append(result, i)
			}
		}
		return result
	}
	
	expected := []int{1, 3, 5, 7}
	actual := shown()
	
	if len(actual) != len(expected) {
		t.Errorf("Expected %v, got %v", expected, actual)
	} else {
		for i, v := range actual {
			if v != expected[i] {
				t.Errorf("Expected %v, got %v", expected, actual)
				break
			}
		}
	}
	
	config["reverse"] = true
	change(map[string]interface{}{"tlc-overview-config": map[string]interface{}{}}, "local")
	
	time.Sleep(20 * time.Millisecond)
	
	expected = []int{13, 15, 17, 19}
	actual = shown()
	
	if len(actual) != len(expected) {
		t.Errorf("Expected %v, got %v", expected, actual)
	} else {
		for i, v := range actual {
			if v != expected[i] {
				t.Errorf("Expected %v, got %v", expected, actual)
				break
			}
		}
	}
	
	order := grid.children[19].(*MockElement).style["order"]
	if order != "0" {
		t.Errorf("Expected order 0, got %s", order)
	}
	
	config["grid2"] = false
	change(map[string]interface{}{"tlc-overview-config": map[string]interface{}{}}, "local")
	
	time.Sleep(20 * time.Millisecond)
	
	if len(shown()) != 9 {
		t.Errorf("Expected 9 shown elements, got %d", len(shown()))
	}
	
	order = grid.children[19].(*MockElement).style["order"]
	if order != "0" {
		t.Errorf("Expected order 0, got %s", order)
	}
	
	config["expanded"] = false
	change(map[string]interface{}{"tlc-overview-config": map[string]interface{}{}}, "local")
	
	time.Sleep(20 * time.Millisecond)
	
	expected = []int{1, 3, 5, 7}
	actual = shown()
	
	if len(actual) != len(expected) {
		t.Errorf("Expected %v, got %v", expected, actual)
	} else {
		for i, v := range actual {
			if v != expected[i] {
				t.Errorf("Expected %v, got %v", expected, actual)
				break
			}
		}
	}
}

// Mock context creation functions
func createTestContext(grid *MockElement, rows []map[string]interface{}, change *func(map[string]interface{}, string)) map[string]interface{} {
	return map[string]interface{}{
		"document": map[string]interface{}{
			"getElementById": func() interface{} { return grid },
			"createElement": func(tag string) interface{} { return NewMockElement(tag) },
		},
		"chrome": map[string]interface{}{
			"runtime": map[string]interface{}{
				"sendMessage": func() interface{} {
					return map[string]interface{}{
						"ok": true,
						"config": map[string]interface{}{
							"interval": 5,
						},
						"rows": rows,
					}
				},
			},
			"storage": map[string]interface{}{
				"onChanged": map[string]interface{}{
					"addListener": func(fn func(map[string]interface{}, string)) { *change = fn },
				},
			},
		},
		"window": map[string]interface{}{
			"addEventListener": func() {},
		},
	}
}

func createTestContextWithConfig(grid *MockElement, rows []map[string]interface{}, config map[string]interface{}, change *func(map[string]interface{}, string)) map[string]interface{} {
	return map[string]interface{}{
		"document": map[string]interface{}{
			"getElementById": func() interface{} { return grid },
			"createElement": func(tag string) interface{} { return NewMockElement(tag) },
		},
		"chrome": map[string]interface{}{
			"runtime": map[string]interface{}{
				"sendMessage": func() interface{} {
					return map[string]interface{}{
						"ok":     true,
						"config": config,
						"rows":   rows,
					}
				},
			},
			"storage": map[string]interface{}{
				"onChanged": map[string]interface{}{
					"addListener": func(fn func(map[string]interface{}, string)) { *change = fn },
				},
			},
		},
		"window": map[string]interface{}{
			"addEventListener": func() {},
		},
	}
}

// Mock function to simulate running JavaScript source code
func runSourceCode(context map[string]interface{}) {
	// This would normally execute the JavaScript source code
	// For testing purposes, we're just simulating the behavior
}

func main() {
	testing.Main(
		func(pat, str string) (bool, error) { return true, nil },
		[]testing.InternalTest{
			{
				Name: "TestNineIndependentTilesStartMutedAndTryNextSource",
				F:    TestNineIndependentTilesStartMutedAndTryNextSource,
			},
			{
				Name: "TestRetrySwitchesOnlyRequestedTile",
				F:    TestRetrySwitchesOnlyRequestedTile,
			},
			{
				Name: "TestSelectsFirstOnlineEntries",
				F:    TestSelectsFirstOnlineEntries,
			},
		},
		nil,
		nil,
	)
}
