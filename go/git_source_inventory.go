// abstraction-provenance: {"artifact_sha256": "17783c733f59b536f370471682b6c3851b3918706cd4e07cee165639b36bfd24", "source_sha256": "42646f32f72b1ca4e041673cd4a65a4b6611379252e110d53df9fb001a5ba6de", "target_language": "go"}
// git_source_inventory.py — portiert nach go
// Quelle: python, OpenClaw@gateway1:skills/script-abstractions-manager/scripts/git_source_inventory.py
// Erzeugt: 2026-12-22 durch ABSTRACTIONS_MANAGER.py

package main

import (
	"bytes"
	"context"
	"crypto/sha256"
	"encoding/hex"
	"errors"
	"fmt"
	"io"
	"io/fs"
	"os"
	"os/exec"
	"path/filepath"
	"regexp"
	"runtime"
	"sort"
	"strconv"
	"strings"
	"sync"
	"time"
)

type Manager struct {
	QuellenDir     string
	Quellen        []SourceConfig
	Quellsprachen  map[string]string
	Ausschluss     []string
	GithubBenutzer string
	MaxBytes       int64
}

type SourceConfig struct {
	Repo    string
	Branches interface{} // "alle" or []string
}

type SnapshotResult struct {
	Version      int                    `json:"version"`
	RunID        string                 `json:"run_id"`
	RunAttempt   int                    `json:"run_attempt"`
	WorkflowSHA  string                 `json:"workflow_sha"`
	Repositories map[string]BranchIndex `json:"repositories"`
}

type BranchIndex map[string]BranchData

type BranchData struct {
	Commit string   `json:"commit"`
	Paths  []string `json:"paths"`
}

type PreparedResult struct {
	Index      SnapshotResult
	Inventory  []InventoryItem
	NextCursor *string
}

type InventoryItem struct {
	Hash         string   `json:"hash"`
	Name         string   `json:"name"`
	Stamm        string   `json:"stamm"`
	Sprache      string   `json:"sprache"`
	Bytes        int      `json:"bytes"`
	Pfad         string   `json:"pfad"`
	Herkunft     []string `json:"herkunft"`
	Prioritaet   string   `json:"prioritaet"`
	CSSOnly      bool     `json:"css_only"`
	SourceBlob   string   `json:"source_blob"`
	SourceRepo   string   `json:"source_repo"`
	SourceCommit string   `json:"source_commit"`
	SourcePath   string   `json:"source_path"`
	SourceSHA256 string   `json:"source_sha256"`
}

func writePrivate(path string, data []byte) error {
	flag := os.O_CREATE | os.O_EXCL | os.O_WRONLY
	f, err := os.OpenFile(path, flag, 0o600)
	if err != nil {
		return err
	}
	defer f.Close()
	_, err = f.Write(data)
	return err
}

func (m *Manager) git(dir string, args ...string) ([]byte, error) {
	ctx, cancel := context.WithTimeout(context.Background(), 30*time.Minute)
	defer cancel()
	cmd := exec.CommandContext(ctx, "git", append([]string{"-C", dir}, args...)...)
	cmd.Stderr = os.Stderr
	return cmd.Output()
}

func (m *Manager) gitWithInput(dir string, input []byte, args ...string) ([]byte, error) {
	ctx, cancel := context.WithTimeout(context.Background(), 30*time.Minute)
	defer cancel()
	cmd := exec.CommandContext(ctx, "git", append([]string{"-C", dir}, args...)...)
	cmd.Stdin = bytes.NewReader(input)
	cmd.Stderr = os.Stderr
	return cmd.Output()
}

func (m *Manager) snapshot(runID string, runAttempt int, workflowSHA string) (SnapshotResult, error) {
	type repoResult struct {
		name    string
		branches BranchIndex
		err     error
	}

	repoChan := make(chan repoResult, len(m.Quellen))
	var wg sync.WaitGroup
	sem := make(chan struct{}, 3)

	for _, source := range m.Quellen {
		wg.Add(1)
		sem <- struct{}{}
		go func(src SourceConfig) {
			defer wg.Done()
			defer func() { <-sem }()
			name, branches, err := m.repositoryIndex(src)
			repoChan <- repoResult{name, branches, err}
		}(source)
	}
	wg.Wait()
	close(repoChan)

	repositories := make(map[string]BranchIndex)
	for res := range repoChan {
		if res.err != nil {
			return SnapshotResult{}, res.err
		}
		repositories[res.name] = res.branches
	}

	return SnapshotResult{
		Version:      1,
		RunID:        runID,
		RunAttempt:   runAttempt,
		WorkflowSHA:  workflowSHA,
		Repositories: repositories,
	}, nil
}

