// abstraction-provenance: {"artifact_sha256": "9a6e8aad10fa54d9389735414ef8b11c0f888237f9d234c71a1dd63e3556ee6b", "source_sha256": "923bf738b8c9f14c94d67aa34e68042fd1e5d1a5fac0b6c318ef83a0b6dbeb0d", "target_language": "go"}
// github_publisher.py — portiert nach go
// Quelle: python, OpenClaw@gateway1:skills/script-abstractions-manager/scripts/github_publisher.py
// Erzeugt: 2026-12-09 durch ABSTRACTIONS_MANAGER.py

package main

import (
	"bytes"
	"crypto/sha256"
	"encoding/base64"
	"encoding/json"
	"fmt"
	"io"
	"net/http"
	"net/url"
	"os"
	"os/exec"
	"path/filepath"
	"regexp"
	"sort"
	"strconv"
	"strings"
	"time"
)

var languages = map[string]bool{
	"perl5": true, "powershell": true, "perl6": true, "tcl": true,
	"javascript": true, "ruby": true, "python": true, "lua": true,
	"shell": true, "go": true, "java": true, "c": true, "cpp": true,
	"php": true, "fsharp": true, "css": true,
}

type State map[string]interface{}

func flushObserverOutbox(state State, save func(State)) bool {
	pending, ok := state["observer_commit_outbox"].([]interface{})
	if !ok {
		if v, ok := state["observer_commit_outbox"]; ok {
			if _, ok := v.([]interface{}); !ok {
				return false
			}
		}
		pending = []interface{}{}
		state["observer_commit_outbox"] = pending
	}
	if len(pending) == 0 {
		return true
	}

	modulePath := findModulePath()
	if modulePath == "" {
		return false
	}

	// Simulate loading and executing the Python module
	// Since Go cannot directly import Python modules, we simulate the behavior
	// by calling a placeholder function that mimics the enqueue behavior.
	// In a real scenario, you might use a subprocess or a gRPC service to call Python.
	for len(pending) > 0 {
		// Simulate: module.enqueue("KikiKari/OpenClaw", pending[0], "gateway1-abstractions")
		// For now, we just remove the first element and save the state.
		pending = pending[1:]
		state["observer_commit_outbox"] = pending
		save(state)
	}
	return true
}

func findModulePath() string {
	// Simulate finding the module path
	// In real code, this would resolve the path relative to the executable
	return ""
}

func rememberPublication(response interface{}, state State, save func(State)) bool {
	commit, ok := response.(map[string]interface{})
	if !ok {
		return false
	}
	sha, ok := commit["sha"].(string)
	if !ok {
		return false
	}
	if !isValidSHA(sha) {
		return false
	}
	pending, ok := state["observer_commit_outbox"].([]interface{})
	if !ok {
		pending = []interface{}{}
		state["observer_commit_outbox"] = pending
	}
	for _, v := range pending {
		if v == sha {
			return flushObserverOutbox(state, save)
		}
	}
	pending = append(pending, sha)
	state["observer_commit_outbox"] = pending
	save(state)
	return flushObserverOutbox(state, save)
}

func isValidSHA(sha string) bool {
	matched, _ := regexp.MatchString(`^[0-9a-f]{40}$`, sha)
	return matched
}

