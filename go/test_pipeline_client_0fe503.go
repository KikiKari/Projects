// abstraction-provenance: {"artifact_sha256": "20566cdc0ed78e2545183bd8b89bef7b8b2a0f4bde881b6ba8ad30801cf70b79", "source_sha256": "0fe503378d960b547d45c597a390a046e4d115dc036760ca7ef605dec6f6f754", "target_language": "go"}
// test_pipeline_client.cjs — portiert nach go
// Quelle: javascript, Projects@vercel/install-and-configure-vercel-w-98sxlo:plugin-source/scripts/test_pipeline_client.cjs
// Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py


package main

import (
	"crypto/rand"
	"encoding/json"
	"fmt"
	"io/ioutil"
	"log"
	"math/big"
	"os"
	"path/filepath"
	"runtime"
	"sync"
	"testing"
	"time"

	"github.com/dop251/goja"
)

// Mock IndexedDB implementation
type mockDatabase struct {
	rows map[string]interface{}
	mu   sync.RWMutex
}

func newMockDatabase() *mockDatabase {
	return &mockDatabase{
		rows: make(map[string]interface{}),
	}
}

func (db *mockDatabase) transaction() *mockTransaction {
	return &mockTransaction{db: db}
}

type mockTransaction struct {
	db *mockDatabase
}

func (tx *mockTransaction) objectStore() *mockObjectStore {
	return &mockObjectStore{tx: tx}
}

type mockObjectStore struct {
	tx *mockTransaction
}

func (store *mockObjectStore) put(row map[string]interface{}) {
	store.tx.db.mu.Lock()
	defer store.tx.db.mu.Unlock()
	eventID := row["eventId"].(string)
	store.tx.db.rows[eventID] = deepCopy(row)
}

func (store *mockObjectStore) delete(id string) {
	store.tx.db.mu.Lock()
	defer store.tx.db.mu.Unlock()
	delete(store.tx.db.rows, id)
}

func (store *mockObjectStore) getAll() []interface{} {
	store.tx.db.mu.RLock()
	defer store.tx.db.mu.RUnlock()
	result := make([]interface{}, 0, len(store.tx.db.rows))
	for _, row := range store.tx.db.rows {
		result = append(result, deepCopy(row))
	}
	return result
}

// Storage mock
type mockStorage struct {
	data map[string]interface{}
	mu   sync.RWMutex
}

func newMockStorage(data map[string]interface{}) *mockStorage {
	return &mockStorage{
		data: data,
	}
}

func (s *mockStorage) get(keys interface{}) map[string]interface{} {
	s.mu.RLock()
	defer s.mu.RUnlock()
	
	var keyList []string
	if str, ok := keys.(string); ok {
		keyList = []string{str}
	} else if arr, ok := keys.([]string); ok {
		keyList = arr
	} else {
		keyList = []string{}
	}
	
	result := make(map[string]interface{})
	for _, key := range keyList {
		if val, exists := s.data[key]; exists {
			result[key] = val
		}
	}
	return result
}

func (s *mockStorage) set(values map[string]interface{}) {
	s.mu.Lock()
	defer s.mu.Unlock()
	for key, val := range values {
		s.data[key] = val
	}
}

// Client context
type clientContext struct {
	vm       *goja.Runtime
	api      goja.Value
	local    *mockStorage
	session  *mockStorage
	received []map[string]interface{}
	rows     *mockDatabase
}

