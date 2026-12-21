<?php
// abstraction-provenance: {"artifact_sha256": "e9687072b89078855000c8404ec296d7f7b646d0cfae51c7a82130259860d9e7", "source_sha256": "fa9702cab516ee001c6aed000a02fb03a668ab1c12ea14c1aa138a197804ee10", "target_language": "php"}
// validate_tool_output.py — portiert nach php
// Quelle: python, OpenClaw@gateway1:skills/json-utils/scripts/validate_tool_output.py
// auch in: OpenClaw@gateway2:skills/json-utils/scripts/validate_tool_output.py
// Erzeugt: 2026-12-21 durch ABSTRACTIONS_MANAGER.py
/**
 * Validates tool outputs against a JSON schema.
 * For OpenClaw tool-call validation.
 */

class JSONValidationError extends RuntimeException
{
}

function readJsonDocument(string $input, bool $repair): mixed
{
    try {
        return json_decode($input, false, 512, JSON_THROW_ON_ERROR);
    } catch (JsonException $originalError) {
        if (!$repair) {
            throw new JSONValidationError($originalError->getMessage());
        }
    }

    $candidate = trim($input);
    $candidate = preg_replace('/^```(?:json)?\s*/i', '', $candidate);
    $candidate = preg_replace('/\s*```$/', '', $candidate);
    $candidate = preg_replace('/,\s*([}\]])/', '$1', $candidate);

    try {
        return json_decode($candidate, false, 512, JSON_THROW_ON_ERROR);
    } catch (JsonException $error) {
        $startObject = strpos($candidate, '{');
        $startArray = strpos($candidate, '[');

        if ($startObject === false) {
            $start = $startArray;
        } elseif ($startArray === false) {
            $start = $startObject;
        } else {
            $start = min($startObject, $startArray);
        }

        if ($start !== false) {
            $endObject = strrpos($candidate, '}');
            $endArray = strrpos($candidate, ']');
            $end = max($endObject === false ? -1 : $endObject, $endArray === false ? -1 : $endArray);

            if ($end >= $start) {
                $candidate = substr($candidate, $start, $end - $start + 1);
                $candidate = preg_replace('/,\s*([}\]])/', '$1', $candidate);

                try {
                    return json_decode($candidate, false, 512, JSON_THROW_ON_ERROR);
                } catch (JsonException $finalError) {
                    throw new JSONValidationError($finalError->getMessage());
                }
            }
        }

        throw new JSONValidationError($error->getMessage());
    }
}

function coerceValue(mixed $value, string $type, bool $strict, string $fieldName): mixed
{
    if ($value === null) {
        throw new JSONValidationError("Field '{$fieldName}' cannot be null");
    }

    if ($strict) {
        $valid = match ($type) {
            'string' => is_string($value),
            'integer' => is_int($value),
            'number' => is_int($value) || is_float($value),
            'boolean' => is_bool($value),
            'array' => is_array($value),
            'object' => $value instanceof stdClass,
            default => true,
        };

        if (!$valid) {
            throw new JSONValidationError("Field '{$fieldName}' has an invalid type");
        }

        return $value;
    }

    try {
        return match ($type) {
            'string' => is_string($value) ? $value : (is_scalar($value) ? (string) $value : throw new UnexpectedValueException()),
            'integer' => is_int($value) ? $value : (is_numeric($value) && (string) (int) $value === (string) $value ? (int) $value : throw new UnexpectedValueException()),
            'number' => is_numeric($value) ? (float) $value : throw new UnexpectedValueException(),
            'boolean' => match (true) {
                is_bool($value) => $value,
                $value === 0, $value === '0', $value === 'false', $value === 'False' => false,
                $value === 1, $value === '1', $value === 'true', $value === 'True' => true,
                default => throw new UnexpectedValueException(),
            },
            'array' => is_array($value) ? $value : throw new UnexpectedValueException(),
            'object' => $value instanceof stdClass ? $value : throw new UnexpectedValueException(),
            default => $value,
        };
    } catch (Throwable) {
        throw new JSONValidationError("Field '{$fieldName}' has an invalid type");
    }
}