func (m *Manager) repositoryIndex(source SourceConfig) (string, BranchIndex, error) {
	name := source.Repo
	mirror := filepath.Join(m.QuellenDir, name+".git")

	refsOut, err := m.git(mirror, "for-each-ref", "--format=%(refname:strip=2)%00%(objectname)", "refs/heads")
	if err != nil {
		return "", nil, err
	}

	var selected []struct {
		branch string
		commit string
	}
	for _, line := range bytes.Split(refsOut, []byte{'\n'}) {
		if len(line) == 0 {
			continue
		}
		parts := bytes.SplitN(line, []byte{0}, 2)
		if len(parts) != 2 {
			continue
		}
		branch := string(parts[0])
		commit := string(parts[1])
		if source.Branches == "alle" || containsBranch(source.Branches, branch) {
			selected = append(selected, struct {
				branch string
				commit string
			}{branch, commit})
		}
	}

	type branchResult struct {
		branch string
		data   BranchData
		err    error
	}
	branchChan := make(chan branchResult, len(selected))
	var wg sync.WaitGroup
	sem := make(chan struct{}, 2)

	for _, item := range selected {
		wg.Add(1)
		sem <- struct{}{}
		go func(branch, commit string) {
			defer wg.Done()
			defer func() { <-sem }()
			data, err := m.branchIndex(mirror, branch, commit)
			branchChan <- branchResult{branch, data, err}
		}(item.branch, item.commit)
	}
	wg.Wait()
	close(branchChan)

	branches := make(BranchIndex)
	for res := range branchChan {
		if res.err != nil {
			return "", nil, res.err
		}
		branches[res.branch] = res.data
	}

	if len(branches) == 0 || (source.Branches != "alle" && len(branches) != len(source.Branches.([]string))) {
		return "", nil, errors.New("incomplete source branches")
	}
	return name, branches, nil
}

func containsBranch(branches interface{}, branch string) bool {
	if branches == "alle" {
		return true
	}
	for _, b := range branches.([]string) {
		if b == branch {
			return true
		}
	}
	return false
}

func (m *Manager) branchIndex(mirror, branch, commit string) (BranchData, error) {
	out, err := m.git(mirror, "ls-tree", "-r", "-z", "--full-tree", commit)
	if err != nil {
		return BranchData{}, err
	}

	var paths []string
	entries := bytes.Split(out, []byte{0})
	for _, entry := range entries {
		if len(entry) == 0 {
			continue
		}
		parts := bytes.SplitN(entry, []byte{'\t'}, 2)
		if len(parts) != 2 {
			continue
		}
		meta := parts[0]
		pathBytes := parts[1]
		metaParts := bytes.Split(meta, []byte{' '})
		if len(metaParts) < 2 {
			continue
		}
		if string(metaParts[1]) != "blob" {
			continue
		}
		path := string(pathBytes)
		ext := strings.ToLower(filepath.Ext(path))
		if _, ok := m.Quellsprachen[ext]; ok {
			paths = append(paths, path)
		}
	}
	return BranchData{Commit: commit, Paths: paths}, nil
}

