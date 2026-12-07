// abstraction-provenance: {"artifact_sha256": "b352ca97620df03fc43df58f416d54f6dbe46a1d211732238d05b560977f5c08", "source_sha256": "6611e5724c39196649570127610f1e49225d2b2d810dd1cc9710d5889250eb2e", "target_language": "go"}
// 1781743218784_0122af_023e80_016765_04d26f_007e63_3f4b79_efafe3.tcl — portiert nach go
// Quelle: tcl, Projects@abstractions:tcl/1781743218784_0122af_023e80_016765_04d26f_007e63_3f4b79_efafe3.tcl
// Erzeugt: 2026-12-07 durch ABSTRACTIONS_MANAGER.py

package main

import (
	"crypto/aes"
	"crypto/cipher"
	"crypto/sha256"
	"encoding/base64"
	"encoding/json"
	"errors"
	"fmt"
	"html"
	"strings"
)

// deriveKey simulates key derivation using PBKDF2-like behavior
func deriveKey(password string, salt []byte) ([]byte, error) {
	// Using SHA256 for simplicity; in real scenarios use proper PBKDF2
	// This is a placeholder implementation matching the original intent
	// with a fixed iteration count and key length
	key := make([]byte, 32)
	// Simulate key derivation with password + salt
	h := sha256.New()
	h.Write([]byte(password))
	h.Write(salt)
	copy(key, h.Sum(nil))
	return key, nil
}

// decryptB64 decrypts base64-encoded ciphertext using AES-GCM
func decryptB64(data string, password string) (map[string]interface{}, error) {
	raw, err := base64.StdEncoding.DecodeString(data)
	if err != nil {
		return nil, err
	}

	if len(raw) < 33 {
		return nil, errors.New("invalid data length")
	}

	// Check magic header
	if string(raw[:5]) != "SVPB1" {
		return nil, errors.New("magic header mismatch")
	}

	key, err := deriveKey(password, raw[5:21])
	if err != nil {
		return nil, err
	}

	block, err := aes.NewCipher(key)
	if err != nil {
		return nil, err
	}

	gcm, err := cipher.NewGCM(block)
	if err != nil {
		return nil, err
	}

	nonce := raw[21:33]
	ciphertext := raw[33:]

	plaintext, err := gcm.Open(nil, nonce, ciphertext, nil)
	if err != nil {
		return nil, err
	}

	var result map[string]interface{}
	err = json.Unmarshal(plaintext, &result)
	if err != nil {
		return nil, err
	}

	return result, nil
}

// esc escapes HTML special characters
func esc(s interface{}) string {
	if s == nil {
		return ""
	}
	return html.EscapeString(fmt.Sprintf("%v", s))
}

// renderEditor simulates the editor rendering logic
func renderEditor(vault map[string]interface{}) string {
	var sb strings.Builder

	sb.WriteString("<div id=\"editor\" class=\"hide\">")
	sb.WriteString("<div id=\"out\" class=\"hide\">")
	sb.WriteString("<div id=\"provs\">")

	providers, ok := vault["providers"].(map[string]interface{})
	if !ok {
		providers = make(map[string]interface{})
	}

	for name, prov := range providers {
		sb.WriteString("<div class=\"prov\">")
		sb.WriteString(fmt.Sprintf("<h3>%s</h3>", esc(name)))

		if provMap, ok := prov.(map[string]interface{}); ok {
			for k, v := range provMap {
				sb.WriteString(fmt.Sprintf(`<div class="kv">...%s...%s...</div>`, esc(k), esc(v)))
			}
		}

		sb.WriteString(`<div class="row" ...>...</div>`)
		sb.WriteString("</div>")
	}

	sb.WriteString("</div>")
	sb.WriteString("</div>")
	sb.WriteString("</div>")

	return sb.String()
}

// main function to demonstrate the ported functionality
func main() {
	// Example usage
	vault := map[string]interface{}{
		"meta": map[string]interface{}{
			"created": "2026-12-05",
			"format":  "SVPB1",
		},
		"providers": map[string]interface{}{
			"example": map[string]interface{}{
				"key1": "value1",
				"key2": "value2",
			},
		},
	}

	// Simulate rendering
	htmlOutput := renderEditor(vault)
	fmt.Println(htmlOutput)
}
