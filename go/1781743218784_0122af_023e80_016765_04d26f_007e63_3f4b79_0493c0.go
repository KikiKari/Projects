// abstraction-provenance: {"artifact_sha256": "29487403c222f0d643e116d98c1d5fc415935a31623a4075c2b86ba88bf75393", "source_sha256": "284e5f2f38202ef94d3084af492fb72ccc5e6df44d927a7a9180dd4e9130781e", "target_language": "go"}
// 1781743218784_0122af_023e80_016765_04d26f_007e63_3f4b79_0493c0.tcl — portiert nach go
// Quelle: tcl, Projects@abstractions:tcl/1781743218784_0122af_023e80_016765_04d26f_007e63_3f4b79_0493c0.tcl
// Erzeugt: 2026-12-07 durch ABSTRACTIONS_MANAGER.py

package main

import (
	"crypto/aes"
	"crypto/cipher"
	"crypto/rand"
	"encoding/base64"
	"encoding/json"
	"fmt"
	"io"
	"strings"
)

// VAULT represents the structure of the vault object
type VAULT struct {
	Meta     map[string]string            `json:"meta"`
	Providers map[string]map[string]string `json:"providers"`
}

// Global vault instance
var vault *VAULT

// escapeHTML escapes special HTML characters in a string
func escapeHTML(s string) string {
	if s == "" {
		return ""
	}
	s = strings.ReplaceAll(s, "&", "&amp;")
	s = strings.ReplaceAll(s, "<", "&lt;")
	s = strings.ReplaceAll(s, ">", "&gt;")
	s = strings.ReplaceAll(s, "\"", "&quot;")
	return s
}

// encryptObj encrypts a VAULT object using AES-GCM with a password-derived key
func encryptObj(vault *VAULT, password string) (string, error) {
	// Derive a key from the password using a simple method (not secure for production)
	// In a real application, use a proper key derivation function like scrypt or argon2
	key := make([]byte, 32)
	copy(key, []byte(password)[:32])

	// Encrypt the JSON representation of the vault
	data, err := json.Marshal(vault)
	if err != nil {
		return "", err
	}

	block, err := aes.NewCipher(key)
	if err != nil {
		return "", err
	}

	gcm, err := cipher.NewGCM(block)
	if err != nil {
		return "", err
	}

	nonce := make([]byte, gcm.NonceSize())
	if _, err := io.ReadFull(rand.Reader, nonce); err != nil {
		return "", err
	}

	ciphertext := gcm.Seal(nil, nonce, data, nil)
	result := append(nonce, ciphertext...)

	return base64.StdEncoding.EncodeToString(result), nil
}

// decryptB64 decrypts a base64-encoded encrypted vault object
func decryptB64(encryptedB64, password string) (*VAULT, error) {
	// Derive a key from the password using a simple method (not secure for production)
	key := make([]byte, 32)
	copy(key, []byte(password)[:32])

	// Decode the base64 encrypted data
	encrypted, err := base64.StdEncoding.DecodeString(encryptedB64)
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

	nonceSize := gcm.NonceSize()
	if len(encrypted) < nonceSize {
		return nil, fmt.Errorf("ciphertext too short")
	}

	nonce, ciphertext := encrypted[:nonceSize], encrypted[nonceSize:]

	plaintext, err := gcm.Open(nil, nonce, ciphertext, nil)
	if err != nil {
		return nil, err
	}

	var v VAULT
	if err := json.Unmarshal(plaintext, &v); err != nil {
		return nil, err
	}

	return &v, nil
}

// renderEditor simulates the rendering of the editor UI
// In Go, this would typically generate HTML output for a web server
func renderEditor() string {
	var sb strings.Builder

	sb.WriteString("<div id=\"editor\" class=\"hide\">\n")
	sb.WriteString("<div id=\"out\" class=\"hide\">\n")
	sb.WriteString("<div id=\"provs\">\n")

	if vault != nil && vault.Providers != nil {
		for name, prov := range vault.Providers {
			sb.WriteString(fmt.Sprintf("<div class=\"prov\">\n"))
			sb.WriteString(fmt.Sprintf("<h3>%s <button class=\"btn sm\" data-delp=\"%s\">del</button></h3>\n", escapeHTML(name), escapeHTML(name)))

			for k, v := range prov {
				sb.WriteString(fmt.Sprintf(`<div class="kv"><span class="k">%s</span><input data-p="%s" data-k="%s" value="%s"><button class="btn sm" data-del="%s|%s">del</button></div>`,
					escapeHTML(k), escapeHTML(name), escapeHTML(k), escapeHTML(v), escapeHTML(name), escapeHTML(k)))
			}

			sb.WriteString(fmt.Sprintf(`<div class="row" style="margin-top:6px"><input class="nf" data-np="%s" placeholder="newField" style="max-width:180px"><input class="nv" data-np="%s" placeholder="newValue" style="max-width:260px"><button class="btn sm" data-addf="%s">addField</button></div>`,
				escapeHTML(name), escapeHTML(name), escapeHTML(name)))

			sb.WriteString("</div>\n")
		}
	}

	sb.WriteString("</div>\n")
	sb.WriteString("</div>\n")
	sb.WriteString("</div>\n")

	return sb.String()
}

func main() {
	// This is a placeholder for the actual web server implementation
	// In a real application, this would set up HTTP handlers for the UI
	fmt.Println("This is a Go port of the provided Tcl/JavaScript code.")
	fmt.Println("The original code appears to be a web-based vault editor.")
	fmt.Println("This Go version provides the core encryption/decryption functions.")
	fmt.Println("A full web interface would require additional HTTP server code.")
}