func newClient() *clientContext {
	vm := goja.New()
	
	localData := map[string]interface{}{
		"tlc-settings": map[string]interface{}{
			"universalCaptionApiKey": "universal-secret",
			"pairingCode":            "pair-secret",
		},
	}
	
	sessionData := make(map[string]interface{})
	local := newMockStorage(localData)
	session := newMockStorage(sessionData)
	database := newMockDatabase()
	received := make([]map[string]interface{}, 0)
	
	// Setup global objects
	vm.Set("crypto", &cryptoGlobal{})
	vm.Set("indexedDB", &mockIndexedDB{database: database})
	vm.Set("AbortSignal", func(call goja.FunctionCall) goja.Value { return vm.ToValue(nil) })
	vm.Set("console", &consoleGlobal{})
	
	chromeObj := map[string]interface{}{
		"storage": map[string]interface{}{
			"local":  local,
			"session": session,
		},
		"runtime": map[string]interface{}{
			"id": "self",
		},
		"alarms": map[string]interface{}{
			"create": func(call goja.FunctionCall) goja.Value { return vm.ToValue(nil) },
			"onAlarm": map[string]interface{}{
				"addListener": func(call goja.FunctionCall) goja.Value { return vm.ToValue(nil) },
			},
		},
	}
	vm.Set("chrome", chromeObj)
	
	vm.Set("fetch", func(url string, options map[string]interface{}) *goja.Object {
		if url[len(url)-7:] == "/events" {
			body := options["body"].(string)
			var rowData map[string]interface{}
			json.Unmarshal([]byte(body), &rowData)
			received = append(received, rowData)
		}
		
		response := map[string]interface{}{
			"ok": true,
			"json": func() map[string]interface{} {
				return map[string]interface{}{
					"cursor": len(received),
				}
			},
		}
		return vm.ToValue(response).ToObject(vm)
	})
	
	// Read and execute pipeline client script
	dir, _ := os.Getwd()
	scriptPath := filepath.Join(dir, "../browser-extension/pipeline-client.js")
	scriptContent, err := ioutil.ReadFile(scriptPath)
	if err != nil {
		log.Fatal(err)
	}
	
	_, err = vm.RunString(string(scriptContent))
	if err != nil {
		log.Fatal(err)
	}
	
	api := vm.Get("TLCPipelines")
	
	return &clientContext{
		vm:       vm,
		api:      api,
		local:    local,
		session:  session,
		received: received,
		rows:     database,
	}
}

// Mock implementations
type cryptoGlobal struct{}

type mockIndexedDB struct {
	database *mockDatabase
}

func (idb *mockIndexedDB) open() *mockDatabase {
	return idb.database
}

type consoleGlobal struct{}

func (c *consoleGlobal) log(args ...interface{}) {
	fmt.Println(args...)
}

// Utility functions
func deepCopy(src interface{}) interface{} {
	// Simple deep copy implementation
	// In a real implementation, you'd want a more robust solution
	data, _ := json.Marshal(src)
	var dst interface{}
	json.Unmarshal(data, &dst)
	return dst
}

func waitForPromises() {
	// Simulate waiting for promises to resolve
	time.Sleep(10 * time.Millisecond)
	runtime.Gosched()
}

