// abstraction-provenance: {"artifact_sha256": "3ebcb67a7715363ef3d5593c5fb5f389f0ea17a08574a46caf396ab5305d4d05", "source_sha256": "e28f06911ddc1d346df8de8f09de3cdbd61d7cfd8fed3f4f2a080d921fb0d448", "target_language": "go"}
// test_pipeline_client.cjs — portiert nach go
// Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_pipeline_client.cjs
// auch in: Projects@TikTok-Live-Companion-Android:plugin-source/scripts/test_pipeline_client.cjs
// auch in: Projects@TikTok-Live-Companion-iOS:plugin-source/scripts/test_pipeline_client.cjs
// auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:plugin-source/scripts/test_pipeline_client.cjs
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

type Client struct {
	API      *goja.Object
	Local    map[string]interface{}
	Session  map[string]interface{}
	Received []map[string]interface{}
	Rows     map[string]map[string]interface{}
	vm       *goja.Runtime
}

func NewClient() *Client {
	vm := goja.New()

	// Create mock storage
	local := map[string]interface{}{
		"tlc-settings": map[string]interface{}{
			"universalCaptionApiKey": "universal-secret",
			"pairingCode":           "pair-secret",
		},
	}
	session := make(map[string]interface{})
	received := make([]map[string]interface{}, 0)
	rows := make(map[string]map[string]interface{})

	storageFunc := func(data map[string]interface{}) func(goja.FunctionCall) goja.Value {
		return func(call goja.FunctionCall) goja.Value {
			method := call.Argument(0).String()
			switch method {
			case "get":
				keys := call.Argument(1)
				if keys.Export() == nil {
					return vm.ToValue(make(map[string]interface{}))
				}
				result := make(map[string]interface{})
				if keys.IsString() {
					key := keys.String()
					if val, exists := data[key]; exists {
						result[key] = val
					}
				} else if keys.isArray() {
					for _, keyVal := range keys.(*goja.Object).Get("constructor").(*goja.Object).Get("prototype").(*goja.Object).Get("keys").Call(keys).Export().([]interface{}) {
						key := fmt.Sprintf("%v", keyVal)
						if val, exists := data[key]; exists {
							result[key] = val
						}
					}
				}
				return vm.ToValue(result)
			case "set":
				values := call.Argument(1).Export().(map[string]interface{})
				for k, v := range values {
					data[k] = v
				}
				return goja.Undefined()
			}
			return goja.Undefined()
		}
	}

	// Create mock database
	database := vm.NewObject()
	txObj := vm.NewObject()
	
	objectStoreFunc := func(call goja.FunctionCall) goja.Value {
		store := vm.NewObject()
		
		putFunc := func(call goja.FunctionCall) goja.Value {
			row := call.Argument(0).Export().(map[string]interface{})
			eventID := fmt.Sprintf("%v", row["eventId"])
			
			// Deep copy the row
			rowCopy := make(map[string]interface{})
			for k, v := range row {
				rowCopy[k] = v
			}
			rows[eventID] = rowCopy
			
			req := vm.NewObject()
			req.Set("result", nil)
			// Simulate async completion
			go func() {
				time.Sleep(1 * time.Millisecond)
				if onSuccess, ok := req.Get("onsuccess").(*goja.Object); ok {
					onSuccess.Call(goja.Undefined())
				}
			}()
			return req
		}
		
		deleteFunc := func(call goja.FunctionCall) goja.Value {
			id := call.Argument(0).String()
			delete(rows, id)
			
			req := vm.NewObject()
			req.Set("result", nil)
			// Simulate async completion
			go func() {
				time.Sleep(1 * time.Millisecond)
				if onSuccess, ok := req.Get("onsuccess").(*goja.Object); ok {
					onSuccess.Call(goja.Undefined())
				}
			}()
			return req
		}
		
		getAllFunc := func(call goja.FunctionCall) goja.Value {
			rowsArray := make([]map[string]interface{}, 0, len(rows))
			for _, row := range rows {
				// Deep copy each row
				rowCopy := make(map[string]interface{})
				for k, v := range row {
					rowCopy[k] = v
				}
				rowsArray = append(rowsArray, rowCopy)
			}
			
			req := vm.NewObject()
			req.Set("result", rowsArray)
			// Simulate async completion
			go func() {
				time.Sleep(1 * time.Millisecond)
				if onSuccess, ok := req.Get("onsuccess").(*goja.Object); ok {
					onSuccess.Call(goja.Undefined())
				}
			}()
			return req
		}
		
		store.Set("put", putFunc)
		store.Set("delete", deleteFunc)
		store.Set("getAll", getAllFunc)
		return store
	}
	
	txObj.Set("objectStore", objectStoreFunc)
	database.Set("transaction", func(call goja.FunctionCall) goja.Value {
		return txObj
	})

	indexedDB := vm.NewObject()
	indexedDB.Set("open", func(call goja.FunctionCall) goja.Value {
		req := vm.NewObject()
		req.Set("result", database)
		// Simulate async completion
		go func() {
			time.Sleep(1 * time.Millisecond)
			if onSuccess, ok := req.Get("onsuccess").(*goja.Object); ok {
				onSuccess.Call(goja.Undefined())
			}
		}()
		return req
	})

	// Create mock chrome object
	chrome := vm.NewObject()
	storageObj := vm.NewObject()
	localStorage := vm.NewObject()
	localStorage.Set("get", storageFunc(local))
	localStorage.Set("set", storageFunc(local))
	sessionStorage := vm.NewObject()
	sessionStorage.Set("get", storageFunc(session))
	sessionStorage.Set("set", storageFunc(session))
	
	storageObj.Set("local", localStorage)
	storageObj.Set("session", sessionStorage)
	chrome.Set("storage", storageObj)
	
	runtimeObj := vm.NewObject()
	runtimeObj.Set("id", "self")
	chrome.Set("runtime", runtimeObj)
	
	alarmsObj := vm.NewObject()
	alarmsObj.Set("create", func(goja.FunctionCall) goja.Value { return goja.Undefined() })
	onAlarmObj := vm.NewObject()
	onAlarmObj.Set("addListener", func(goja.FunctionCall) goja.Value { return goja.Undefined() })
	alarmsObj.Set("onAlarm", onAlarmObj)
	chrome.Set("alarms", alarmsObj)

	// Create mock fetch function
	fetchFunc := func(call goja.FunctionCall) goja.Value {
		url := call.Argument(0).String()
		options := call.Argument(1).Export()
		
		if options != nil && options.(map[string]interface{})["body"] != nil {
			body := options.(map[string]interface{})["body"].(string)
			var rowData map[string]interface{}
			json.Unmarshal([]byte(body), &rowData)
			received = append(received, rowData)
		}
		
		response := vm.NewObject()
		response.Set("ok", true)
		jsonFunc := func(goja.FunctionCall) goja.Value {
			result := map[string]interface{}{
				"cursor": len(received),
			}
			return vm.ToValue(result)
		}
		response.Set("json", jsonFunc)
		return response
	}

	// Set up global objects
	vm.Set("crypto", rand.Reader)
	vm.Set("indexedDB", indexedDB)
	vm.Set("chrome", chrome)
	vm.Set("fetch", fetchFunc)
	vm.Set("AbortSignal", vm.NewObject())
	vm.Set("console", vm.Get("console"))

	// Read and execute pipeline-client.js
	dir, _ := filepath.Abs(filepath.Dir(os.Args[0]))
	scriptPath := filepath.Join(dir, "../browser-extension/pipeline-client.js")
	content, err := ioutil.ReadFile(scriptPath)
	if err != nil {
		log.Fatal(err)
	}

	_, err = vm.RunString(string(content))
	if err != nil {
		log.Fatal(err)
	}

	api := vm.Get("TLCPipelines").ToObject(vm)

	return &Client{
		API:      api,
		Local:    local,
		Session:  session,
		Received: received,
		Rows:     rows,
		vm:       vm,
	}
}