function parseAndValidate(string $rawInput, array $schema, bool $repair, bool $strict): stdClass
{
    $input = readJsonDocument($rawInput, $repair);

    if (!$input instanceof stdClass) {
        throw new JSONValidationError('Tool output must be a JSON object');
    }

    $properties = $schema['properties'] ?? [];
    $required = $schema['required'] ?? [];
    $result = new stdClass();

    foreach ($properties as $fieldName => $fieldInfo) {
        $fieldName = (string) $fieldName;
        $fieldInfo = is_array($fieldInfo) ? $fieldInfo : [];

        if (property_exists($input, $fieldName)) {
            $value = $input->{$fieldName};

            if ($value === null && !in_array($fieldName, $required, true)) {
                $result->{$fieldName} = null;
                continue;
            }

            $type = $fieldInfo['type'] ?? 'string';
            $result->{$fieldName} = coerceValue($value, $type, $strict, $fieldName);
        } elseif (in_array($fieldName, $required, true)) {
            throw new JSONValidationError("Field '{$fieldName}' is required");
        } else {
            $result->{$fieldName} = $fieldInfo['default'] ?? null;
        }
    }

    return $result;
}

function fail(string $message, int $status = 1): never
{
    fwrite(STDERR, $message . PHP_EOL);
    exit($status);
}

function parseArguments(array $argv): array
{
    $schemaPath = null;
    $inputIsFile = false;
    $strict = false;
    $positionals = [];

    for ($i = 1, $count = count($argv); $i < $count; $i++) {
        $argument = $argv[$i];

        if ($argument === '--schema' || $argument === '-s') {
            if (!isset($argv[$i + 1])) {
                fail("option '{$argument}' requires an argument", 2);
            }
            $schemaPath = $argv[++$i];
        } elseif (str_starts_with($argument, '--schema=')) {
            $schemaPath = substr($argument, strlen('--schema='));
        } elseif ($argument === '--file' || $argument === '-f') {
            $inputIsFile = true;
        } elseif ($argument === '--repair' || $argument === '-r') {
            // Repair is enabled by default, matching the original command.
        } elseif ($argument === '--strict') {
            $strict = true;
        } elseif ($argument === '--help' || $argument === '-h') {
            echo "Usage: php validate_tool_output.php json_input --schema SCHEMA [--file] [--repair] [--strict]" . PHP_EOL;
            exit(0);
        } elseif (str_starts_with($argument, '-')) {
            fail("unrecognized argument: {$argument}", 2);
        } else {
            $positionals[] = $argument;
        }
    }

    if ($schemaPath === null) {
        fail("the following arguments are required: --schema", 2);
    }

    if (count($positionals) !== 1) {
        fail('expected exactly one json_input argument', 2);
    }

    return [$positionals[0], $schemaPath, $inputIsFile, $strict];
}

[$jsonInput, $schemaPath, $inputIsFile, $strict] = parseArguments($argv);

try {
    $schemaContents = file_get_contents($schemaPath);
    if ($schemaContents === false) {
        throw new RuntimeException("Unable to read file: {$schemaPath}");
    }
    $schema = json_decode($schemaContents, true, 512, JSON_THROW_ON_ERROR);
    if (!is_array($schema)) {
        throw new RuntimeException('Schema must be a JSON object');
    }
} catch (Throwable $error) {
    fail('Error loading schema: ' . $error->getMessage());
}

try {
    if ($inputIsFile) {
        $rawInput = file_get_contents($jsonInput);
        if ($rawInput === false) {
            throw new RuntimeException("Unable to read file: {$jsonInput}");
        }
    } else {
        $rawInput = $jsonInput;
    }
} catch (Throwable $error) {
    fail('Error loading input: ' . $error->getMessage());
}

try {
    $result = parseAndValidate($rawInput, $schema, true, $strict);
    $output = json_encode($result, JSON_PRETTY_PRINT | JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES | JSON_THROW_ON_ERROR);
    $output = preg_replace_callback('/^( +)/m', static fn(array $match): string => str_repeat(' ', intdiv(strlen($match[1]), 2)), $output);
    echo $output . PHP_EOL;
} catch (JSONValidationError $error) {
    fail('Validation error: ' . $error->getMessage());
} catch (JsonException $error) {
    fail('Validation error: ' . $error->getMessage());
}
