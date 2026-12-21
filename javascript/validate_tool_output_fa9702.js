#!/usr/bin/env node
// abstraction-provenance: {"artifact_sha256": "dc9b65cea45a846778b37a1dc0e778d204a23e43aedb9fa1ace66c473e78a725", "source_sha256": "fa9702cab516ee001c6aed000a02fb03a668ab1c12ea14c1aa138a197804ee10", "target_language": "javascript"}
// validate_tool_output.py — portiert nach javascript
// Quelle: python, OpenClaw@gateway1:skills/json-utils/scripts/validate_tool_output.py
// auch in: OpenClaw@gateway2:skills/json-utils/scripts/validate_tool_output.py
// Erzeugt: 2026-12-21 durch ABSTRACTIONS_MANAGER.py

"use strict";

const fs = require("node:fs");

class JSONValidationError extends Error {
  constructor(message) {
    super(message);
    this.name = "JSONValidationError";
  }
}

function createDynamicModel(schema) {
  const properties =
    schema && schema.properties && typeof schema.properties === "object"
      ? schema.properties
      : {};
  const required = new Set(Array.isArray(schema?.required) ? schema.required : []);

  return class DynamicToolOutput {
    static properties = properties;
    static required = required;

    constructor(values) {
      this.values = values;
    }

    model_dump() {
      return this.values;
    }
  };
}

function extractJSONCandidate(input) {
  let text = String(input).replace(/^\uFEFF/, "").trim();

  const fence = text.match(/```(?:json)?\s*([\s\S]*?)```/i);
  if (fence) {
    text = fence[1].trim();
  }

  const start = text.search(/[\[{]/);
  if (start < 0) {
    return text;
  }

  let inString = false;
  let escaped = false;
  let end = -1;
  const stack = [];

  for (let i = start; i < text.length; i += 1) {
    const char = text[i];

    if (inString) {
      if (escaped) {
        escaped = false;
      } else if (char === "\\") {
        escaped = true;
      } else if (char === '"') {
        inString = false;
      }
      continue;
    }

    if (char === '"') {
      inString = true;
    } else if (char === "{" || char === "[") {
      stack.push(char);
    } else if (char === "}" || char === "]") {
      if (stack.length > 0) {
        stack.pop();
        if (stack.length === 0) {
          end = i + 1;
          break;
        }
      }
    }
  }

  if (end >= 0) {
    return text.slice(start, end);
  }

  return text.slice(start);
}

function repairJSON(text) {
  let result = text.trim();

  // Remove JavaScript-style comments outside of quoted strings.
  result = result.replace(
    /("(?:\\.|[^"\\])*"|'(?:\\.|[^'\\])*')|\/\/[^\n\r]*|\/\*[\s\S]*?\*\//g,
    (match, quoted) => quoted || ""
  );

  // Convert single-quoted strings to JSON double-quoted strings.
  result = result.replace(/'((?:\\.|[^'\\])*)'/g, (_match, contents) => {
    const escaped = contents
      .replace(/\\'/g, "'")
      .replace(/"/g, '\\"');
    return `"${escaped}"`;
  });

  // Quote unquoted object keys.
  result = result.replace(
    /([{,]\s*)([A-Za-z_$][\w$-]*)(\s*:)/g,
    '$1"$2"$3'
  );

  // Remove trailing commas.
  result = result.replace(/,\s*([}\]])/g, "$1");

  // Close common incomplete objects and arrays.
  let inString = false;
  let escaped = false;
  const stack = [];

  for (const char of result) {
    if (inString) {
      if (escaped) {
        escaped = false;
      } else if (char === "\\") {
        escaped = true;
      } else if (char === '"') {
        inString = false;
      }
      continue;
    }

    if (char === '"') {
      inString = true;
    } else if (char === "{" || char === "[") {
      stack.push(char);
    } else if (char === "}" || char === "]") {
      if (stack.length > 0) {
        stack.pop();
      }
    }
  }

  if (inString) {
    result += '"';
  }

  while (stack.length > 0) {
    const opener = stack.pop();
    result += opener === "{" ? "}" : "]";
  }

  return result;
}

function parseInput(rawInput, repair) {
  const text = String(rawInput);

  try {
    return JSON.parse(text);
  } catch (originalError) {
    if (!repair) {
      throw new JSONValidationError(originalError.message);
    }
  }

  const candidate = extractJSONCandidate(text);
  try {
    return JSON.parse(candidate);
  } catch {
    try {
      return JSON.parse(repairJSON(candidate));
    } catch (error) {
      throw new JSONValidationError(error.message);
    }
  }
}

function formatValidationError(fieldName, expected, value) {
  const actual =
    value === null
      ? "null"
      : Array.isArray(value)
        ? "array"
        : typeof value;
  return `1 validation error for DynamicToolOutput\n${fieldName}\n  Input should be a valid ${expected} [type=${expected === "integer" ? "int_parsing" : `${expected}_type`}, input_value=${JSON.stringify(value)}, input_type=${actual}]`;
}