func (c *Client) GetReceived() []map[string]interface{} {
	// Update from closure variable
	globalObj := c.vm.GlobalObject()
	if val := globalObj.Get("received"); val != nil {
		if receivedArr, ok := val.Export().([]interface{}); ok {
			result := make([]map[string]interface{}, len(receivedArr))
			for i, item := range receivedArr {
				if itemMap, ok := item.(map[string]interface{}); ok {
					result[i] = itemMap
				}
			}
			return result
		}
	}
	return make([]map[string]interface{}, 0)
}

func TestOneKeyTwoTabsReloadAndDelayedOldDocumentEventsStaySeparate(t *testing.T) {
	c := NewClient()

	// Call start methods
	startFunc, _ := goja.AssertFunction(c.API.Get("start"))
	_, err := startFunc(goja.Undefined(), goja.ToInt(1), goja.ToString("doc-a"))
	if err != nil {
		t.Fatal(err)
	}
	_, err = startFunc(goja.Undefined(), goja.ToInt(2), goja.ToString("doc-b"))
	if err != nil {
		t.Fatal(err)
	}

	// Call publish method
	publishFunc, _ := goja.AssertFunction(c.API.Get("publish"))
	_, err = publishFunc(goja.Undefined(), goja.ToInt(1), goja.ToString("chat"), goja.ToValue(map[string]string{"text": "first"}), goja.ToString("pair-secret"), goja.ToString("chat"), goja.ToString("doc-a"))
	if err != nil {
		t.Fatal(err)
	}

	_, err = startFunc(goja.Undefined(), goja.ToInt(1), goja.ToString("doc-c"))
	if err != nil {
		t.Fatal(err)
	}

	_, err = publishFunc(goja.Undefined(), goja.ToInt(1), goja.ToString("chat"), goja.ToValue(map[string]string{"text": "late"}), goja.ToString("late"), goja.ToString("chat"), goja.ToString("doc-a"))
	if err != nil {
		t.Fatal(err)
	}

	_, err = publishFunc(goja.Undefined(), goja.ToInt(1), goja.ToString("chat"), goja.ToValue(map[string]string{"text": "current"}), goja.ToString("current"), goja.ToString("chat"))
	if err != nil {
		t.Fatal(err)
	}

	// Wait for async operations
	for i := 0; i < 30; i++ {
		time.Sleep(1 * time.Millisecond)
		
		// Call flush method
		flushFunc, _ := goja.AssertFunction(c.API.Get("flush"))
		_, err = flushFunc(goja.Undefined())
		if err != nil {
			t.Fatal(err)
		}
	}

	// Check assertions
	if len(c.Rows) != 0 {
		t.Errorf("Expected rows size to be 0, got %d", len(c.Rows))
	}

	received := c.GetReceived()
	chats := make([]map[string]interface{}, 0)
	for _, row := range received {
		if row["pipeline"] == "chat" && row["availability"] == "available" {
			chats = append(chats, row)
		}
	}

	expectedDocIds := []string{"doc-a", "doc-a", "doc-c"}
	actualDocIds := make([]string, len(chats))
	for i, chat := range chats {
		actualDocIds[i] = fmt.Sprintf("%v", chat["documentId"])
	}

	if len(actualDocIds) != len(expectedDocIds) {
		t.Errorf("Expected document IDs %v, got %v", expectedDocIds, actualDocIds)
	} else {
		for i := range expectedDocIds {
			if actualDocIds[i] != expectedDocIds[i] {
				t.Errorf("Expected document ID at index %d to be %s, got %s", i, expectedDocIds[i], actualDocIds[i])
			}
		}
	}

	if len(chats) > 0 {
		if raw, ok := chats[0]["raw"]; !ok || raw != "[credential removed]" {
			t.Errorf("Expected raw to be '[credential removed]', got %v", chats[0]["raw"])
		}
		
		if credRedacted, ok := chats[0]["credentialsRedacted"]; !ok || credRedacted != true {
			t.Errorf("Expected credentialsRedacted to be true, got %v", chats[0]["credentialsRedacted"])
		}
	}

	// Find doc-b entry
	var b map[string]interface{}
	for _, row := range received {
		if docID, ok := row["documentId"]; ok && fmt.Sprintf("%v", docID) == "doc-b" {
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

	// Check unique eventIds
	eventIDs := make(map[string]bool)
	for _, row := range received {
		if eventID, ok := row["eventId"]; ok {
			eventIDs[fmt.Sprintf("%v", eventID)] = true
		}
	}
	if len(eventIDs) != len(received) {
		t.Errorf("Expected all eventIds to be unique, got %d unique out of %d total", len(eventIDs), len(received))
	}
}

func main() {
	testing.Init()
	t := &testing.T{}
	TestOneKeyTwoTabsReloadAndDelayedOldDocumentEventsStaySeparate(t)
	if t.Failed() {
		fmt.Println("Test failed")
		os.Exit(1)
	} else {
		fmt.Println("Test passed")
	}
}