// Test function
func TestOneKeyTwoTabs(t *testing.T) {
	c := newClient()
	
	// Call start methods
	startMethod, _ := goja.AssertFunction(c.api.ToObject(c.vm).Get("start"))
	_, err := startMethod(goja.Undefined(), c.vm.ToValue(1), c.vm.ToValue("doc-a"))
	if err != nil {
		t.Fatal(err)
	}
	waitForPromises()
	
	_, err = startMethod(goja.Undefined(), c.vm.ToValue(2), c.vm.ToValue("doc-b"))
	if err != nil {
		t.Fatal(err)
	}
	waitForPromises()
	
	// Publish first message
	publishMethod, _ := goja.AssertFunction(c.api.ToObject(c.vm).Get("publish"))
	_, err = publishMethod(goja.Undefined(), 
		c.vm.ToValue(1), 
		c.vm.ToValue("chat"), 
		c.vm.ToValue(map[string]interface{}{"text": "first"}), 
		c.vm.ToValue("pair-secret"), 
		c.vm.ToValue("chat"), 
		c.vm.ToValue("doc-a"))
	if err != nil {
		t.Fatal(err)
	}
	waitForPromises()
	
	// Start third document
	_, err = startMethod(goja.Undefined(), c.vm.ToValue(1), c.vm.ToValue("doc-c"))
	if err != nil {
		t.Fatal(err)
	}
	waitForPromises()
	
	// Publish late message
	_, err = publishMethod(goja.Undefined(), 
		c.vm.ToValue(1), 
		c.vm.ToValue("chat"), 
		c.vm.ToValue(map[string]interface{}{"text": "late"}), 
		c.vm.ToValue("late"), 
		c.vm.ToValue("chat"), 
		c.vm.ToValue("doc-a"))
	if err != nil {
		t.Fatal(err)
	}
	waitForPromises()
	
	// Publish current message
	_, err = publishMethod(goja.Undefined(), 
		c.vm.ToValue(1), 
		c.vm.ToValue("chat"), 
		c.vm.ToValue(map[string]interface{}{"text": "current"}), 
		c.vm.ToValue("current"), 
		c.vm.ToValue("chat"))
	if err != nil {
		t.Fatal(err)
	}
	waitForPromises()
	
	// Wait for operations to complete
	for i := 0; i < 30; i++ {
		waitForPromises()
		
		// Call flush method
		flushMethod, _ := goja.AssertFunction(c.api.ToObject(c.vm).Get("flush"))
		_, err = flushMethod(goja.Undefined())
		if err != nil {
			t.Fatal(err)
		}
		waitForPromises()
	}
	
	// Assertions
	if len(c.rows.rows) != 0 {
		t.Errorf("Expected rows size to be 0, got %d", len(c.rows.rows))
	}
	
	// Filter chat messages
	chats := make([]map[string]interface{}, 0)
	for _, row := range c.received {
		if row["pipeline"] == "chat" && row["availability"] == "available" {
			chats = append(chats, row)
		}
	}
	
	documentIDs := make([]string, len(chats))
	for i, chat := range chats {
		documentIDs[i] = chat["documentId"].(string)
	}
	
	expectedDocIDs := []string{"doc-a", "doc-a", "doc-c"}
	if len(documentIDs) != len(expectedDocIDs) {
		t.Errorf("Expected document IDs length %d, got %d", len(expectedDocIDs), len(documentIDs))
	} else {
		for i, expected := range expectedDocIDs {
			if documentIDs[i] != expected {
				t.Errorf("Expected document ID %s at index %d, got %s", expected, i, documentIDs[i])
			}
		}
	}
	
	if len(chats) > 0 {
		if chats[0]["raw"] != "[credential removed]" {
			t.Errorf("Expected raw to be '[credential removed]', got %v", chats[0]["raw"])
		}
		
		if chats[0]["credentialsRedacted"] != true {
			t.Errorf("Expected credentialsRedacted to be true, got %v", chats[0]["credentialsRedacted"])
		}
	}
	
	// Find doc-b entry
	var b map[string]interface{}
	for _, row := range c.received {
		if row["documentId"] == "doc-b" {
			b = row
			break
		}
	}
	
	if len(chats) > 0 && b != nil {
		if chats[0]["tabId"] == b["tabId"] {
			t.Errorf("Expected tabId to be different between chats[0] and b")
		}
		
		if chats[0]["clientId"] != b["clientId"] {
			t.Errorf("Expected clientId to be the same between chats[0] and b")
		}
	}
	
	// Check unique event IDs
	eventIDs := make(map[string]bool)
	for _, row := range c.received {
		eventID := row["eventId"].(string)
		eventIDs[eventID] = true
	}
	
	if len(eventIDs) != len(c.received) {
		t.Errorf("Expected all eventIds to be unique, got %d unique from %d total", len(eventIDs), len(c.received))
	}
}

func main() {
	testing.Main(func(pat, str string) (bool, error) { return true, nil },
		[]testing.InternalTest{
			{
				Name: "TestOneKeyTwoTabs",
				F:    TestOneKeyTwoTabs,
			},
		},
		[]testing.InternalBenchmark{},
		[]testing.InternalExample{})
}
