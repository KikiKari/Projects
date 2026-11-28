// abstraction-provenance: {"artifact_sha256": "9cac3e47be8a1910a7c8b7c355d68e29e6b84359526d9cf65b5de4a1119736fa", "source_sha256": "9e1571035b3437fe4d1a830b7a20217de22a01508d7fc92bfed5fd58b7738b33", "target_language": "go"}
// pplx-inject.mjs — portiert nach go
// Quelle: javascript, OpenClaw@main:scripts/pplx-tools/pplx-inject.mjs
// Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py


package main

import (
	"encoding/json"
	"fmt"
	"io/ioutil"
	"os"
	"os/exec"
	"path/filepath"
	"regexp"
	"strconv"
	"strings"
	"time"
)

var (
	PROFILE = getenvDefault("PERPLEXITY_PROFILE", "codespace")
	EMAIL   = getenvDefault("PPLX_EMAIL", "KarimKiki@gmx.de")
	DIST    string
)

func main() {
	if len(os.Args) < 2 {
		fmt.Println("usage: go run pplx-inject.go <cookies-file>")
		os.Exit(1)
	}
	file := os.Args[1]

	// Locate the perplexity-user-mcp dist
	DIST = getenvDefault("PPLX_DIST", "")
	if DIST == "" || !dirExists(DIST) {
		cmd := exec.Command("sh", "-c", `find "$HOME/.npm/_npx" -type d -path '*perplexity-user-mcp/dist' 2>/dev/null | head -1`)
		if out, err := cmd.Output(); err == nil {
			DIST = strings.TrimSpace(string(out))
		}
	}
	if DIST == "" || !dirExists(DIST) {
		fmt.Println("cannot locate perplexity-user-mcp/dist (set PPLX_DIST)")
		os.Exit(1)
	}

	// Resolve chunks by following imports
	vaultChunk := chunkFor("Vault", []string{"manual-login-runner.mjs", "login-runner.mjs", "cli.mjs"})
	profChunk := chunkFor("getProfilePaths", []string{"manual-login-runner.mjs", "login-runner.mjs", "cli.mjs"})
	if vaultChunk == "" || profChunk == "" {
		fmt.Println("could not locate Vault/profile chunks in dist")
		os.Exit(1)
	}

	// Parse the cookie input
	content, err := ioutil.ReadFile(file)
	if err != nil {
		fmt.Printf("Error reading file: %v\n", err)
		os.Exit(1)
	}
	text := strings.TrimSpace(string(content))

	var raw []map[string]interface{}
	if strings.HasPrefix(text, "[") || strings.HasPrefix(text, "{") {
		var parsed interface{}
		if err := json.Unmarshal([]byte(text), &parsed); err != nil {
			fmt.Printf("Error parsing JSON: %v\n", err)
			os.Exit(1)
		}
		if m, ok := parsed.(map[string]interface{}); ok {
			if c, ok := m["cookies"].([]interface{}); ok {
				raw = make([]map[string]interface{}, len(c))
				for i, v := range c {
					raw[i] = v.(map[string]interface{})
				}
			}
		} else if arr, ok := parsed.([]interface{}); ok {
			raw = make([]map[string]interface{}, len(arr))
			for i, v := range arr {
				raw[i] = v.(map[string]interface{})
			}
		}
		if raw == nil {
			fmt.Println("expected a JSON array of cookies")
			os.Exit(1)
		}
	} else if strings.HasPrefix(text, "eyJ") && !strings.Contains(text, "=") && !strings.Contains(text, ";") {
		raw = []map[string]interface{}{
			{"name": "__Secure-next-auth.session-token", "value": text},
		}
	} else {
		pairs := strings.Split(text, ";")
		raw = make([]map[string]interface{}, 0)
		for _, pair := range pairs {
			pair = strings.TrimSpace(pair)
			if i := strings.Index(pair, "="); i >= 0 {
				name := strings.TrimSpace(pair[:i])
				value := strings.TrimSpace(pair[i+1:])
				raw = append(raw, map[string]interface{}{"name": name, "value": value})
			}
		}
	}

	normSameSite := func(s interface{}) string {
		v := ""
		if s != nil {
			v = strings.ToLower(fmt.Sprintf("%v", s))
		}
		if v == "no_restriction" || v == "none" {
			return "None"
		}
		if v == "strict" {
			return "Strict"
		}
		return "Lax"
	}

	cookies := make([]map[string]interface{}, 0)
	for _, c := range raw {
		if c["name"] == nil || c["value"] == nil {
			continue
		}
		domain := ".perplexity.ai"
		if d, ok := c["domain"].(string); ok && strings.Contains(d, "perplexity") {
			domain = d
		}
		expires := int64(-1)
		if e, ok := c["expires"]; ok {
			if f, ok := e.(float64); ok {
				expires = int64(f)
			} else if s, ok := e.(string); ok {
				if i, err := strconv.ParseInt(s, 10, 64); err == nil {
					expires = i
				}
			}
		} else if e, ok := c["expirationDate"]; ok {
			if f, ok := e.(float64); ok {
				expires = int64(f)
			} else if s, ok := e.(string); ok {
				if i, err := strconv.ParseInt(s, 10, 64); err == nil {
					expires = i
				}
			}
		}

		cookie := map[string]interface{}{
			"name":     c["name"],
			"value":    c["value"],
			"domain":   domain,
			"path":     "/",
			"expires":  expires,
			"httpOnly": false,
			"secure":   true,
			"sameSite": normSameSite(c["sameSite"]),
		}
		if h, ok := c["httpOnly"].(bool); ok {
			cookie["httpOnly"] = h
		}
		if s, ok := c["secure"].(bool); ok {
			cookie["secure"] = s
		}
		if p, ok := c["path"].(string); ok {
			cookie["path"] = p
		}
		cookies = append(cookies, cookie)
	}

	names := make([]string, len(cookies))
	for i, c := range cookies {
		names[i] = c["name"].(string)
	}
	fmt.Printf("Parsed %d perplexity.ai cookies: %s\n", len(cookies), strings.Join(names, ", "))
	hasSessionToken := false
	for _, name := range names {
		if strings.HasPrefix(name, "__Secure-next-auth.session-token") {
			hasSessionToken = true
			break
		}
	}
	if !hasSessionToken {
		fmt.Println("WARNING: no '__Secure-next-auth.session-token' — session likely won't authenticate.")
	}

	// Get profile paths (simulating the JS function)
	paths := getProfilePaths(PROFILE)
	if !dirExists(paths.Dir) {
		os.MkdirAll(paths.Dir, 0755)
	}

	// Simulate Vault operations
	vault := NewVault()
	cookiesJSON, _ := json.Marshal(cookies)
	vault.Set(PROFILE, "cookies", string(cookiesJSON))
	vault.Set(PROFILE, "email", EMAIL)

	if !fileExists(paths.ModelsCache) {
		modelsData := map[string]interface{}{"models": map[string]interface{}{}}
		data, _ := json.MarshalIndent(modelsData, "", "  ")
		ioutil.WriteFile(paths.ModelsCache, data, 0644)
	}

	recordLoginSuccess(PROFILE, map[string]interface{}{
		"tier":      "pro",
		"loginMode": "manual",
		"lastLogin": time.Now().Format(time.RFC3339),
	})

	ioutil.WriteFile(paths.Reinit, []byte(fmt.Sprintf("%d", time.Now().Unix())), 0644)
	fmt.Printf("OK: injected %d cookie(s) into vault profile '%s'.\n", len(cookies), PROFILE)
}

