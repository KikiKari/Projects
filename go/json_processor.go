// abstraction-provenance: {"artifact_sha256": "5fa6808c6376ed5d3a20d41d6e92b04c720b52edbf541cb981c1f42b6ec34c28", "source_sha256": "f68a161573356fe83ce98ebe454cffaef6896f81d310cd932a9847500e671f9b", "target_language": "go"}
// json_processor.py — portiert nach go
// Quelle: python, OpenClaw@gateway1:skills/json-utils/scripts/json_processor.py
// auch in: OpenClaw@gateway2:skills/json-utils/scripts/json_processor.py
// Erzeugt: 2026-12-05 durch ABSTRACTIONS_MANAGER.py

package main

import (
	"bytes"
	"encoding/json"
	"fmt"
	"os"
	"regexp"
	"strings"
)

// JSONProcessingError ist die Basis-Exception für JSON-Verarbeitungsfehler.
type JSONProcessingError struct {
	Msg string
}

func (e *JSONProcessingError) Error() string { return e.Msg }
