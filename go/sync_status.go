// abstraction-provenance: {"artifact_sha256": "b463336331fe303e67501aa1321775eed0530e54efddbc107497ad1f4ed5e0d0", "source_sha256": "bdae82d3ec0fc4e8614fc802f7059942e7aba36bab0cd06bdf01f8376c3c863c", "target_language": "go"}
// sync_status.py — portiert nach go
// Quelle: python, OpenClaw@gateway1:skills/sync-utils/scripts/sync_status.py
// auch in: OpenClaw@gateway2:skills/sync-utils/scripts/sync_status.py
// Erzeugt: 2026-12-18 durch ABSTRACTIONS_MANAGER.py

package main

import (
	"bytes"
	"encoding/json"
	"fmt"
	"io/fs"
	"os"
	"path/filepath"
	"sort"
	"strings"
	"time"
)

// Verzeichnisse und State-Datei
const (
	clawhubDir = "/home/openclaw/.openclaw/workspace/skills"
	gitDir     = "/home/openclaw/.openclaw/workspace/git/skills"
	stateFile  = "/home/openclaw/.openclaw/workspace/db/sync_state.json"
)

// SkillStatus beschreibt den Sync-Zustand eines Skills
type SkillStatus struct {
	Name         string
	InClawhub    bool
	InGit        bool
	HasGitRepo   bool
	Status       string
	LastModified map[string]string
}

// pathExists entspricht Path.exists()
func pathExists(p string) bool {
	_, err := os.Stat(p)
	return err == nil
}

// maxModTime liefert die groesste mtime aller Dateien unterhalb von root.
