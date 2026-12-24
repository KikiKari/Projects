<?php
// abstraction-provenance: {"artifact_sha256": "80f3f1d6c9214f460764a4f076bf18c84504c07b8ffe46cc74b4adbdd2be8a09", "source_sha256": "58a64ee7578033eb123e1e7e23612089630a0f786003006c76e9030db1751ffe", "target_language": "php"}
// index-erFv57XC.css — portiert nach php
// Quelle: css, Projects@Weather-Check:Weather-Check/assets/index-erFv57XC.css
// Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py
function skipWhitespaceAndComments(string $css, int &$position): void
{
    $length = strlen($css);

    while ($position < $length) {
        if (ctype_space($css[$position])) {
            $position++;
            continue;
        }

        if (
            $css[$position] === '/'
            && $position + 1 < $length
            && $css[$position + 1] === '*'
        ) {
            $end = strpos($css, '*/', $position + 2);
            if ($end === false) {
                throw new RuntimeException('Nicht abgeschlossener CSS-Kommentar.');
            }
            $position = $end + 2;
            continue;
        }

        break;
    }
}

function findCssDelimiter(string $css, int $position): array
{
    $length = strlen($css);
    $parentheses = 0;
    $brackets = 0;
    $quote = null;

    for ($i = $position; $i < $length; $i++) {
        $character = $css[$i];

        if ($quote !== null) {
            if ($character === '\\') {
                $i++;
                continue;
            }
            if ($character === $quote) {
                $quote = null;
            }
            continue;
        }

        if ($character === '"' || $character === "'") {
            $quote = $character;
            continue;
        }

        if (
            $character === '/'
            && $i + 1 < $length
            && $css[$i + 1] === '*'
        ) {
            $end = strpos($css, '*/', $i + 2);
            if ($end === false) {
                throw new RuntimeException('Nicht abgeschlossener CSS-Kommentar.');
            }
            $i = $end + 1;
            continue;
        }

        if ($character === '(') {
            $parentheses++;
        } elseif ($character === ')') {
            $parentheses--;
        } elseif ($character === '[') {
            $brackets++;
        } elseif ($character === ']') {
            $brackets--;
        } elseif ($parentheses === 0 && $brackets === 0) {
            if ($character === ';' || $character === '{' || $character === '}') {
                return [$i, $character];
            }
        }
    }

    return [$length, null];
}

function parseCssNodes(string $css, int &$position, bool $insideBlock = false): array
{
    $nodes = [];
    $length = strlen($css);

    while ($position < $length) {
        skipWhitespaceAndComments($css, $position);

        if ($position >= $length) {
            break;
        }

        if ($css[$position] === '}') {
            if (!$insideBlock) {
                throw new RuntimeException('Unerwartete schliessende CSS-Klammer.');
            }
            $position++;
            return $nodes;
        }

        [$delimiterPosition, $delimiter] = findCssDelimiter($css, $position);
        $prelude = trim(substr($css, $position, $delimiterPosition - $position));
        $position = $delimiterPosition;

        if ($delimiter === '{') {
            if ($prelude === '') {
                throw new RuntimeException('CSS-Block ohne Selektor oder At-Regel.');
            }

            $position++;
            $nodes[] = [
                'type' => 'block',
                'prelude' => $prelude,
                'children' => parseCssNodes($css, $position, true),
            ];
            continue;
        }

        if ($delimiter === ';') {
            if ($prelude !== '') {
                $nodes[] = ['type' => 'statement', 'value' => $prelude];
            }
            $position++;
            continue;
        }

        if ($delimiter === '}') {
            if ($prelude !== '') {
                $nodes[] = ['type' => 'statement', 'value' => $prelude];
            }
            continue;
        }

        if ($prelude !== '') {
            $nodes[] = ['type' => 'statement', 'value' => $prelude];
        }

        break;
    }

    if ($insideBlock) {
        throw new RuntimeException('Nicht abgeschlossener CSS-Block.');
    }

    return $nodes;
}

function renderCssNodes(array $nodes): string
{
    $output = '';

    foreach ($nodes as $node) {
        if ($node['type'] === 'statement') {
            $output .= $node['value'] . ';';
            continue;
        }

        $output .= $node['prelude']
            . '{'
            . renderCssNodes($node['children'])
            . '}';
    }

    return $output;
}

if ($argc < 2 || $argc > 3) {
    fwrite(STDERR, "Aufruf: php generator.php AUSGABEDATEI [QUELLDATEI]\n");
    exit(2);
}

$outputPath = $argv[1];
$inputPath = $argv[2] ?? (__DIR__ . '/index-erFv57XC.css');

$css = file_get_contents($inputPath);
if ($css === false) {
    fwrite(STDERR, "CSS-Quelldatei kann nicht gelesen werden: {$inputPath}\n");
    exit(1);
}

try {
    $position = 0;
    $stylesheet = parseCssNodes($css, $position);

    if (trim(substr($css, $position)) !== '') {
        throw new RuntimeException('CSS-Dokument konnte nicht vollstaendig verarbeitet werden.');
    }

    $generatedCss = renderCssNodes($stylesheet);
} catch (RuntimeException $error) {
    fwrite(STDERR, $error->getMessage() . "\n");
    exit(1);
}

if (file_put_contents($outputPath, $generatedCss) === false) {
    fwrite(STDERR, "CSS-Ausgabedatei kann nicht geschrieben werden: {$outputPath}\n");
    exit(1);
}