func (m *Manager) prepareGitSources(directory string, state map[string]interface{}, priority string, count int, runID string, runAttempt int, workflowSHA string) (PreparedResult, error) {
	if err := os.MkdirAll(m.QuellenDir, 0o755); err != nil {
		return PreparedResult{}, err
	}

	type updateResult struct {
		err error
	}
	updateChan := make(chan updateResult, len(m.Quellen))
	var wg sync.WaitGroup
	sem := make(chan struct{}, 3)

	for _, source := range m.Quellen {
		wg.Add(1)
		sem <- struct{}{}
		go func(src SourceConfig) {
			defer wg.Done()
			defer func() { <-sem }()
			err := m.updateSource(src)
			updateChan <- updateResult{err}
		}(source)
	}
	wg.Wait()
	close(updateChan)

	for res := range updateChan {
		if res.err != nil {
			return PreparedResult{}, res.err
		}
	}

	index, err := m.snapshot(runID, runAttempt, workflowSHA)
	if err != nil {
		return PreparedResult{}, err
	}

	type branchItem struct {
		repo   string
		branch string
		commit string
	}
	var branches []branchItem
	for repo, details := range index.Repositories {
		for branch, data := range details {
			branches = append(branches, branchItem{repo, branch, data.Commit})
		}
	}

	type listResult struct {
		records []sourceRecord
		err     error
	}
	listChan := make(chan listResult, len(branches))
	wg = sync.WaitGroup{}
	sem = make(chan struct{}, 6)

	for _, item := range branches {
		wg.Add(1)
		sem <- struct{}{}
		go func(b branchItem) {
			defer wg.Done()
			defer func() { <-sem }()
			records, err := m.listBranch(b.repo, b.branch, b.commit)
			listChan <- listResult{records, err}
		}(item)
	}
	wg.Wait()
	close(listChan)

	var sources []sourceRecord
	for res := range listChan {
		if res.err != nil {
			return PreparedResult{}, res.err
		}
		sources = append(sources, res.records...)
	}

	type sourceRecord struct {
		repo     string
		branch   string
		commit   string
		path     string
		language string
		oid      string
	}

	grouped := make(map[string]*groupedItem)
	for _, src := range sources {
		origin := fmt.Sprintf("%s@%s:%s", src.repo, src.branch, src.path)
		item, ok := grouped[src.oid]
		if !ok {
			item = &groupedItem{
				blob:      src.oid,
				repo:      src.repo,
				commit:    src.commit,
				path:      src.path,
				sprache:   src.language,
				herkunft:  []string{},
				prioritaet: m.prioritaet(src.path, src.language),
			}
			grouped[src.oid] = item
		}
		item.herkunft = append(item.herkunft, origin)
	}

	type groupedItem struct {
		blob       string
		repo       string
		commit     string
		path       string
		sprache    string
		herkunft   []string
		prioritaet string
	}

	rank := map[string]int{"high": 0, "medium": 1, "low": 2}
	var candidates []*groupedItem
	for _, item := range grouped {
		if priority == "alle" || item.prioritaet == priority {
			candidates = append(candidates, item)
		}
	}

	sort.Slice(candidates, func(i, j int) bool {
		ri := rank[candidates[i].prioritaet]
		rj := rank[candidates[j].prioritaet]
		if ri != rj {
			return ri < rj
		}
		return filepath.Base(candidates[i].path) < filepath.Base(candidates[j].path)
	})

	cursor := getCursor(state, priority)
	if cursor != "" {
		pos := -1
		for i, item := range candidates {
			if item.blob == cursor {
				pos = i
				break
			}
		}
		if pos >= 0 {
			candidates = append(candidates[pos+1:], candidates[:pos+1]...)
		}
	}

	if count < len(candidates) {
		candidates = candidates[:count]
	}

	byRepo := make(map[string][]*groupedItem)
	for _, item := range candidates {
		byRepo[item.repo] = append(byRepo[item.repo], item)
	}

	type readResult struct {
		items map[string][]byte
		err   error
	}
	readChan := make(chan readResult, len(byRepo))
	wg = sync.WaitGroup{}
	sem = make(chan struct{}, 3)

	for repo, items := range byRepo {
		wg.Add(1)
		sem <- struct{}{}
		go func(r string, its []*groupedItem) {
			defer wg.Done()
			defer func() { <-sem }()
			result, err := m.readBlobs(r, its)
			readChan <- readResult{result, err}
		}(repo, items)
	}
	wg.Wait()
	close(readChan)

	loaded := make(map[string][]byte)
	for res := range readChan {
		if res.err != nil {
			return PreparedResult{}, res.err
		}
		for k, v := range res.items {
			loaded[k] = v
		}
	}

	sourceDir := filepath.Join(directory, "sources")
	if err := os.MkdirAll(sourceDir, 0o700); err != nil {
		return PreparedResult{}, err
	}

	var inventory []InventoryItem
	for _, item := range candidates {
		raw, ok := loaded[item.blob]
		if !ok || len(bytes.TrimSpace(raw)) == 0 || m.enthaeltZugangsdaten(raw) {
			continue
		}
		digest := sha256.Sum256(raw)
		digestStr := hex.EncodeToString(digest[:])
		target := filepath.Join(sourceDir, digestStr)
		if _, err := os.Stat(target); os.IsNotExist(err) {
			if err := writePrivate(target, raw); err != nil {
				return PreparedResult{}, err
			}
		}
		sourcePath := item.path
		inventory = append(inventory, InventoryItem{
			Hash:         digestStr[:16],
			Name:         filepath.Base(sourcePath),
			Stamm:        strings.TrimSuffix(filepath.Base(sourcePath), filepath.Ext(sourcePath)),
			Sprache:      item.sprache,
			Bytes:        len(raw),
			Pfad:         target,
			Herkunft:     item.herkunft,
			Prioritaet:   item.prioritaet,
			CSSOnly:      false,
			SourceBlob:   item.blob,
			SourceRepo:   item.repo,
			SourceCommit: item.commit,
			SourcePath:   item.path,
			SourceSHA256: digestStr,
		})
	}

	var nextCursor *string
	if len(candidates) > 0 {
		c := candidates[len(candidates)-1].blob
		nextCursor = &c
	}

	return PreparedResult{Index: index, Inventory: inventory, NextCursor: nextCursor}, nil
}

