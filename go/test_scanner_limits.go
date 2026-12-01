// abstraction-provenance: {"artifact_sha256": "c9b52e7eab5de29abb5624810e41ab47130df9ae2cbfc627885b9eb2905e6588", "source_sha256": "994fedde2bf4a37dd0a1c17fabe831ffea24f9660e322a06d93e42b0e44a96a7", "target_language": "go"}
// test_scanner_limits.cjs — portiert nach go
// Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_scanner_limits.cjs
// auch in: Projects@TikTok-Live-Companion-Android:plugin-source/scripts/test_scanner_limits.cjs
// auch in: Projects@TikTok-Live-Companion-iOS:plugin-source/scripts/test_scanner_limits.cjs
// auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:plugin-source/scripts/test_scanner_limits.cjs
// Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py


package main

import (
	"fmt"
	"io/ioutil"
	"math"
	"path/filepath"
	"runtime"
	"strings"
	"sync"
	"testing"
	"time"

	"github.com/robertkrimen/otto"
)

func main() {
	root := filepath.Dir(filepath.Dir(getCurrentFilePath()))
	sources := [][]interface{}{
		{"browser-extension/content.js", "  function explicitCardSummary", true},
		{"mobile-shared/webview-bridge.js", "  function primaryVideo", false},
	}

	for _, sourceInfo := range sources {
		file := sourceInfo[0].(string)
		end := sourceInfo[1].(string)
		// browser := sourceInfo[2].(bool) // Not used in original code

		sourceBytes, err := ioutil.ReadFile(filepath.Join(root, file))
		if err != nil {
			panic(err)
		}
		source := string(sourceBytes)

		startIndex := strings.Index(source, "  async function scanRecommendations(run)")
		endIndex := strings.Index(source, end)
		if startIndex == -1 || endIndex == -1 || endIndex <= startIndex {
			panic("Could not find function boundaries")
		}

		code := source[startIndex:endIndex]
		if len(code) <= 100 {
			panic("Code too short")
		}

		for _, n := range []int{1, 50, 51, 299, 300, 301} {
			testScanRecommendations(code, n)
		}

		fmt.Printf("PASS synthetic production scan loop: %s; 1,50,51,299,300,301\n", file)
	}
}

func testScanRecommendations(code string, n int) {
	vm := otto.New()

	// Create mock objects and functions
	vm.Set("root", map[string]interface{}{})
	vm.Set("scrollX", 0)
	vm.Set("scrollY", 0)
	vm.Set("innerHeight", 800)
	vm.Set("location", map[string]interface{}{"href": "https://www.tiktok.com/@creator/live"})
	vm.Set("Date", time.Now())
	
	// Mock MouseEvent class
	vm.Run(`var MouseEvent = function() {};`)
	
	// Mock setTimeout to execute immediately
	vm.Set("setTimeout", func(fn otto.Value) int {
		fn.Call(otto.NullValue())
		return 1
	})

	// Mock window object
	vm.Set("window", map[string]interface{}{
		"scrollX":   0,
		"scrollY":   0,
		"innerHeight": 800,
		"scrollTo":  func() {},
		"scrollBy":  func() {},
	})

	vm.Set("scrollTo", func() {})
	vm.Set("scrollBy", func() {})

	run := map[string]interface{}{
		"limit":     math.Min(float64(n), 300),
		"sourceUrl": "https://www.tiktok.com/@creator/live",
		"runId":     "test",
		"cancelled": false,
	}

	vm.Set("activeRecommendationScan", run)
	vm.Set("RECOMMENDATION_SCAN_MAX_ROUNDS", 12)
	vm.Set("RECOMMENDATION_SCAN_MAX_MS", 45000)

	// Create cards array
	cards := make([]map[string]interface{}, 301)
	for i := 0; i < 301; i++ {
		cards[i] = map[string]interface{}{
			"handle": fmt.Sprintf("creator%d", i),
			"card": map[string]interface{}{
				"scrollIntoView": func() {},
				"dispatchEvent":  func() {},
			},
		}
	}
	vm.Set("recommendationCards", func() []map[string]interface{} {
		return cards
	})

	vm.Set("recommendationItem", func(e map[string]interface{}, p int) map[string]interface{} {
		return map[string]interface{}{
			"handle":    e["handle"],
			"position":  p,
			"title":     strings.Repeat("x", 300),
		}
	})

	vm.Set("text", func(s interface{}) string {
		return fmt.Sprintf("%v", s)
	})

	// Capture updates
	var updates []map[string]interface{}
	var updatesMutex sync.Mutex

	vm.Set("emit", func(typeStr string, p map[string]interface{}) {
		updatesMutex.Lock()
		defer updatesMutex.Unlock()
		
		// Deep copy the object (simplified)
		updateCopy := make(map[string]interface{})
		for k, v := range p {
			updateCopy[k] = v
		}
		updates = append(updates, updateCopy)
	})

	vm.Set("emitRecommendationProgress", func(r interface{}, status string, items []interface{}) {
		updatesMutex.Lock()
		defer updatesMutex.Unlock()
		
		update := map[string]interface{}{
			"status": status,
			"items":  items,
		}
		updates = append(updates, update)
	})

	// Run the code
	_, err := vm.Run(code)
	if err != nil {
		panic(err)
	}

	// Get the scanRecommendations function
	scanFunc, err := vm.Get("scanRecommendations")
	if err != nil {
		panic(err)
	}

	// Call the function
	_, err = scanFunc.Call(otto.NullValue(), run)
	if err != nil {
		panic(err)
	}

	// Check assertions
	updatesMutex.Lock()
	defer updatesMutex.Unlock()
	
	if len(updates) == 0 {
		panic("No updates received")
	}

	lastUpdate := updates[len(updates)-1]
	if lastUpdate["status"] != "complete" {
		panic(fmt.Sprintf("Expected status 'complete', got '%v'", lastUpdate["status"]))
	}

	items := lastUpdate["items"].([]interface{})
	expectedItems := int(math.Min(float64(n), 300))
	if len(items) != expectedItems {
		panic(fmt.Sprintf("Expected %d items, got %d", expectedItems, len(items)))
	}

	if len(items) > 0 {
		lastItem := items[len(items)-1].(map[string]interface{})
		expectedPosition := int(math.Min(float64(n), 300))
		if lastItem["position"] != expectedPosition {
			panic(fmt.Sprintf("Expected position %d, got %v", expectedPosition, lastItem["position"]))
		}
	}
}

func getCurrentFilePath() string {
	_, file, _, _ := runtime.Caller(0)
	return file
}
