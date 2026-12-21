// abstraction-provenance: {"artifact_sha256": "0c4c8064aa13d60dafb91f3d5311fcdce695b49a8962fe61da28907f954e12cc", "source_sha256": "96bc42702f7353c32233c223d61dd11f2f99033267aeefac838aea8983a67735", "target_language": "go"}
// wait-for-text.sh — portiert nach go
// Quelle: shell, OpenClaw@gateway1:skills/tmux/scripts/wait-for-text.sh
// auch in: OpenClaw@gateway2:skills/tmux/scripts/wait-for-text.sh
// Erzeugt: 2026-12-21 durch ABSTRACTIONS_MANAGER.py

// 2>/dev/null; tmp=$(mktemp "${TMPDIR:-/tmp}/wait-for-text.XXXXXX.go") || exit 1; trap 'rm -f "$tmp"' EXIT; tail -n +3 "$0" > "$tmp"; go run "$tmp" "$@"; status=$?; rm -f "$tmp"; exit "$status"
package main

import (
	"bytes"
	"fmt"
	"math"
	"os"
	"os/exec"
	"strconv"
	"strings"
	"time"
)

const usageText = `Usage: wait-for-text.sh -t target -p pattern [options]

Poll a tmux pane for text and exit when found.

Options:
  -t, --target    tmux target (session:window.pane), required
  -p, --pattern   regex pattern to look for, required
  -F, --fixed     treat pattern as a fixed string (grep -F)
  -T, --timeout   seconds to wait (integer, default: 15)
  -i, --interval  poll interval in seconds (default: 0.5)
  -l, --lines     number of history lines to inspect (integer, default: 1000)
  -h, --help      show this help
`

func usage() {
	fmt.Fprint(os.Stdout, usageText)
}

func isUnsignedInteger(s string) bool {
	if s == "" {
		return false
	}
	for _, c := range s {
		if c < '0' || c > '9' {
			return false
		}
	}
	return true
}

func main() {
	target := ""
	pattern := ""
	fixed := false
	timeoutText := "15"
	intervalText := "0.5"
	lines := "1000"

	args := os.Args[1:]
	for i := 0; i < len(args); {
		arg := args[i]
		switch arg {
		case "-t", "--target", "-p", "--pattern", "-T", "--timeout", "-i", "--interval", "-l", "--lines":
			if i+1 >= len(args) {
				fmt.Fprintf(os.Stderr, "option requires an argument: %s\n", arg)
				usage()
				os.Exit(1)
			}
			value := args[i+1]
			switch arg {
			case "-t", "--target":
				target = value
			case "-p", "--pattern":
				pattern = value
			case "-T", "--timeout":
				timeoutText = value
			case "-i", "--interval":
				intervalText = value
			case "-l", "--lines":
				lines = value
			}
			i += 2
		case "-F", "--fixed":
			fixed = true
			i++
		case "-h", "--help":
			usage()
			return
		default:
			fmt.Fprintf(os.Stderr, "Unknown option: %s\n", arg)
			usage()
			os.Exit(1)
		}
	}

	if target == "" || pattern == "" {
		fmt.Fprintln(os.Stderr, "target and pattern are required")
		usage()
		os.Exit(1)
	}

	if !isUnsignedInteger(timeoutText) {
		fmt.Fprintln(os.Stderr, "timeout must be an integer number of seconds")
		os.Exit(1)
	}
	if !isUnsignedInteger(lines) {
		fmt.Fprintln(os.Stderr, "lines must be an integer")
		os.Exit(1)
	}

	timeoutValue, err := strconv.ParseInt(timeoutText, 10, 64)
	if err != nil {
		// Bash arithmetic uses signed integer arithmetic; retain its low-order bits.
		var n uint64
		for _, c := range timeoutText {
			n = n*10 + uint64(c-'0')
		}
		timeoutValue = int64(n)
	}

	intervalSeconds, err := strconv.ParseFloat(intervalText, 64)
	if err != nil || math.IsNaN(intervalSeconds) || math.IsInf(intervalSeconds, 0) || intervalSeconds < 0 {
		fmt.Fprintf(os.Stderr, "sleep: invalid time interval '%s'\n", intervalText)
		os.Exit(1)
	}

	if _, err := exec.LookPath("tmux"); err != nil {
		fmt.Fprintln(os.Stderr, "tmux not found in PATH")
		os.Exit(1)
	}

	deadline := time.Now().Unix() + timeoutValue
	grepArgs := []string{"-E", "--", pattern}
	if fixed {
		grepArgs[0] = "-F"
	}

	var paneText []byte
	for {
		cmd := exec.Command("tmux", "capture-pane", "-p", "-J", "-t", target, "-S", "-"+lines)
		output, _ := cmd.Output()
		paneText = bytes.TrimRight(output, "\n")

		grepInput := make([]byte, len(paneText)+1)
		copy(grepInput, paneText)
		grepInput[len(paneText)] = '\n'

		grep := exec.Command("grep", grepArgs...)
		grep.Stdin = bytes.NewReader(grepInput)
		if err := grep.Run(); err == nil {
			os.Exit(0)
		}

		if time.Now().Unix() >= deadline {
			fmt.Fprintf(os.Stderr, "Timed out after %ss waiting for pattern: %s\n", timeoutText, pattern)
			fmt.Fprintf(os.Stderr, "Last %s lines from %s:\n", lines, target)
			_, _ = os.Stderr.Write(paneText)
			_, _ = os.Stderr.Write([]byte{'\n'})
			os.Exit(1)
		}

		sleepDuration := time.Duration(intervalSeconds * float64(time.Second))
		if intervalSeconds > float64(math.MaxInt64)/float64(time.Second) {
			sleepDuration = time.Duration(math.MaxInt64)
		}
		time.Sleep(sleepDuration)
	}
}