func getCursor(state map[string]interface{}, priority string) string {
	if state == nil {
		return ""
	}
	cursorMap, ok := state["auswahl_blob_cursor"].(map[string]interface{})
	if !ok {
		return ""
	}
	val, ok := cursorMap[priority].(string)
	if !ok {
		return ""
	}
	return val
}

func (m *Manager) updateSource(source SourceConfig) error {
	repo := source.Repo
	mirror := filepath.Join(m.QuellenDir, repo+".git")
	if _, err := os.Stat(mirror); err == nil {
		_, err := m.git(mirror, "remote", "update", "--prune")
		return err
	}
	url := fmt.Sprintf("https://github.com/%s/%s.git", m.GithubBenutzer, repo)
	_, err := m.git(mirror, "clone", "--mirror", "--filter=blob:none", url, mirror)
	return err
}

func (m *Manager) listBranch(repo, branch, commit string) ([]sourceRecord, error) {
	mirror := filepath.Join(m.QuellenDir, repo+".git")
	out, err := m.git(mirror, "ls-tree", "-r", "-z", "--full-tree", commit)
	if err != nil {
		return nil, err
	}

	var records []sourceRecord
	entries := bytes.Split(out, []byte{0})
	oidRegex := regexp.MustCompile(`^[0-9a-f]{40}$`)

	for _, entry := range entries {
		if len(entry) == 0 {
			continue
		}
		parts := bytes.SplitN(entry, []byte{'\t'}, 2)
		if len(parts) != 2 {
			continue
		}
		meta := parts[0]
		pathBytes := parts[1]
		metaParts := bytes.SplitN(meta, []byte{' '}, 3)
		if len(metaParts) != 3 {
			continue
		}
		mode := metaParts[0]
		kind := metaParts[1]
		oid := metaParts[2]
		if string(kind) != "blob" || (string(mode) != "100644" && string(mode) != "100755") {
			continue
		}
		path := strings.ReplaceAll(string(pathBytes), "\\\\", "/")
		ext := strings.ToLower(filepath.Ext(path))
		language, ok := m.Quellsprachen[ext]
		if !ok {
			continue
		}
		excluded := false
		for _, pattern := range m.Ausschluss {
			if strings.Contains("/"+path, pattern) {
				excluded = true
				break
			}
		}
		if excluded {
			continue
		}
		oidStr := string(oid)
		if !oidRegex.MatchString(oidStr) {
			return nil, errors.New("invalid Git blob identity")
		}
		records = append(records, sourceRecord{
			repo:     repo,
			branch:   branch,
			commit:   commit,
			path:     path,
			language: language,
			oid:      oidStr,
		})
	}
	return records, nil
}

