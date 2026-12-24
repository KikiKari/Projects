// abstraction-provenance: {"artifact_sha256": "4445afff3a5381ef128db3b204da283e68056c614e395885b018450eacf90bb3", "source_sha256": "58a64ee7578033eb123e1e7e23612089630a0f786003006c76e9030db1751ffe", "target_language": "go"}
// index-erFv57XC.css — portiert nach go
// Quelle: css, Projects@Weather-Check:Weather-Check/assets/index-erFv57XC.css
// Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py

package main

import (
	"fmt"
	"os"
	"strings"
)

type node struct {
	head       string
	raw        string
	declarations []string
	children   []*node
	nested     bool
}

func main() {
	if len(os.Args) < 2 || len(os.Args) > 3 {
		fmt.Fprintln(os.Stderr, "Usage: program <output.css> [input.css]")
		os.Exit(2)
	}

	inputPath := "index-erFv57XC.css"
	if len(os.Args) == 3 {
		inputPath = os.Args[2]
	}

	source, err := os.ReadFile(inputPath)
	if err != nil {
		fmt.Fprintln(os.Stderr, err)
		os.Exit(1)
	}

	nodes, err := parseRules(string(source))
	if err != nil {
		fmt.Fprintln(os.Stderr, err)
		os.Exit(1)
	}

	var output strings.Builder
	for _, n := range nodes {
		writeNode(&output, n)
	}

	if err := os.WriteFile(os.Args[1], []byte(output.String()), 0644); err != nil {
		fmt.Fprintln(os.Stderr, err)
		os.Exit(1)
	}
}

func parseRules(source string) ([]*node, error) {
	var nodes []*node
	for pos := 0; pos < len(source); {
		pos = skipSpaceAndComments(source, pos)
		if pos >= len(source) {
			break
		}
		if source[pos] == '}' {
			return nil, fmt.Errorf("unexpected closing brace at byte %d", pos)
		}

		end, delim, err := findDelimiter(source, pos)
		if err != nil {
			return nil, err
		}
		head := strings.TrimSpace(source[pos:end])

		switch delim {
		case ';':
			if head != "" {
				nodes = append(nodes, &node{raw: head + ";"})
			}
			pos = end + 1
		case '{':
			bodyStart := end + 1
			bodyEnd, err := findMatchingBrace(source, end)
			if err != nil {
				return nil, err
			}
			body := source[bodyStart:bodyEnd]
			n := &node{head: head}
			if containsRuleBlock(body) {
				n.nested = true
				n.children, err = parseRules(body)
				if err != nil {
					return nil, err
				}
			} else {
				n.declarations = splitDeclarations(body)
			}
			nodes = append(nodes, n)
			pos = bodyEnd + 1
		case '}':
			return nil, fmt.Errorf("unexpected closing brace at byte %d", end)
		case 0:
			if head != "" {
				return nil, fmt.Errorf("unterminated rule beginning with %q", head)
			}
			pos = len(source)
		}
	}
	return nodes, nil
}

func skipSpaceAndComments(s string, pos int) int {
	for pos < len(s) {
		if isSpace(s[pos]) {
			pos++
			continue
		}
		if pos+1 < len(s) && s[pos] == '/' && s[pos+1] == '*' {
			end := strings.Index(s[pos+2:], "*/")
			if end < 0 {
				return len(s)
			}
			pos += end + 4
			continue
		}
		break
	}
	return pos
}

func findDelimiter(s string, start int) (int, byte, error) {
	var quote byte
	escaped := false
	parenDepth, bracketDepth := 0, 0

	for i := start; i < len(s); i++ {
		c := s[i]
		if quote != 0 {
			if escaped {
				escaped = false
			} else if c == '\\' {
				escaped = true
			} else if c == quote {
				quote = 0
			}
			continue
		}

		if i+1 < len(s) && c == '/' && s[i+1] == '*' {
			end := strings.Index(s[i+2:], "*/")
			if end < 0 {
				return 0, 0, fmt.Errorf("unterminated comment at byte %d", i)
			}
			i += end + 3
			continue
		}

		switch c {
		case '\'', '"':
			quote = c
		case '(':
			parenDepth++
		case ')':
			if parenDepth > 0 {
				parenDepth--
			}
		case '[':
			bracketDepth++
		case ']':
			if bracketDepth > 0 {
				bracketDepth--
			}
		case '{', ';', '}':
			if parenDepth == 0 && bracketDepth == 0 {
				return i, c, nil
			}
		}
	}
	return len(s), 0, nil
}

func findMatchingBrace(s string, open int) (int, error) {
	depth := 1
	var quote byte
	escaped := false
	parenDepth := 0

	for i := open + 1; i < len(s); i++ {
		c := s[i]
		if quote != 0 {
			if escaped {
				escaped = false
			} else if c == '\\' {
				escaped = true
			} else if c == quote {
				quote = 0
			}
			continue
		}

		if i+1 < len(s) && c == '/' && s[i+1] == '*' {
			end := strings.Index(s[i+2:], "*/")
			if end < 0 {
				return 0, fmt.Errorf("unterminated comment at byte %d", i)
			}
			i += end + 3
			continue
		}

		switch c {
		case '\'', '"':
			quote = c
		case '(':
			parenDepth++
		case ')':
			if parenDepth > 0 {
				parenDepth--
			}
		case '{':
			if parenDepth == 0 {
				depth++
			}
		case '}':
			if parenDepth == 0 {
				depth--
				if depth == 0 {
					return i, nil
				}
			}
		}
	}
	return 0, fmt.Errorf("unclosed block beginning at byte %d", open)
}

func containsRuleBlock(body string) bool {
	_, delim, err := findDelimiter(body, 0)
	return err == nil && delim == '{'
}

func splitDeclarations(body string) []string {
	var declarations []string
	start := 0
	var quote byte
	escaped := false
	parenDepth, bracketDepth := 0, 0

	for i := 0; i < len(body); i++ {
		c := body[i]
		if quote != 0 {
			if escaped {
				escaped = false
			} else if c == '\\' {
				escaped = true
			} else if c == quote {
				quote = 0
			}
			continue
		}

		if i+1 < len(body) && c == '/' && body[i+1] == '*' {
			end := strings.Index(body[i+2:], "*/")
			if end >= 0 {
				i += end + 3
			}
			continue
		}

		switch c {
		case '\'', '"':
			quote = c
		case '(':
			parenDepth++
		case ')':
			if parenDepth > 0 {
				parenDepth--
			}
		case '[':
			bracketDepth++
		case ']':
			if bracketDepth > 0 {
				bracketDepth--
			}
		case ';':
			if parenDepth == 0 && bracketDepth == 0 {
				if declaration := strings.TrimSpace(body[start:i]); declaration != "" {
					declarations = append(declarations, declaration)
				}
				start = i + 1
			}
		}
	}

	if declaration := strings.TrimSpace(body[start:]); declaration != "" {
		declarations = append(declarations, declaration)
	}
	return declarations
}

func writeNode(output *strings.Builder, n *node) {
	if n.raw != "" {
		output.WriteString(n.raw)
		return
	}

	output.WriteString(n.head)
	output.WriteByte('{')
	if n.nested {
		for _, child := range n.children {
			writeNode(output, child)
		}
	} else {
		for _, declaration := range n.declarations {
			output.WriteString(declaration)
			output.WriteByte(';')
		}
	}
	output.WriteByte('}')
}

func isSpace(c byte) bool {
	return c == ' ' || c == '\t' || c == '\n' || c == '\r' || c == '\f'
}