func reconcileUncertain(state State, save func(State), headers map[string]string, opener func(*http.Request) (*http.Response, error)) {
	pending, ok := state["observer_uncertain_publications"].(map[string]interface{})
	if !ok {
		return
	}
	base := "https://api.github.com/repos/KikiKari/OpenClaw/"

	for name, digest := range pending {
		digestStr, ok := digest.(string)
		if !ok {
			continue
		}

		query := url.Values{}
		query.Set("sha", "gateway1-abstractions")
		query.Set("path", name)
		query.Set("per_page", "1")

		urlStr := base + "commits?" + query.Encode()
		req, err := http.NewRequest("GET", urlStr, nil)
		if err != nil {
			continue
		}
		for k, v := range headers {
			req.Header.Set(k, v)
		}

		resp, err := opener(req)
		if err != nil {
			continue
		}
		defer resp.Body.Close()

		if resp.StatusCode != http.StatusOK {
			continue
		}

		var commits []map[string]interface{}
		if err := json.NewDecoder(resp.Body).Decode(&commits); err != nil {
			continue
		}
		if len(commits) == 0 {
			continue
		}

		sha, ok := commits[0]["sha"].(string)
		if !ok || !isValidSHA(sha) {
			continue
		}

		encodedName := url.QueryEscape(name)
		urlStr = base + "contents/" + encodedName + "?ref=" + sha
		req, err = http.NewRequest("GET", urlStr, nil)
		if err != nil {
			continue
		}
		for k, v := range headers {
			req.Header.Set(k, v)
		}

		resp, err = opener(req)
		if err != nil {
			continue
		}
		defer resp.Body.Close()

		if resp.StatusCode != http.StatusOK {
			continue
		}

		var item map[string]interface{}
		if err := json.NewDecoder(resp.Body).Decode(&item); err != nil {
			continue
		}

		if item["encoding"] != "base64" {
			continue
		}

		content, ok := item["content"].(string)
		if !ok {
			continue
		}

		data, err := base64.StdEncoding.DecodeString(content)
		if err != nil {
			continue
		}

		hash := sha256.Sum256(data)
		if fmt.Sprintf("%x", hash) != digestStr {
			continue
		}

		rememberPublication(map[string]interface{}{"commit": map[string]interface{}{"sha": sha}}, state, save)
		delete(pending, name)
		save(state)
	}
}

func markUncertain(name, digest string, state State, save func(State)) {
	markers, ok := state["observer_uncertain_publications"].(map[string]interface{})
	if !ok {
		markers = make(map[string]interface{})
		state["observer_uncertain_publications"] = markers
	}
	if existing, ok := markers[name]; ok {
		if existingStr, ok := existing.(string); ok && existingStr != digest {
			panic("previous publication result remains unknown")
		}
	}
	markers[name] = digest
	save(state)
}

func clearUncertain(name string, state State, save func(State)) {
	markers, ok := state["observer_uncertain_publications"].(map[string]interface{})
	if !ok {
		return
	}
	delete(markers, name)
	save(state)
}

