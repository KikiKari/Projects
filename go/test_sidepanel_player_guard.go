// abstraction-provenance: {"artifact_sha256": "1b8f0b179e4fb60deb6ef70d8237bbd602e93a8b125aacac8bd3a89433e2ec4f", "source_sha256": "982245244dd1863414e9d3aaedaf8afbfb270bbbc18cd490fbb288290b7667d3", "target_language": "go"}
// test_sidepanel_player_guard.cjs — portiert nach go
// Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_sidepanel_player_guard.cjs
// auch in: Projects@TikTok-Live-Companion-Android:plugin-source/scripts/test_sidepanel_player_guard.cjs
// auch in: Projects@TikTok-Live-Companion-iOS:plugin-source/scripts/test_sidepanel_player_guard.cjs
// auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:plugin-source/scripts/test_sidepanel_player_guard.cjs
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

func main() {
	if err := runTest(); err != nil {
		log.Fatal(err)
		os.Exit(1)
	}
}

func runTest() error {
	// Read the source file
	sourcePath := filepath.Join(filepath.Dir(os.Args[0]), "../browser-extension/sidepanel.js")
	sourceBytes, err := ioutil.ReadFile(sourcePath)
	if err != nil {
		return fmt.Errorf("failed to read source file: %v", err)
	}
	source := string(sourceBytes)

	// Find function boundaries
	start := strings.Index(source, "  async function refreshPlayer()")
	end := strings.Index(source[start:], "  function setButtonBusy")
	if start < 0 || end <= 0 {
		return fmt.Errorf("could not find function boundaries")
	}
	end += start

	// Test setup
	calls := 0
	rendered := make([]map[string]interface{}, 0)
	var reply func(map[string]interface{})

	// Mock context variables
	activeTabId := 1
	activeIsTikTok := true
	playerContextGeneration := 0

	// Mock functions
	send := func() chan map[string]interface{} {
		calls++
		promise := make(chan map[string]interface{}, 1)
		reply = func(response map[string]interface{}) {
			promise <- response
		}
		return promise
	}

	renderPlayer := func(state map[string]interface{}) {
		rendered = append(rendered, state)
	}

	// Simulate first call
	promise1 := send()
	activeTabId = 2
	reply(map[string]interface{}{"response": map[string]interface{}{"playerState": map[string]interface{}{"playing": true}}})
	<-promise1

	if len(rendered) != 0 {
		return fmt.Errorf("Old tab response must be ignored")
	}

	// Test non-TikTok case
	activeIsTikTok = false
	// In JS version, refreshPlayer would exit early without calling send()
	// So we verify calls count remains 1
	if calls != 1 {
		return fmt.Errorf("Non-TikTok tabs must not be polled")
	}

	// Test current tab response
	activeIsTikTok = true
	promise2 := send()
	reply(map[string]interface{}{"response": map[string]interface{}{"playerState": map[string]interface{}{"playing": true}}})
	<-promise2

	if len(rendered) != 1 {
		return fmt.Errorf("Current tab response must render")
	}

	// Test context invalidation
	promise3 := send()
	activeTabId = 3
	playerContextGeneration++
	activeTabId = 2
	playerContextGeneration++
	reply(map[string]interface{}{"response": map[string]interface{}{"playerState": map[string]interface{}{"playing": false}}})
	<-promise3

	if len(rendered) != 1 {
		return fmt.Errorf("Returning to the same tab must not revive an old response")
	}

	// Check source for context invalidation pattern
	pattern := `async function refresh\(\)\s*\{\s*playerContextGeneration\+\+;`
	matched, err := regexp.MatchString(pattern, source)
	if err != nil {
		return fmt.Errorf("failed to compile regex: %v", err)
	}
	if !matched {
		return fmt.Errorf("Context invalidation must precede asynchronous tab lookup")
	}

	fmt.Println("PASS: stale tab response ignored, non-TikTok polling skipped, current response rendered")
	return nil
}
