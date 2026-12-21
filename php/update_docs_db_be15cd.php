<?php
// abstraction-provenance: {"artifact_sha256": "4a494b24bb787333ac1e0b739c0817058c878622ab1397b9fd786b580c071d28", "source_sha256": "be15cd76b4061ca27fcb2bd887b2f5b61a487b9a9289549a5015cc720adf6e9e", "target_language": "php"}
// update_docs_db.py — portiert nach php
// Quelle: python, OpenClaw@gateway2:scripts/update_docs_db.py
// Erzeugt: 2026-12-21 durch ABSTRACTIONS_MANAGER.py
const WORKSPACE = '/workspace';
const DB_PATH = '/workspace/db/docs.db';

function iter_docs(): Generator
{
    $workspace = rtrim(WORKSPACE, '/');
    $directory = new RecursiveDirectoryIterator(
        $workspace,
        FilesystemIterator::SKIP_DOTS
    );

    $filter = new RecursiveCallbackFilterIterator(
        $directory,
        static function (SplFileInfo $current): bool {
            $relative = substr($current->getPathname(), strlen(rtrim(WORKSPACE, '/')) + 1);
            $parts = explode(DIRECTORY_SEPARATOR, $relative);

            foreach ($parts as $part) {
                if (in_array($part, ['node_modules', '.git', 'backups'], true)) {
                    return false;
                }
            }

            if ($current->isDir() && $current->isLink()) {
                return false;
            }

            return true;
        }
    );

    $iterator = new RecursiveIteratorIterator($filter, RecursiveIteratorIterator::LEAVES_ONLY);

    foreach ($iterator as $file) {
        if (!$file->isFile() || $file->isLink()) {
            continue;
        }

        if (str_ends_with($file->getFilename(), '.md')) {
            yield $file->getPathname();
        }
    }
}

function file_hash(string $path): string
{
    $handle = @fopen($path, 'rb');
    if ($handle === false) {
        throw new RuntimeException("Unable to open file: {$path}");
    }

    $digest = hash_init('md5');

    try {
        while (!feof($handle)) {
            $chunk = fread($handle, 8192);
            if ($chunk === false) {
                throw new RuntimeException("Unable to read file: {$path}");
            }
            if ($chunk !== '') {
                hash_update($digest, $chunk);
            }
        }
    } finally {
        fclose($handle);
    }

    return hash_final($digest);
}

function word_count(string $path): int
{
    try {
        $content = @file_get_contents($path);
        if ($content === false) {
            return 0;
        }

        $text = @iconv('UTF-8', 'UTF-8//IGNORE', $content);
        if ($text === false) {
            return 0;
        }

        preg_match_all(
            '/[^\x{0009}-\x{000D}\x{001C}-\x{0020}\x{0085}\x{00A0}\x{1680}\x{2000}-\x{200A}\x{2028}\x{2029}\x{202F}\x{205F}\x{3000}]+/u',
            $text,
            $matches
        );

        return count($matches[0]);
    } catch (Throwable $e) {
        return 0;
    }
}

function build_rows(): array
{
    $indexed = microtime(true);
    $rows = [];

    foreach (iter_docs() as $mdFile) {
        $rows[] = [
            'path' => substr($mdFile, strlen(rtrim(WORKSPACE, '/')) + 1),
            'content_hash' => file_hash($mdFile),
            'last_indexed' => $indexed,
            'word_count' => word_count($mdFile),
        ];
    }

    return $rows;
}

function ensure_schema(PDO $conn): void
{
    $conn->exec(
        'CREATE TABLE IF NOT EXISTS documents (
            path TEXT PRIMARY KEY,
            content_hash TEXT,
            last_indexed REAL,
            word_count INTEGER
        )'
    );

    $conn->exec(
        'CREATE TABLE IF NOT EXISTS tags (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            path TEXT,
            tag TEXT
        )'
    );
}

function update_database(array $rows): void
{
    $conn = new PDO('sqlite:' . DB_PATH);
    $conn->setAttribute(PDO::ATTR_ERRMODE, PDO::ERRMODE_EXCEPTION);

    try {
        ensure_schema($conn);
        $conn->beginTransaction();
        $conn->exec('DELETE FROM documents');

        $statement = $conn->prepare(
            'INSERT INTO documents (path, content_hash, last_indexed, word_count) VALUES (?, ?, ?, ?)'
        );

        foreach ($rows as $row) {
            $statement->execute([
                $row['path'],
                $row['content_hash'],
                $row['last_indexed'],
                $row['word_count'],
            ]);
        }

        $conn->commit();
    } catch (Throwable $e) {
        if ($conn->inTransaction()) {
            $conn->rollBack();
        }
        throw $e;
    } finally {
        $conn = null;
    }
}

function write_csv_row($handle, array $fields): void
{
    $values = [];

    foreach ($fields as $field) {
        if ($field === null) {
            $value = '';
        } elseif (is_bool($field)) {
            $value = $field ? '1' : '0';
        } else {
            $value = (string) $field;
        }

        if (strpbrk($value, ",\"\r\n") !== false) {
            $value = '"' . str_replace('"', '""', $value) . '"';
        }

        $values[] = $value;
    }

    fwrite($handle, implode(',', $values) . "\r\n");
}

function export_table(string $table): void
{
    $conn = new PDO('sqlite:' . DB_PATH);
    $conn->setAttribute(PDO::ATTR_ERRMODE, PDO::ERRMODE_EXCEPTION);

    try {
        $rows = $conn->query("SELECT * FROM {$table}")->fetchAll(PDO::FETCH_ASSOC);
        $jsonPath = WORKSPACE . "/db_{$table}.json";
        $csvPath = WORKSPACE . "/db_{$table}.csv";

        $json = json_encode($rows, JSON_PRETTY_PRINT | JSON_UNESCAPED_SLASHES);
        if ($json === false) {
            throw new RuntimeException('Unable to encode table as JSON');
        }

        if (file_put_contents($jsonPath, $json) === false) {
            throw new RuntimeException("Unable to write file: {$jsonPath}");
        }

        $handle = fopen($csvPath, 'w');
        if ($handle === false) {
            throw new RuntimeException("Unable to open file: {$csvPath}");
        }

        try {
            if ($rows !== []) {
                $keys = array_keys($rows[0]);
                write_csv_row($handle, $keys);

                foreach ($rows as $row) {
                    $values = [];
                    foreach ($keys as $key) {
                        $values[] = $row[$key];
                    }
                    write_csv_row($handle, $values);
                }
            } else {
                write_csv_row($handle, []);
            }
        } finally {
            fclose($handle);
        }
    } finally {
        $conn = null;
    }
}

function main(): void
{
    echo str_repeat('=', 60) . "\n";
    echo "DOCS.DB UPDATER\n";
    echo str_repeat('=', 60) . "\n";

    $rows = build_rows();
    echo 'Gefunden: ' . count($rows) . " Dokumente\n";

    update_database($rows);
    echo '✅ ' . count($rows) . " Dokumente in docs.db aktualisiert\n";

    export_table('documents');
    export_table('tags');
    echo "✅ Exporte aktualisiert\n";

    echo "\n" . str_repeat('=', 60) . "\n";
    echo "DOCS.DB AKTUALISIERT\n";
    echo str_repeat('=', 60) . "\n";
}

main();