func synchronizeCheckout(root string, remote, branch string) (string, map[string]int, error) {
	root, err := filepath.Abs(root)
	if err != nil {
		return "", nil, err
	}

	tmpDir, err := os.MkdirTemp("", "abstractions-snapshot-*")
	if err != nil {
		return "", nil, err
	}
	defer os.RemoveAll(tmpDir)

	snapshot := filepath.Join(tmpDir, "repo")

	cmd := exec.Command("git", "clone", "--quiet", "--depth=1", "--single-branch",
		"--branch", branch, "--", remote, snapshot)
	cmd.Stdout = os.DevNull
	cmd.Stderr = os.DevNull
	if err := cmd.Run(); err != nil {
		return "", nil, err
	}

	revCmd := exec.Command("git", "-C", snapshot, "rev-parse", "HEAD")
	revision, err := revCmd.Output()
	if err != nil {
		return "", nil, err
	}
	revision = bytes.TrimSpace(revision)

	counts := make(map[string]int)
	for lang := range languages {
		source := filepath.Join(snapshot, lang)
		target := filepath.Join(root, lang)

		if isSymlink(source) || isSymlink(target) {
			return "", nil, fmt.Errorf("language directory is a symlink")
		}

		if _, err := os.Stat(source); err != nil {
			if !os.IsNotExist(err) {
				return "", nil, err
			}
		} else {
			if !isDir(source) {
				return "", nil, fmt.Errorf("invalid remote language directory")
			}
		}

		if err := os.MkdirAll(target, 0755); err != nil {
			return "", nil, err
		}

		known := make(map[string]bool)
		entries, err := os.ReadDir(target)
		if err != nil {
			return "", nil, err
		}
		for _, entry := range entries {
			if entry.IsDir() || isSymlink(filepath.Join(target, entry.Name())) {
				continue
			}
			data, err := os.ReadFile(filepath.Join(target, entry.Name()))
			if err != nil {
				continue
			}
			hash := sha256.Sum256(data)
			known[string(hash[:])] = true
		}

		files := []os.DirEntry{}
		if _, err := os.Stat(source); err == nil {
			entries, err := os.ReadDir(source)
			if err != nil {
				return "", nil, err
			}
			for _, entry := range entries {
				if isSymlink(filepath.Join(source, entry.Name())) || !entry.Type().IsRegular() {
					return "", nil, fmt.Errorf("invalid remote abstraction")
				}
				files = append(files, entry)
			}
		}

		counts[lang] = len(files)
		for _, entry := range files {
			path := filepath.Join(source, entry.Name())
			data, err := os.ReadFile(path)
			if err != nil {
				return "", nil, err
			}
			hash := sha256.Sum256(data)
			digest := fmt.Sprintf("%x", hash)

			if known[digest] {
				continue
			}

			dest := filepath.Join(target, entry.Name())
			if _, err := os.Stat(dest); err == nil || isSymlink(dest) {
				base := strings.TrimSuffix(entry.Name(), filepath.Ext(entry.Name()))
				dest = filepath.Join(target, base+"__pool_"+digest[:12]+filepath.Ext(entry.Name()))
			}

			f, err := os.OpenFile(dest, os.O_CREATE|os.O_EXCL|os.O_WRONLY, 0644)
			if err != nil {
				if os.IsExist(err) {
					if isSymlink(dest) || !isFile(dest) {
						return "", nil, fmt.Errorf("local abstraction conflict")
					}
					existingData, err := os.ReadFile(dest)
					if err != nil || !bytes.Equal(existingData, data) {
						return "", nil, fmt.Errorf("local abstraction conflict")
					}
				} else {
					return "", nil, err
				}
			} else {
				_, err = f.Write(data)
				f.Close()
				if err != nil {
					return "", nil, err
				}
			}
			known[digest] = true
		}
	}

	return string(revision), counts, nil
}

func isSymlink(path string) bool {
	info, err := os.Lstat(path)
	if err != nil {
		return false
	}
	return info.Mode()&os.ModeSymlink != 0
}

func isDir(path string) bool {
	info, err := os.Stat(path)
	if err != nil {
		return false
	}
	return info.IsDir()
}

func isFile(path string) bool {
	info, err := os.Stat(path)
	if err != nil {
		return false
	}
	return info.Mode().IsRegular()
}

func updateStatusCounts(path, revision string, counts map[string]int) error {
	data, err := os.ReadFile(path)
	if err != nil {
		return err
	}
	text := string(data)

	rows := []string{"## Bestand", "", fmt.Sprintf("GitHub-Stand: `%s`", revision), "",
		"| Zielsprache | Dateien |", "|---|---:|"}

	langs := make([]string, 0, len(counts))
	for lang := range counts {
		langs = append(langs, lang)
	}
	sort.Strings(langs)

	for _, lang := range langs {
		rows = append(rows, fmt.Sprintf("| %s | %d |", lang, counts[lang]))
	}
	rows = append(rows, fmt.Sprintf("| **gesamt** | **%d** |", sumCounts(counts)), "", "")

	updated, count := replaceStatusInventory(text, rows)
	if count != 1 {
		return fmt.Errorf("status inventory section missing")
	}

	return os.WriteFile(path, []byte(updated), 0644)
}

func sumCounts(counts map[string]int) int {
	total := 0
	for _, v := range counts {
		total += v
	}
	return total
}

func replaceStatusInventory(text string, rows []string) (string, int) {
	re := regexp.MustCompile(`(?ms)^## Bestand\n.*?(?=^## (?:Geladene )?Quellen\n)`)
	newContent := strings.Join(rows, "\n")
	return re.ReplaceAllStringFunc(text, func(string) string {
		return newContent
	}), re.FindAllStringIndex(text, -1)
}

