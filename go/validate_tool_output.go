// abstraction-provenance: {"artifact_sha256": "03a8e5d8f056b9566084266520d6d3ff8df953a5bb0fde95faadcee46c7e80c9", "source_sha256": "fa9702cab516ee001c6aed000a02fb03a668ab1c12ea14c1aa138a197804ee10", "target_language": "go"}
// validate_tool_output.py — portiert nach go
// Quelle: python, OpenClaw@gateway1:skills/json-utils/scripts/validate_tool_output.py
// auch in: OpenClaw@gateway2:skills/json-utils/scripts/validate_tool_output.py
// Erzeugt: 2026-12-21 durch ABSTRACTIONS_MANAGER.py

package main

import (
	"bytes"
	"encoding/json"
	"errors"
	"flag"
	"fmt"
	"io"
	"math"
	"os"
	"strconv"
	"strings"
)

type FieldInfo struct {
	Name        string
	Type        string
	Required    bool
	HasDefault  bool
	Default     interface{}
	Description string
}

type OrderedObject struct {
	Keys   []string
	Values map[string]interface{}
}

func (o OrderedObject) MarshalJSON() ([]byte, error) {
	var b bytes.Buffer
	b.WriteByte('{')
	for i, key := range o.Keys {
		if i > 0 {
			b.WriteByte(',')
		}
		encodedKey, err := json.Marshal(key)
		if err != nil {
			return nil, err
		}
		encodedValue, err := json.Marshal(o.Values[key])
		if err != nil {
			return nil, err
		}
		b.Write(encodedKey)
		b.WriteByte(':')
		b.Write(encodedValue)
	}
	b.WriteByte('}')
	return b.Bytes(), nil
}

func decodeJSON(data string) (interface{}, error) {
	decoder := json.NewDecoder(strings.NewReader(data))
	decoder.UseNumber()

	var value interface{}
	if err := decoder.Decode(&value); err != nil {
		return nil, err
	}

	var extra interface{}
	if err := decoder.Decode(&extra); err != io.EOF {
		if err == nil {
			return nil, errors.New("extra data after JSON value")
		}
		return nil, err
	}
	return value, nil
}

func repairJSON(input string) string {
	s := strings.TrimSpace(input)

	if strings.HasPrefix(s, "```") {
		if i := strings.IndexByte(s, '\n'); i >= 0 {
			s = s[i+1:]
		}
		if i := strings.LastIndex(s, "```"); i >= 0 {
			s = s[:i]
		}
		s = strings.TrimSpace(s)
	}

	start := strings.IndexAny(s, "{[")
	if start > 0 {
		s = s[start:]
	}
	if start >= 0 {
		open := s[0]
		close := byte('}')
		if open == '[' {
			close = ']'
		}
		if end := strings.LastIndexByte(s, close); end >= 0 {
			s = s[:end+1]
		}
	}

	var b strings.Builder
	inDouble := false
	inSingle := false
	escaped := false

	for i := 0; i < len(s); i++ {
		c := s[i]
		if inDouble {
			b.WriteByte(c)
			if escaped {
				escaped = false
			} else if c == '\\' {
				escaped = true
			} else if c == '"' {
				inDouble = false
			}
			continue
		}
		if inSingle {
			if c == '\'' {
				b.WriteByte('"')
				inSingle = false
			} else if c == '"' {
				b.WriteString("\\\"")
			} else {
				b.WriteByte(c)
			}
			continue
		}
		switch c {
		case '"':
			inDouble = true
			b.WriteByte(c)
		case '\'':
			inSingle = true
			b.WriteByte('"')
		case ',':
			j := i + 1
			for j < len(s) && (s[j] == ' ' || s[j] == '\n' || s[j] == '\r' || s[j] == '\t') {
				j++
			}
			if j < len(s) && (s[j] == '}' || s[j] == ']') {
				continue
			}
			b.WriteByte(c)
		default:
			b.WriteByte(c)
		}
	}

	return strings.TrimSpace(b.String())
}

