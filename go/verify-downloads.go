// abstraction-provenance: {"artifact_sha256": "4ac8cc3a9ba85de72fd5823758d0934bca0cd56d0adde805ac8855c7fc7819d5", "source_sha256": "0fed9a52fe39dad803724e2ee35889a4c7781dcd93492784564d895c974ee47b", "target_language": "go"}
// verify-downloads.py — portiert nach go
// Quelle: python, Projects@TikTok-Live-Companion:site/scripts/verify-downloads.py
// auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:site/scripts/verify-downloads.py
// Erzeugt: 2026-12-16 durch ABSTRACTIONS_MANAGER.py

package main

import (
	"archive/zip"
	"bytes"
	"crypto/sha256"
	"encoding/hex"
	"encoding/json"
	"flag"
	"fmt"
	"io"
	"log"
	"net/http"
	"os"
	"path/filepath"
	"runtime"
	"strings"
	"time"
)

type Artifact struct {
	Name     string `json:"name"`
	SHA256   string `json:"sha256"`
	Bytes    int    `json:"bytes"`
	Verified bool   `json:"verified"`
}

type Report struct {
	BaseURL   string     `json:"base_url"`
	Artifacts []Artifact `json:"artifacts"`
}

func main() {
	baseURL := flag.String("base-url", "", "Base URL")
	reportPath := flag.String("report", "", "Report path")
	flag.Parse()
	if *baseURL == "" || *reportPath == "" {
		flag.Usage()
		os.Exit(1)
	}

	_, filename, _, ok := runtime.Caller(0)
	if !ok {
		log.Fatal("cannot determine source file path")
	}
	root := filepath.Dir(filepath.Dir(filename))

	checksumPath := filepath.Join(root, "public", "downloads", "tiktok-live-companion-0.8.2-SHA256.txt")
	checksumData, err := os.ReadFile(checksumPath)
	if err != nil {
		log.Fatal(err)
	}
	lines := strings.Split(string(checksumData), "\n")
	for i, line := range lines {
		lines[i] = strings.TrimSuffix(line, "\r")
	}
	if len(lines) > 0 && lines[len(lines)-1] == "" {
		lines = lines[:len(lines)-1]
	}

	client := &http.Client{Timeout: 30 * time.Second}
	var results []Artifact

	for _, line := range lines {
		if line == "" {
			continue
		}
		parts := strings.SplitN(line, "  ", 2)
		if len(parts) != 2 {
			log.Fatalf("invalid checksum line: %s", line)
		}
		expected := parts[0]
		name := parts[1]

		url := strings.TrimRight(*baseURL, "/") + "/downloads/" + name
		resp, err := client.Get(url)
		if err != nil {
			log.Fatal(err)
		}
		data, err := io.ReadAll(resp.Body)
		resp.Body.Close()
		if err != nil {
			log.Fatal(err)
		}

		sum := sha256.Sum256(data)
		actual := hex.EncodeToString(sum[:])

		localPath := filepath.Join(root, "public", "downloads", name)
		localData, err := os.ReadFile(localPath)
		if err != nil {
			log.Fatal(err)
		}
		if actual != expected || !bytes.Equal(data, localData) {
			log.Fatalf("HTTP artifact mismatch: %s", name)
		}

		zipReader, err := zip.NewReader(bytes.NewReader(data), int64(len(data)))
		if err != nil {
			log.Fatalf("Corrupt archive: %s", name)
		}
		for _, f := range zipReader.File {
			rc, err := f.Open()
			if err != nil {
				log.Fatalf("Corrupt archive: %s", name)
			}
			_, err = io.Copy(io.Discard, rc)
			rc.Close()
			if err != nil {
				log.Fatalf("Corrupt archive: %s", name)
			}
		}

		if strings.Contains(name, "-extension-") {
			manifestFile, err := zipReader.Open("manifest.json")
			if err != nil {
				log.Fatalf("Wrong extension version")
			}
			manifestData, err := io.ReadAll(manifestFile)
			manifestFile.Close()
			if err != nil {
				log.Fatalf("Wrong extension version")
			}
			var manifest struct {
				Version string `json:"version"`
			}
			if err := json.Unmarshal(manifestData, &manifest); err != nil {
				log.Fatalf("Wrong extension version")
			}
			if manifest.Version != "0.8.2" {
				log.Fatalf("Wrong extension version")
			}

			sources := []string{"background.js", "content.js", "sidepanel.js", "sidepanel.html"}
			for _, source := range sources {
				srcFile, err := zipReader.Open(source)
				if err != nil {
					log.Fatalf("Extension source mismatch: %s", source)
				}
				srcData, err := io.ReadAll(srcFile)
				srcFile.Close()
				if err != nil {
					log.Fatalf("Extension source mismatch: %s", source)
				}
				localSrcPath := filepath.Join(filepath.Dir(root), "plugin-source", "browser-extension", source)
				localSrcData, err := os.ReadFile(localSrcPath)
				if err != nil {
					log.Fatal(err)
				}
				if !bytes.Equal(srcData, localSrcData) {
					log.Fatalf("Extension source mismatch: %s", source)
				}
			}
		}

		results = append(results, Artifact{
			Name:     name,
			SHA256:   actual,
			Bytes:    len(data),
			Verified: true,
		})
	}

	report := Report{
		BaseURL:   *baseURL,
		Artifacts: results,
	}
	reportBytes, err := json.MarshalIndent(report, "", "  ")
	if err != nil {
		log.Fatal(err)
	}
	if err := os.WriteFile(*reportPath, reportBytes, 0644); err != nil {
		log.Fatal(err)
	}

	resultsBytes, err := json.MarshalIndent(results, "", "  ")
	if err != nil {
		log.Fatal(err)
	}
	fmt.Println(string(resultsBytes))
}
