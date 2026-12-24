<?php
// abstraction-provenance: {"artifact_sha256": "cf81ce101e2f4e9307127aa3fc8fcf34a83c9e847206d1c199d0cbc74d12df82", "source_sha256": "32c553ff84db01353f38346d4062c20eca53266e73641dd91fab7299527d9d37", "target_language": "php"}
// eval-review.html — portiert nach php
// Quelle: html, Projects@python-hardener:python-hardener/eval-review.html
// Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py
declare(strict_types=1);

if ($argc < 2 || trim($argv[1]) === '') {
    fwrite(STDERR, "Usage: php generate-review.php <output-file>\n");
    exit(2);
}

$sourcePath = __DIR__ . DIRECTORY_SEPARATOR . 'eval-review.html';
$outputPath = $argv[1];

if (!is_file($sourcePath) || !is_readable($sourcePath)) {
    fwrite(STDERR, "Cannot read source document: {$sourcePath}\n");
    exit(1);
}

$sourceDocument = new DOMDocument('1.0', 'UTF-8');
$sourceDocument->preserveWhiteSpace = true;
$sourceDocument->formatOutput = false;

$previousErrorMode = libxml_use_internal_errors(true);

try {
    $loaded = $sourceDocument->loadHTMLFile(
        $sourcePath,
        LIBXML_NONET | LIBXML_COMPACT
    );
} finally {
    libxml_clear_errors();
    libxml_use_internal_errors($previousErrorMode);
}

if (!$loaded || !$sourceDocument->documentElement || strtolower($sourceDocument->documentElement->tagName) !== 'html') {
    fwrite(STDERR, "The source file is not a valid HTML document.\n");
    exit(1);
}

$implementation = new DOMImplementation();
$doctype = $implementation->createDocumentType('html');

$document = $implementation->createDocument(null, '', $doctype);
$document->encoding = 'UTF-8';
$document->preserveWhiteSpace = true;
$document->formatOutput = false;

$html = $document->importNode($sourceDocument->documentElement, true);
$document->appendChild($html);

$output = $document->saveHTML();

if ($output === false) {
    fwrite(STDERR, "Could not serialize the HTML document.\n");
    exit(1);
}

$outputDirectory = dirname($outputPath);
if (!is_dir($outputDirectory) || !is_writable($outputDirectory)) {
    fwrite(STDERR, "The output directory does not exist or is not writable: {$outputDirectory}\n");
    exit(1);
}

if (file_put_contents($outputPath, $output, LOCK_EX) === false) {
    fwrite(STDERR, "Could not write output file: {$outputPath}\n");
    exit(1);
}