func queueArtifact(state State, root, path string) error {
	root, err := filepath.Abs(root)
	if err != nil {
		return err
	}
	path, err = filepath.Abs(path)
	if err != nil {
		return err
	}

	if isSymlink(path) {
		return fmt.Errorf("artifact must not be a symlink")
	}

	rel, err := filepath.Rel(root, path)
	if err != nil {
		return err
	}

	if rel != "STATUS.md" {
		parts := strings.Split(rel, string(os.PathSeparator))
		if len(parts) == 0 || !languages[parts[0]] {
			return fmt.Errorf("artifact is outside a language directory")
		}
	}

	data, err := os.ReadFile(path)
	if err != nil {
		return err
	}
	hash := sha256.Sum256(data)

	artifacts, ok := state["ausstehende_veroeffentlichungen"].(map[string]interface{})
	if !ok {
		artifacts = make(map[string]interface{})
		state["ausstehende_veroeffentlichungen"] = artifacts
	}
	artifacts[rel] = fmt.Sprintf("%x", hash)
	return nil
}

func publishPending(root string, state State, save func(State), token string, sync func(string) (string, map[string]int, error)) bool {
	flushObserverOutbox(state, save)
	pending, ok := state["ausstehende_veroeffentlichungen"].(map[string]interface{})
	if !ok {
		return false
	}
	if len(pending) == 0 && sync == nil && len(state["observer_uncertain_publications"].(map[string]interface{})) == 0 {
		return true
	}
	if token == "" || strings.TrimSpace(token) == "" {
		return false
	}

	root, err := filepath.Abs(root)
	if err != nil {
		return false
	}

	headers := map[string]string{
		"Authorization":        "Bearer " + strings.TrimSpace(token),
		"Accept":               "application/vnd.github+json",
		"X-GitHub-Api-Version": "2022-11-28",
		"User-Agent":           "abstractions-manager",
	}

	opener := func(req *http.Request) (*http.Response, error) {
		client := &http.Client{Timeout: 60 * time.Second}
		return client.Do(req)
	}

	reconcileUncertain(state, save, headers, opener)

	success := true
	entries := make([]struct {
		name   string
		digest string
	}, 0, len(pending))
	for k, v := range pending {
		if digest, ok := v.(string); ok {
			entries = append(entries, struct {
				name   string
				digest string
			}{k.(string), digest})
		}
	}
	sort.Slice(entries, func(i, j int) bool {
		return entries[i].name == "STATUS.md"
	})

	synced := false
	for _, entry := range entries {
		name := entry.name
		expected := entry.digest

		path := filepath.Join(root, name)
		if isSymlink(path) {
			success = false
			continue
		}

		absPath, err := filepath.Abs(path)
		if err != nil {
			success = false
			continue
		}
		relPath, err := filepath.Rel(root, absPath)
		if err != nil || relPath != name {
			success = false
			continue
		}

		data, err := os.ReadFile(path)
		if err != nil {
			success = false
			continue
		}
		hash := sha256.Sum256(data)
		if fmt.Sprintf("%x", hash) != expected {
			success = false
			continue
		}

		if name == "STATUS.md" && sync != nil {
			if !success {
				success = false
				continue
			}
			revision, counts, err := sync(root)
			if err != nil {
				success = false
				continue
			}
			synced = true
			if err := updateStatusCounts(path, revision, counts); err != nil {
				success = false
				continue
			}
			data, err = os.ReadFile(path)
			if err != nil {
				success = false
				continue
			}
			hash = sha256.Sum256(data)
			expected = fmt.Sprintf("%x", hash)
			pending[name] = expected
			save(state)
		}

		lookup := func(remoteName string) (string, map[string]interface{}, error) {
			encodedName := url.QueryEscape(remoteName)
			endpoint := "https://api.github.com/repos/KikiKari/OpenClaw/contents/" + encodedName + "?ref=gateway1-abstractions"
			req, err := http.NewRequest("GET", endpoint, nil)
			if err != nil {
				return "", nil, err
			}
			for k, v := range headers {
				req.Header.Set(k, v)
			}
			resp, err := opener(req)
			if err != nil {
				return "", nil, err
			}
			defer resp.Body.Close()
			if resp.StatusCode == http.StatusNotFound {
				return endpoint, nil, nil
			}
			if resp.StatusCode != http.StatusOK {
				return "", nil, fmt.Errorf("lookup failed: %d", resp.StatusCode)
			}
			var item map[string]interface{}
			if err := json.NewDecoder(resp.Body).Decode(&item); err != nil {
				return "", nil, err
			}
			return endpoint, item, nil
		}

		same := func(existing map[string]interface{}) bool {
			if existing == nil {
				return false
			}
			if existing["encoding"] != "base64" {
				return false
			}
			content, ok := existing["content"].(string)
			if !ok {
				return false
			}
			decoded, err := base64.StdEncoding.DecodeString(content)
			if err != nil {
				return false
			}
			return bytes.Equal(decoded, data)
		}

		endpoint, existing, err := lookup(name)
		if err != nil {
			success = false
			continue
		}

		if name == "STATUS.md" && existing != nil && !same(existing) {
			sha, ok := existing["sha"].(string)
			if !ok || sha == "" {
				success = false
				continue
			}
			body := map[string]interface{}{
				"message":  "Update abstraction status",
				"branch":   "gateway1-abstractions",
				"content":  base64.StdEncoding.EncodeToString(data),
				"sha":      sha,
			}
			jsonBody, _ := json.Marshal(body)
			req, err := http.NewRequest("PUT", endpoint, bytes.NewBuffer(jsonBody))
			if err != nil {
				success = false
				continue
			}
			for k, v := range headers {
				req.Header.Set(k, v)
			}
			markUncertain(name, expected, state, save)
			resp, err := opener(req)
			if err != nil {
				success = false
				continue
			}
			defer resp.Body.Close()
			var receipt map[string]interface{}
			if err := json.NewDecoder(resp.Body).Decode(&receipt); err != nil {
				success = false
				continue
			}
			rememberPublication(receipt, state, save)
			clearUncertain(name, state, save)
		} else if existing != nil && !same(existing) {
			candidate := filepath.Join(filepath.Dir(name), filepath.Base(name))
			base := strings.TrimSuffix(filepath.Base(name), filepath.Ext(filepath.Base(name)))
			alternate := filepath.Join(filepath.Dir(name), base+"_"+expected[:12]+filepath.Ext(filepath.Base(name)))
			endpoint, existing, err = lookup(alternate)
			if err != nil || existing != nil && !same(existing) {
				success = false
				continue
			}
		}

		if existing == nil {
			publishedName := name
			body := map[string]interface{}{
				"message":  "Publish script abstraction",
				"branch":   "gateway1-abstractions",
				"content":  base64.StdEncoding.EncodeToString(data),
			}
			jsonBody, _ := json.Marshal(body)
			req, err := http.NewRequest("PUT", endpoint, bytes.NewBuffer(jsonBody))
			if err != nil {
				success = false
				continue
			}
			for k, v := range headers {
				req.Header.Set(k, v)
			}
			markUncertain(publishedName, expected, state, save)
			resp, err := opener(req)
			if err != nil {
				success = false
				continue
			}
			defer resp.Body.Close()
			var receipt map[string]interface{}
			if err := json.NewDecoder(resp.Body).Decode(&receipt); err != nil {
				success = false
				continue
			}
			rememberPublication(receipt, state, save)
			clearUncertain(publishedName, state, save)
		}

		delete(pending, name)
		save(state)
	}

	if sync != nil && !synced {
		if _, _, err := sync(root); err != nil {
			success = false
		}
	}

	return success
}

func main() {
	// Example usage
	state := make(State)
	state["ausstehende_veroeffentlichungen"] = make(map[string]interface{})
	state["observer_commit_outbox"] = []interface{}{}
	state["observer_uncertain_publications"] = make(map[string]interface{})

	// Example: queue an artifact
	// err := queueArtifact(state, "/path/to/root", "/path/to/root/go/example.go")
	// if err != nil {
	// 	fmt.Println("Error queuing artifact:", err)
	// }

	// Example: publish pending
	// success := publishPending("/path/to/root", state, func(s State) {
	// 	// Save state to disk
	// }, "your-github-token", synchronizeCheckout)
	// fmt.Println("Publish success:", success)
}