function coerceValue(value, type, strict, fieldName) {
  if (type === "string") {
    if (typeof value === "string") return value;
    throw new JSONValidationError(formatValidationError(fieldName, "string", value));
  }

  if (type === "integer") {
    if (typeof value === "number" && Number.isInteger(value)) return value;
    if (!strict && typeof value === "string" && /^[-+]?\d+$/.test(value.trim())) {
      const parsed = Number(value);
      if (Number.isSafeInteger(parsed)) return parsed;
    }
    if (
      !strict &&
      typeof value === "number" &&
      Number.isFinite(value) &&
      Number.isInteger(value)
    ) {
      return value;
    }
    throw new JSONValidationError(formatValidationError(fieldName, "integer", value));
  }

  if (type === "number") {
    if (typeof value === "number" && Number.isFinite(value)) return value;
    if (
      !strict &&
      typeof value === "string" &&
      value.trim() !== "" &&
      Number.isFinite(Number(value))
    ) {
      return Number(value);
    }
    throw new JSONValidationError(formatValidationError(fieldName, "number", value));
  }

  if (type === "boolean") {
    if (typeof value === "boolean") return value;
    if (!strict) {
      if (value === 0 || value === 1) return Boolean(value);
      if (typeof value === "string") {
        const normalized = value.toLowerCase();
        if (["true", "yes", "on", "1"].includes(normalized)) return true;
        if (["false", "no", "off", "0"].includes(normalized)) return false;
      }
    }
    throw new JSONValidationError(formatValidationError(fieldName, "boolean", value));
  }

  if (type === "array") {
    if (Array.isArray(value)) return value;
    throw new JSONValidationError(formatValidationError(fieldName, "list", value));
  }

  if (type === "object") {
    if (value !== null && typeof value === "object" && !Array.isArray(value)) {
      return value;
    }
    throw new JSONValidationError(formatValidationError(fieldName, "dictionary", value));
  }

  return value;
}

function validateObject(value, modelClass, strict) {
  if (value === null || typeof value !== "object" || Array.isArray(value)) {
    throw new JSONValidationError(
      "1 validation error for DynamicToolOutput\n  Input should be a valid dictionary or object [type=model_type]"
    );
  }

  const result = {};

  for (const [fieldName, fieldInfoValue] of Object.entries(modelClass.properties)) {
    const fieldInfo =
      fieldInfoValue && typeof fieldInfoValue === "object" ? fieldInfoValue : {};
    const isRequired = modelClass.required.has(fieldName);
    const hasDefault = Object.prototype.hasOwnProperty.call(fieldInfo, "default");

    if (!Object.prototype.hasOwnProperty.call(value, fieldName)) {
      if (hasDefault) {
        result[fieldName] = fieldInfo.default;
      } else if (isRequired) {
        throw new JSONValidationError(
          `1 validation error for DynamicToolOutput\n${fieldName}\n  Field required [type=missing, input_value=${JSON.stringify(value)}, input_type=dict]`
        );
      } else {
        result[fieldName] = null;
      }
      continue;
    }

    const fieldValue = value[fieldName];
    if (fieldValue === null && !isRequired) {
      result[fieldName] = null;
      continue;
    }

    result[fieldName] = coerceValue(
      fieldValue,
      fieldInfo.type || "string",
      strict,
      fieldName
    );
  }

  return new modelClass(result);
}

function parseAndValidate(rawInput, modelClass, options = {}) {
  const parsed = parseInput(rawInput, options.repair !== false);
  return validateObject(parsed, modelClass, options.strict === true);
}

function parseArguments(argv) {
  const args = {
    jsonInput: null,
    schema: null,
    file: false,
    repair: true,
    strict: false,
  };

  const positional = [];
  for (let i = 0; i < argv.length; i += 1) {
    const arg = argv[i];

    if (arg === "--schema" || arg === "-s") {
      args.schema = argv[++i];
      if (args.schema === undefined) {
        throw new Error(`argument ${arg}: expected one argument`);
      }
    } else if (arg === "--file" || arg === "-f") {
      args.file = true;
    } else if (arg === "--repair" || arg === "-r") {
      args.repair = true;
    } else if (arg === "--strict") {
      args.strict = true;
    } else if (arg === "-h" || arg === "--help") {
      process.stdout.write(
        "usage: validate_tool_output.js [-h] --schema SCHEMA [--file] [--repair] [--strict] json_input\n\nValidate tool output against schema\n\npositional arguments:\n  json_input           JSON string or file path\n\noptions:\n  -h, --help           show this help message and exit\n  --schema SCHEMA, -s SCHEMA\n                       JSON schema file\n  --file, -f           Input is a file\n  --repair, -r\n  --strict             Strict validation\n"
      );
      process.exit(0);
    } else if (arg.startsWith("-")) {
      throw new Error(`unrecognized arguments: ${arg}`);
    } else {
      positional.push(arg);
    }
  }

  if (positional.length !== 1) {
    throw new Error(
      positional.length === 0
        ? "the following arguments are required: json_input"
        : `unrecognized arguments: ${positional.slice(1).join(" ")}`
    );
  }
  if (!args.schema) {
    throw new Error("the following arguments are required: --schema/-s");
  }

  args.jsonInput = positional[0];
  return args;
}

function main() {
  let args;
  try {
    args = parseArguments(process.argv.slice(2));
  } catch (error) {
    console.error(`usage: validate_tool_output.js [-h] --schema SCHEMA [--file] [--repair] [--strict] json_input\nvalidate_tool_output.js: error: ${error.message}`);
    process.exit(2);
  }

  let schema;
  try {
    schema = JSON.parse(fs.readFileSync(args.schema, "utf8"));
  } catch (error) {
    console.error(`Error loading schema: ${error.message}`);
    process.exit(1);
  }

  let rawInput;
  try {
    rawInput = args.file
      ? fs.readFileSync(args.jsonInput, "utf8")
      : args.jsonInput;
  } catch (error) {
    console.error(`Error loading input: ${error.message}`);
    process.exit(1);
  }

  try {
    const modelClass = createDynamicModel(schema);
    const result = parseAndValidate(rawInput, modelClass, {
      repair: args.repair,
      strict: args.strict,
    });
    console.log(JSON.stringify(result.model_dump(), null, 2));
  } catch (error) {
    if (error instanceof JSONValidationError) {
      console.error(`Validation error: ${error.message}`);
      process.exit(1);
    }
    throw error;
  }
}

if (require.main === module) {
  main();
}