func (m *Manager) readBlobs(repo string, items []*groupedItem) (map[string][]byte, error) {
	mirror := filepath.Join(m.QuellenDir, repo+".git")
	var requested bytes.Buffer
	for _, item := range items {
		requested.WriteString(item.blob)
		requested.WriteByte('\n')
	}

	checkOut, err := m.gitWithInput(mirror, requested.Bytes(), "cat-file", "--batch-check=%(objectname) %(objecttype) %(objectsize)")
	if err != nil {
		return nil, err
	}
	checkLines := bytes.Split(bytes.TrimSpace(checkOut), []byte{'\n'})
	if len(checkLines) != len(items) {
		return nil, errors.New("incomplete Git blob metadata")
	}

	type eligibleItem struct {
		item *groupedItem
		size int
	}
	var eligible []eligibleItem
	for i, line := range checkLines {
		fields := bytes.Fields(line)
		if len(fields) != 3 {
			return nil, errors.New("invalid Git blob metadata")
		}
		if string(fields[0]) != items[i].blob || string(fields[1]) != "blob" {
			return nil, errors.New("invalid Git blob metadata")
		}
		size, err := strconv.Atoi(string(fields[2]))
		if err != nil {
			return nil, err
		}
		if int64(size) <= m.MaxBytes {
			eligible = append(eligible, eligibleItem{items[i], size})
		}
	}

	if len(eligible) == 0 {
		return make(map[string][]byte), nil
	}

	var wanted bytes.Buffer
	for _, e := range eligible {
		wanted.WriteString(e.item.blob)
		wanted.WriteByte('\n')
	}

	blobOut, err := m.gitWithInput(mirror, wanted.Bytes(), "cat-file", "--batch")
	if err != nil {
		return nil, err
	}

	result := make(map[string][]byte)
	reader := bytes.NewReader(blobOut)
	for _, e := range eligible {
		headerLine, err := readLine(reader)
		if err != nil {
			return nil, errors.New("invalid Git blob response")
		}
		header := bytes.Fields(headerLine)
		if len(header) != 3 || string(header[0]) != e.item.blob || string(header[1]) != "blob" {
			return nil, errors.New("invalid Git blob response")
		}
		size, err := strconv.Atoi(string(header[2]))
		if err != nil || size != e.size {
			return nil, errors.New("invalid Git blob response")
		}
		raw := make([]byte, size)
		n, err := io.ReadFull(reader, raw)
		if err != nil || n != size {
			return nil, errors.New("incomplete Git blob response")
		}
		nl := make([]byte, 1)
		if _, err := io.ReadFull(reader, nl); err != nil || nl[0] != '\n' {
			return nil, errors.New("incomplete Git blob response")
		}
		result[e.item.blob] = raw
	}
	return result, nil
}

func readLine(r *bytes.Reader) ([]byte, error) {
	var line []byte
	for {
		b, err := r.ReadByte()
		if err != nil {
			if err == io.EOF && len(line) > 0 {
				return line, nil
			}
			return nil, err
		}
		if b == '\n' {
			return line, nil
		}
		line = append(line, b)
	}
}

func (m *Manager) prioritaet(path, language string) string {
	// Placeholder - implement according to actual logic
	return "medium"
}

func (m *Manager) enthaeltZugangsdaten(data []byte) bool {
	// Placeholder - implement according to actual logic
	return false
}

func main() {
	// Example usage - replace with actual implementation
	runtime.GOMAXPROCS(runtime.NumCPU())
	
	manager := &Manager{
		QuellenDir:     "/tmp/quellen",
		GithubBenutzer: "user",
		MaxBytes:       1024 * 1024, // 1MB
		Quellsprachen: map[string]string{
			".go":   "go",
			".py":   "python",
			".js":   "javascript",
			".ts":   "typescript",
			".java": "java",
		},
		Ausschluss: []string{"/vendor/", "/node_modules/"},
		Quellen: []SourceConfig{
			{Repo: "repo1", Branches: "alle"},
			{Repo: "repo2", Branches: []string{"main", "develop"}},
		},
	}

	state := map[string]interface{}{}
	result, err := manager.prepareGitSources("/tmp/output", state, "alle", 10, "run123", 1, "abcdef123456")
	if err != nil {
		fmt.Fprintf(os.Stderr, "Error: %v\n", err)
		os.Exit(1)
	}
	fmt.Printf("Indexed %d repositories, prepared %d sources\n", len(result.Index.Repositories), len(result.Inventory))
}