func loadFields(schema interface{}) ([]FieldInfo, error) {
	root, ok := schema.(map[string]interface{})
	if !ok {
		return nil, errors.New("schema must be a JSON object")
	}

	properties, _ := root["properties"].(map[string]interface{})
	requiredSet := make(map[string]bool)
	if required, ok := root["required"].([]interface{}); ok {
		for _, item := range required {
			if name, ok := item.(string); ok {
				requiredSet[name] = true
			}
		}
	}

	fields := make([]FieldInfo, 0, len(properties))
	for name, rawInfo := range properties {
		info, ok := rawInfo.(map[string]interface{})
		if !ok {
			return nil, fmt.Errorf("schema property %q must be an object", name)
		}

		fieldType, _ := info["type"].(string)
		if fieldType == "" {
			fieldType = "string"
		}

		defaultValue, hasDefault := info["default"]
		required := requiredSet[name]
		if !required && !hasDefault {
			defaultValue = nil
			hasDefault = true
		}

		description, _ := info["description"].(string)
		fields = append(fields, FieldInfo{
			Name:        name,
			Type:        fieldType,
			Required:    required,
			HasDefault:  hasDefault,
			Default:     defaultValue,
			Description: description,
		})
	}

	// JSON object keys do not retain declaration order in Go maps. Sort for deterministic output.
	// Pydantic emits fields in schema declaration order.
	//
	// The decoder below also retains the schema's property order for output.
	return fields, nil
}

func schemaPropertyOrder(schemaText string) []string {
	var root map[string]json.RawMessage
	if json.Unmarshal([]byte(schemaText), &root) != nil {
		return nil
	}
	rawProperties, ok := root["properties"]
	if !ok {
		return nil
	}

	var properties map[string]json.RawMessage
	if json.Unmarshal(rawProperties, &properties) != nil {
		return nil
	}

	var order []string
	decoder := json.NewDecoder(bytes.NewReader(rawProperties))
	token, err := decoder.Token()
	if err != nil || token != json.Delim('{') {
		return nil
	}
	for decoder.More() {
		token, err = decoder.Token()
		if err != nil {
			return nil
		}
		name, ok := token.(string)
		if !ok {
			return nil
		}
		order = append(order, name)
		var raw json.RawMessage
		if err := decoder.Decode(&raw); err != nil {
			return nil
		}
	}
	return order
}

func coerce(value interface{}, fieldType string) (interface{}, error) {
	if value == nil {
		return nil, nil
	}

	switch fieldType {
	case "string":
		switch v := value.(type) {
		case string:
			return v, nil
		case json.Number:
			return v.String(), nil
		case bool:
			return strconv.FormatBool(v), nil
		default:
			return nil, fmt.Errorf("value is not a valid string")
		}

	case "integer":
		switch v := value.(type) {
		case json.Number:
			if i, err := v.Int64(); err == nil {
				return i, nil
			}
			f, err := v.Float64()
			if err == nil && math.Trunc(f) == f && f <= math.MaxInt64 && f >= math.MinInt64 {
				return int64(f), nil
			}
		case string:
			if i, err := strconv.ParseInt(strings.TrimSpace(v), 10, 64); err == nil {
				return i, nil
			}
			if f, err := strconv.ParseFloat(strings.TrimSpace(v), 64); err == nil && math.Trunc(f) == f {
				return int64(f), nil
			}
		case bool:
			if v {
				return int64(1), nil
			}
			return int64(0), nil
		case float64:
			if math.Trunc(v) == v {
				return int64(v), nil
			}
		case int:
			return int64(v), nil
		case int64:
			return v, nil
		}
		return nil, fmt.Errorf("value is not a valid integer")

	case "number":
		switch v := value.(type) {
		case json.Number:
			f, err := v.Float64()
			if err == nil {
				return f, nil
			}
		case string:
			f, err := strconv.ParseFloat(strings.TrimSpace(v), 64)
			if err == nil {
				return f, nil
			}
		case bool:
			if v {
				return float64(1), nil
			}
			return float64(0), nil
		case float64:
			return v, nil
		case int:
			return float64(v), nil
		case int64:
			return float64(v), nil
		}
		return nil, fmt.Errorf("value is not a valid number")

	case "boolean":
		switch v := value.(type) {
		case bool:
			return v, nil
		case string:
			switch strings.ToLower(strings.TrimSpace(v)) {
			case "true", "1", "yes", "y", "on", "t":
				return true, nil
			case "false", "0", "no", "n", "off", "f":
				return false, nil
			}
		case json.Number:
			if v.String() == "1" {
				return true, nil
			}
			if v.String() == "0" {
				return false, nil
			}
		case int:
			if v == 1 {
				return true, nil
			}
			if v == 0 {
				return false, nil
			}
		}
		return nil, fmt.Errorf("value is not a valid boolean")

	case "array":
		if _, ok := value.([]interface{}); ok {
			return value, nil
		}
		return nil, fmt.Errorf("value is not a valid list")

	case "object":
		if _, ok := value.(map[string]interface{}); ok {
			return value, nil
		}
		return nil, fmt.Errorf("value is not a valid dictionary")

	default:
		return value, nil
	}
}

