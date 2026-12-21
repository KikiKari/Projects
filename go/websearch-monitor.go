// abstraction-provenance: {"artifact_sha256": "0fcc29eefa902f7d0192f251d228c1c60e49a88d41eca6bbe1b8adc73c6d58b3", "source_sha256": "296d7bf0d3cace886989f316ec627d932e5f8a2dff0be67e37a7b700ce6a1637", "target_language": "go"}
// websearch-monitor.sh — portiert nach go
// Quelle: shell, OpenClaw@gateway1:scripts/websearch-monitor.sh
// auch in: OpenClaw@gateway2:scripts/websearch-monitor.sh
// Erzeugt: 2026-12-21 durch ABSTRACTIONS_MANAGER.py

package main

import (
	"fmt"
	"io"
	"os"
	"os/exec"
	"strings"
)

func runPipeline(producer string, args []string, jqExpression string) error {
	producerCmd := exec.Command(producer, args...)
	producerCmd.Stderr = io.Discard

	stdout, err := producerCmd.StdoutPipe()
	if err != nil {
		return err
	}

	jqCmd := exec.Command("jq", "-r", jqExpression)
	jqCmd.Stdin = stdout
	jqCmd.Stdout = os.Stdout
	jqCmd.Stderr = os.Stderr

	if err := producerCmd.Start(); err != nil {
		_ = stdout.Close()
		return jqCmd.Run()
	}

	jqErr := jqCmd.Run()
	_ = producerCmd.Wait()
	return jqErr
}

func main() {
	topic := "Linux kernel security updates"
	if len(os.Args) > 1 && os.Args[1] != "" {
		topic = os.Args[1]
	}

	fmt.Printf("Prüfe: %s\n", topic)

	if _, err := exec.LookPath("tvly"); err == nil {
		_ = runPipeline("tvly", []string{
			"search", topic,
			"--topic", "news",
			"--time-range", "week",
			"--max-results", "5",
			"--include-answer", "advanced",
		}, `.answer // "Keine Zusammenfassung verfügbar"`)
		return
	}

	query := strings.ReplaceAll(topic, " ", "+")
	err := runPipeline("curl", []string{
		"-s",
		"http://localhost:8888/search?q=" + query + "&format=json",
	}, `.results[:3] | .[] | "\(.title)\n\(.url)"`)
	if err != nil {
		fmt.Println("SearXNG nicht verfügbar")
	}
}
