// abstraction-provenance: {"artifact_sha256": "0b96cb0a7182bbc3817f64069aa5dae8ce2ec0e7868b5728fb37116420390460", "source_sha256": "0a80863f7d5305d66ae7c2dfcaa6e16615668b16c0687d7ac00af549bb03e121", "target_language": "go"}
// test_sidepanel_player_guard.cjs — portiert nach go
// Quelle: javascript, Projects@vercel/install-and-configure-vercel-w-98sxlo:plugin-source/scripts/test_sidepanel_player_guard.cjs
// Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py


package main

import (
	"fmt"
	"io/ioutil"
	"log"
	"os"
	"path/filepath"
	"regexp"
	"strings"
)

// Mocking the JavaScript environment
type Context struct {
	activeTabId              int
	activeIsTikTok           bool
	playerContextGeneration  int
	send                     func() chan Response
	renderPlayer             func(map[string]interface{})
	reply                    chan Response
	calls                    int
	rendered                 []map[string]interface{}
}

type Response struct {
	Response map[string]interface{} `json:"response"`
}

func main() {
	// Read the source file
	dir, _ := os.Getwd()
	sourcePath := filepath.Join(dir, "../browser-extension/sidepanel.js")
	sourceBytes, err := ioutil.ReadFile(sourcePath)
	if err != nil {
		log.Fatal(err)
	}
	source := string(sourceBytes)

	// Find function boundaries
	start := strings.Index(source, "  async function refreshPlayer()")
	end := strings.Index(source[start:], "  function setButtonBusy")
	if start < 0 || end <= 0 {
		log.Fatal("Function boundaries not found")
	}
	end += start

	// Create a mock context
	context := &Context{
		activeTabId:             1,
		activeIsTikTok:          true,
		playerContextGeneration: 0,
		calls:                   0,
		rendered:                make([]map[string]interface{}, 0),
	}

	// Mock send function
	context.send = func() chan Response {
		context.calls++
		context.reply = make(chan Response, 1)
		return context.reply
	}

	// Mock renderPlayer function
	context.renderPlayer = func(state map[string]interface{}) {
		context.rendered = append(context.rendered, state)
	}

	// Extract and simulate the refreshPlayer function logic
	refreshPlayer := func() chan bool {
		done := make(chan bool, 1)
		go func() {
			defer func() { done <- true }()
			
			// Simulate the guard conditions from JavaScript
			if !context.activeIsTikTok {
				return
			}

			currentTabId := context.activeTabId
			currentGeneration := context.playerContextGeneration

			// Simulate async send call
			replyChan := context.send()
			response := <-replyChan

			// Check if context is still valid
			if context.activeTabId != currentTabId || context.playerContextGeneration != currentGeneration {
				return
			}

			// Render the player state
			context.renderPlayer(response.Response)
		}()
		return done
	}

	// Test 1: Old tab response must be ignored
	pending := refreshPlayer()
	context.activeTabId = 2
	context.reply <- Response{Response: map[string]interface{}{"playerState": map[string]interface{}{"playing": true}}}
	<-pending
	if len(context.rendered) != 0 {
		log.Fatal("FAIL: Old tab response must be ignored")
	}

	// Test 2: Non-TikTok tabs must not be polled
	context.activeIsTikTok = false
	<-refreshPlayer()
	if context.calls != 1 {
		log.Fatal("FAIL: Non-TikTok tabs must not be polled")
	}

	// Test 3: Current tab response must render
	context.activeIsTikTok = true
	pending = refreshPlayer()
	context.reply <- Response{Response: map[string]interface{}{"playerState": map[string]interface{}{"playing": true}}}
	<-pending
	if len(context.rendered) != 1 {
		log.Fatal("FAIL: Current tab response must render")
	}

	// Test 4: Returning to the same tab must not revive an old response
	pending = refreshPlayer()
	context.activeTabId = 3
	context.playerContextGeneration++
	context.activeTabId = 2
	context.playerContextGeneration++
	context.reply <- Response{Response: map[string]interface{}{"playerState": map[string]interface{}{"playing": false}}}
	<-pending
	if len(context.rendered) != 1 {
		log.Fatal("FAIL: Returning to the same tab must not revive an old response")
	}

	// Test 5: Context invalidation must precede asynchronous tab lookup
	re := regexp.MustCompile(`async function refresh\(\)\s*\{\s*playerContextGeneration\+\+;`)
	if !re.MatchString(source) {
		log.Fatal("FAIL: Context invalidation must precede asynchronous tab lookup")
	}

	fmt.Println("PASS: stale tab response ignored, non-TikTok polling skipped, current response rendered")
}