func validate(rawInput string, fields []FieldInfo, order []string, strict bool) (OrderedObject, error) {
	value, err := decodeJSON(rawInput)
	if err != nil && !strict {
		value, err = decodeJSON(repairJSON(rawInput))
	}
	if err != nil {
		return OrderedObject{}, fmt.Errorf("invalid JSON: %v", err)
	}

	input, ok := value.(map[string]interface{})
	if !ok {
		return OrderedObject{}, errors.New("tool output must be a JSON object")
	}

	fieldByName := make(map[string]FieldInfo, len(fields))
	for _, field := range fields {
		fieldByName[field.Name] = field
	}

	result := make(map[string]interface{}, len(fields))
	for _, field := range fields {
		fieldValue, exists := input[field.Name]
		if !exists {
			if field.Required {
				return OrderedObject{}, fmt.Errorf("field required: %q", field.Name)
			}
			fieldValue = field.Default
		} else {
			converted, err := coerce(fieldValue, field.Type)
			if err != nil {
				return OrderedObject{}, fmt.Errorf("field %q: %v", field.Name, err)
			}
			fieldValue = converted
		}
		if fieldValue == nil && field.Required {
			return OrderedObject{}, fmt.Errorf("field %q cannot be null", field.Name)
		}
		result[field.Name] = fieldValue
	}

	outputOrder := make([]string, 0, len(fields))
	for _, name := range order {
		if _, ok := fieldByName[name]; ok {
			outputOrder = append(outputOrder, name)
		}
	}
	for _, field := range fields {
		found := false
		for _, name := range outputOrder {
			if name == field.Name {
				found = true
				break
			}
		}
		if !found {
			outputOrder = append(outputOrder, field.Name)
		}
	}

	return OrderedObject{Keys: outputOrder, Values: result}, nil
}

func printUsage() {
	fmt.Fprintln(os.Stderr, "usage: validate_tool_output.py [--schema SCHEMA] [--file] [--strict] json_input")
}

func main() {
	schemaPath := ""
	inputIsFile := false
	strict := false
	var positional []string

	args := os.Args[1:]
	for i := 0; i < len(args); i++ {
		arg := args[i]
		switch {
		case arg == "--schema" || arg == "-s":
			i++
			if i >= len(args) {
				printUsage()
				os.Exit(2)
			}
			schemaPath = args[i]
		case strings.HasPrefix(arg, "--schema="):
			schemaPath = strings.TrimPrefix(arg, "--schema=")
		case arg == "--file" || arg == "-f":
			inputIsFile = true
		case arg == "--strict":
			strict = true
		case arg == "--repair" || arg == "-r":
			// La reparación está activada por defecto y este argumento no la desactiva.
		case strings.HasPrefix(arg, "-"):
			fmt.Fprintf(os.Stderr, "unrecognized arguments: %s\n", arg)
			os.Exit(2)
		default:
			positional = append(positional, arg)
		}
	}

	if schemaPath == "" || len(positional) != 1 {
		printUsage()
		os.Exit(2)
	}

	schemaBytes, err := os.ReadFile(schemaPath)
	if err != nil {
		fmt.Fprintf(os.Stderr, "Error loading schema: %v\n", err)
		os.Exit(1)
	}

	schemaValue, err := decodeJSON(string(schemaBytes))
	if err != nil {
		fmt.Fprintf(os.Stderr, "Error loading schema: %v\n", err)
		os.Exit(1)
	}

	fields, err := loadFields(schemaValue)
	if err != nil {
		fmt.Fprintf(os.Stderr, "Error loading schema: %v\n", err)
		os.Exit(1)
	}
	order := schemaPropertyOrder(string(schemaBytes))

	rawInput := positional[0]
	if inputIsFile {
		inputBytes, readErr := os.ReadFile(rawInput)
		if readErr != nil {
			fmt.Fprintf(os.Stderr, "Error loading input: %v\n", readErr)
			os.Exit(1)
		}
		rawInput = string(inputBytes)
	}

	result, err := validate(rawInput, fields, order, strict)
	if err != nil {
		fmt.Fprintf(os.Stderr, "Validation error: %v\n", err)
		os.Exit(1)
	}

	output, err := json.MarshalIndent(result, "", "  ")
	if err != nil {
		fmt.Fprintf(os.Stderr, "Validation error: %v\n", err)
		os.Exit(1)
	}
	fmt.Println(string(output))

	_ = flag.ErrHelp
}