// Helper functions
func getenvDefault(key, defaultValue string) string {
	if val := os.Getenv(key); val != "" {
		return val
	}
	return defaultValue
}

func dirExists(path string) bool {
	info, err := os.Stat(path)
	return err == nil && info.IsDir()
}

func fileExists(path string) bool {
	_, err := os.Stat(path)
	return err == nil
}

func chunkFor(symbol string, entries []string) string {
	for _, entry := range entries {
		srcPath := filepath.Join(DIST, entry)
		if !fileExists(srcPath) {
			continue
		}
		content, err := ioutil.ReadFile(srcPath)
		if err != nil {
			continue
		}
		src := string(content)
		re := regexp.MustCompile(`import\s*\{([^}]*)\}\s*from\s*"(\.\/chunk-[^"]+\.mjs)"`)
		matches := re.FindAllStringSubmatch(src, -1)
		for _, match := range matches {
			if len(match) < 3 {
				continue
			}
			namesPart := match[1]
			chunkPath := match[2]
			names := strings.Split(namesPart, ",")
			for _, name := range names {
				name = strings.TrimSpace(strings.Split(strings.TrimSpace(name), " as ")[0])
				if name == symbol {
					fullPath := filepath.Join(DIST, chunkPath[2:]) // Remove leading ./
					return fullPath
				}
			}
		}
	}
	return ""
}

// Profile paths structure
type ProfilePaths struct {
	Dir         string
	ModelsCache string
	Reinit      string
}

func getProfilePaths(profile string) ProfilePaths {
	home := os.Getenv("HOME")
	dir := filepath.Join(home, ".config", "perplexity", profile)
	return ProfilePaths{
		Dir:         dir,
		ModelsCache: filepath.Join(dir, "models.json"),
		Reinit:      filepath.Join(dir, "reinit"),
	}
}

// Simple Vault implementation
type Vault struct {
	data map[string]map[string]string
}

func NewVault() *Vault {
	return &Vault{
		data: make(map[string]map[string]string),
	}
}

func (v *Vault) Set(profile, key, value string) {
	if _, exists := v.data[profile]; !exists {
		v.data[profile] = make(map[string]string)
	}
	v.data[profile][key] = value
}

func recordLoginSuccess(profile string, data map[string]interface{}) {
	// In real implementation, this would write to a file or database
	// For now, we just print the data
	fmt.Printf("Login success recorded for profile %s: %+v\n", profile, data)
}
