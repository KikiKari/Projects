// abstraction-provenance: {"artifact_sha256": "5744dbf50771d8cc386708f2bf0195edb541840a4694c7a1295d201d363cf473", "source_sha256": "3e2dced1583229aab95dc56f3e3cfe0c2b6d405bdfb1ee630f0bd593ab520aa9", "target_language": "go"}
// ABSTRACTIONS_MANAGER.py — portiert nach go
// Quelle: python, OpenClaw@gateway1:skills/script-abstractions-manager/scripts/ABSTRACTIONS_MANAGER.py
// Erzeugt: 2026-12-25 durch ABSTRACTIONS_MANAGER.py

package main

import (
	"bufio"
	"bytes"
	"context"
	"crypto/sha256"
	"encoding/hex"
	"encoding/json"
	"errors"
	"flag"
	"fmt"
	"io"
	"log"
	"math"
	"net/http"
	"os"
	"os/exec"
	"path/filepath"
	"regexp"
	"sort"
	"strings"
	"sync"
	"syscall"
	"time"
)

// ---------------------------------------------------------------------------
// Konfiguration
// ---------------------------------------------------------------------------

func getEnv(key, def string) string {
	if v := os.Getenv(key); v != "" {
		return v
	}
	return def
}

var (
	workspace        = getEnv("ABSTRACTIONS_WORKSPACE", "/home/openclaw/.openclaw/workspace")
	abstractionsRepo = filepath.Join(workspace, "git", "OpenClaw-gateway1-abstractions")
	quellenDir       = filepath.Join(workspace, "git", "quellen")
	logDir           = filepath.Join(workspace, "logs", "abstractions-manager")
	stateFile        = filepath.Join(workspace, "db", "abstractions_state.json")
)

const githubBenutzer = "KikiKari"

// QuellenEintrag beschreibt die Herkunft der Quelldateien. Projects wird ueber
// alle Branches gelesen, weil dort jedes Projekt in einem eigenen verwaisten
// Branch liegt.
type QuellenEintrag struct {
	Repo     string
	Branches interface{} // []string oder "alle"
}

var quellen = []QuellenEintrag{
	{"OpenClaw", []string{"main", "gateway1", "gateway2"}},
	{"Projects", "alle"},
	{"Onboarding", []string{"main"}},
}

// Dateiendung -> Quellsprache. Bestimmt zugleich, was eingelesen wird.
var quellsprachen = map[string]string{
	".pl": "perl5", ".pm": "perl5",
	".raku": "perl6", ".rakumod": "perl6",
	".rb": "ruby", ".lua": "lua", ".go": "go",
	".ps1": "powershell", ".psm1": "powershell",
	".sh": "shell", ".bash": "shell",
	".tcl": "tcl",
	".html": "html", ".htm": "html",
	".js": "javascript", ".mjs": "javascript", ".cjs": "javascript",
	".py": "python",
	".css": "css",
	".java": "java", ".c": "c", ".cpp": "cpp", ".cc": "cpp", ".cxx": "cpp",
	".php": "php", ".fs": "fsharp", ".fsx": "fsharp",
}

// Zielsprache beschreibt eine Zielsprache mit Endung und Bezeichnung.
type Zielsprache struct {
	Ext         string
	Bezeichnung string
}

// Die Zielverzeichnisse, nach der Vorlage aus
// OpenClaw@gateway1-abstractions. Sie liegen im Wurzelverzeichnis des
// Abstraktions-Repositories.
var zielsprachen = map[string]Zielsprache{
	"javascript": {".js", "JavaScript fuer Node 20"},
	"perl5":      {".pl", "Perl 5 mit use strict und use warnings"},
	"powershell": {".ps1", "PowerShell 7"},
	"python":     {".py", "Python 3.12"},
	"shell":      {".sh", "Bash 5 mit set -euo pipefail"},
	"tcl":        {".tcl", "Tcl 8.6"},
	"perl6":      {".raku", "Raku"},
	"ruby":       {".rb", "Ruby"},
	"lua":        {".lua", "Lua"},
	"go":         {".go", "Go"},
	"java":       {".java", "Java"},
	"c":          {".c", "C"},
	"cpp":        {".cpp", "C++"},
	"php":        {".php", "PHP"},
	"fsharp":     {".fs", "F#"},
	"css":        {".css", "CSS"},
}

// Verzeichnisse und Muster, die nie eing
