<?php
// abstraction-provenance: {"artifact_sha256": "f68cea810ba1eaa78fd9869d42eb2c43a40c8c4d7d186840f7a2e11373edd67f", "source_sha256": "608898d3550bce910de6fb0858418c63a5929290a52ba93e7f19f6be370b8c25", "target_language": "php"}
// tree_indexer.py — portiert nach php
// Quelle: python, OpenClaw@gateway1:scripts/tree_indexer.py
// auch in: OpenClaw@gateway2:scripts/tree_indexer.py
// Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py
/**
 * Tree Indexer - Scannt Verzeichnisbäume und speichert in tree.db
 */

class TreeIndexer
{
    private const WORKSPACE = '/home/openclaw/.openclaw/workspace';
    private ?PDO $conn = null;

    private function getDbPath(): string
    {
        return self::WORKSPACE . '/db/tree.db';
    }

    public function connect(): PDO
    {
        if ($this->conn === null) {
            $this->conn = new PDO('sqlite:' . $this->getDbPath());
            $this->conn->setAttribute(PDO::ATTR_ERRMODE, PDO::ERRMODE_EXCEPTION);
            $this->conn->setAttribute(PDO::ATTR_DEFAULT_FETCH_MODE, PDO::FETCH_ASSOC);
        }

        return $this->conn;
    }

    public function run_tree($root_path, $max_depth): ?string
    {
        /** Führt tree -a -L {depth} aus und parst Ausgabe */
        $process = null;
        $pipes = [];

        try {
            $command = ['tree', '-a', '-L', (string)$max_depth, (string)$root_path];
            $process = proc_open(
                $command,
                [
                    0 => ['pipe', 'r'],
                    1 => ['pipe', 'w'],
                    2 => ['pipe', 'w'],
                ],
                $pipes
            );

            if (!is_resource($process)) {
                throw new RuntimeException('Prozess konnte nicht gestartet werden');
            }

            fclose($pipes[0]);
            stream_set_blocking($pipes[1], false);
            stream_set_blocking($pipes[2], false);

            $stdout = '';
            $stderr = '';
            $deadline = microtime(true) + 30;
            $timedOut = false;

            while (true) {
                $stdout .= stream_get_contents($pipes[1]);
                $stderr .= stream_get_contents($pipes[2]);

                $status = proc_get_status($process);
                if (!$status['running']) {
                    break;
                }

                if (microtime(true) >= $deadline) {
                    $timedOut = true;
                    proc_terminate($process);
                    break;
                }

                usleep(10000);
            }

            $stdout .= stream_get_contents($pipes[1]);
            $stderr .= stream_get_contents($pipes[2]);
            fclose($pipes[1]);
            fclose($pipes[2]);

            if ($timedOut) {
                proc_close($process);
                throw new RuntimeException('Zeitüberschreitung nach 30 Sekunden');
            }

            proc_close($process);
            return $stdout;
        } catch (Throwable $e) {
            if (is_resource($process)) {
                foreach ($pipes as $pipe) {
                    if (is_resource($pipe)) {
                        fclose($pipe);
                    }
                }
                proc_close($process);
            }

            echo "❌ Fehler bei tree {$root_path}: {$e->getMessage()}\n";
            return null;
        }
    }

    public function parse_tree_output($tree_output, $root_path): array
    {
        /** Parst tree-Ausgabe und extrahiert Einträge */
        $entries = [];
        $lines = explode("\n", trim($tree_output));
        $pattern = '/^[│ ]*[├└]── (.+)$/u';

        foreach ($lines as $line) {
            if (preg_match($pattern, $line, $match)) {
                $name = trim($match[1]);
                $depth = substr_count($line, '│') + substr_count($line, '    ');

                if (substr($name, -1) === '/') {
                    $entryType = 'directory';
                    $name = substr($name, 0, -1);
                } elseif (strpos($name, ' -> ') !== false) {
                    $entryType = 'symlink';
                    $name = explode(' -> ', $name, 2)[0];
                } else {
                    $entryType = 'file';
                }

                $entries[] = [
                    'name' => $name,
                    'type' => $entryType,
                    'depth' => $depth,
                    'line' => $line,
                ];
            }
        }

        return $entries;
    }

    public function save_to_db($root_path, $max_depth, array $entries)
    {
        /** Speichert Einträge in tree.db */
        $conn = $this->connect();
        $cursor = $conn->prepare(
            'INSERT INTO tree_scans
            (root_path, max_depth, total_files, total_dirs, total_symlinks)
            VALUES (?, ?, ?, ?, ?)'
        );

        $totalFiles = 0;
        $totalDirs = 0;
        $totalSymlinks = 0;

        foreach ($entries as $entry) {
            if ($entry['type'] === 'file') {
                $totalFiles++;
            } elseif ($entry['type'] === 'directory') {
                $totalDirs++;
            } elseif ($entry['type'] === 'symlink') {
                $totalSymlinks++;
            }
        }

        $conn->beginTransaction();
        try {
            $cursor->execute([
                (string)$root_path,
                $max_depth,
                $totalFiles,
                $totalDirs,
                $totalSymlinks,
            ]);
            $scanId = $conn->lastInsertId();

            $entryCursor = $conn->prepare(
                'INSERT INTO tree_entries
                (root_path, relative_path, name, type, depth, parent_path, size)
                VALUES (?, ?, ?, ?, ?, ?, 0)'
            );

            foreach ($entries as $entry) {
                $entryCursor->execute([
                    (string)$root_path,
                    $entry['name'],
                    $entry['name'],
                    $entry['type'],
                    $entry['depth'],
                    (string)$root_path,
                ]);
            }

            $conn->commit();
        } catch (Throwable $e) {
            $conn->rollBack();
            throw $e;
        }

        echo '✅ ' . count($entries) . " Einträge gespeichert für {$root_path}\n";
        return $scanId;
    }

    public function index_directory($root_path, $max_depth)
    {
        /** Komplette Indexierung eines Verzeichnisses */
        echo "\n--- Indexiere: {$root_path} (Depth: {$max_depth}) ---\n";
        $treeOutput = $this->run_tree($root_path, $max_depth);

        if ($treeOutput) {
            $entries = $this->parse_tree_output($treeOutput, $root_path);
            if ($entries) {
                return $this->save_to_db($root_path, $max_depth, $entries);
            }
        }

        return null;
    }

    private function csvLine(array $fields): string
    {
        $escaped = [];

        foreach ($fields as $field) {
            $value = $field === null ? '' : (string)$field;
            if (strpbrk($value, ",\"\r\n") !== false) {
                $value = '"' . str_replace('"', '""', $value) . '"';
            }
            $escaped[] = $value;
        }

        return implode(',', $escaped) . "\r\n";
    }

    private function getColumnNames(PDOStatement $cursor): array
    {
        $columns = [];
        for ($i = 0; $i < $cursor->columnCount(); $i++) {
            $meta = $cursor->getColumnMeta($i);
            $columns[] = $meta['name'];
        }
        return $columns;
    }

    private function writeCsv(string $path, array $columns, array $rows): void
    {
        $file = fopen($path, 'w');
        if ($file === false) {
            throw new RuntimeException("CSV-Datei konnte nicht geöffnet werden: {$path}");
        }

        fwrite($file, $this->csvLine($columns));
        foreach ($rows as $row) {
            fwrite($file, $this->csvLine(array_values($row)));
        }

        fclose($file);
    }

    public function export_csv()
    {
        /** Exportiert alle Tree-Einträge als CSV */
        $conn = $this->connect();
        $cursor = $conn->query('SELECT * FROM tree_entries ORDER BY root_path, depth, name');
        $columns = $this->getColumnNames($cursor);
        $rows = $cursor->fetchAll(PDO::FETCH_NUM);

        if (!$rows) {
            echo "⚠️ Keine Tree-Daten vorhanden\n";
            return null;
        }

        $csvPath = self::WORKSPACE . '/export_tree_all.csv';
        $this->writeCsv($csvPath, $columns, $rows);

        echo '✅ Tree CSV exportiert: ' . $csvPath . ' (' . count($rows) . " Einträge)\n";
        return $csvPath;
    }

    public function export_by_root(): array
    {
        /** Exportiert getrennt nach root_path */
        $conn = $this->connect();
        $cursor = $conn->query('SELECT DISTINCT root_path FROM tree_entries');
        $roots = $cursor->fetchAll(PDO::FETCH_COLUMN);

        $exports = [];
        foreach ($roots as $rootPath) {
            $safeName = str_replace('.', '', str_replace('/', '_', (string)$rootPath));
            $csvPath = self::WORKSPACE . '/export_tree' . $safeName . '.csv';

            $cursor = $conn->prepare(
                'SELECT * FROM tree_entries WHERE root_path = ? ORDER BY depth, name'
            );
            $cursor->execute([$rootPath]);
            $columns = $this->getColumnNames($cursor);
            $rows = $cursor->fetchAll(PDO::FETCH_NUM);

            $this->writeCsv($csvPath, $columns, $rows);

            $exports[] = [$rootPath, $csvPath, count($rows)];
            echo "✅ Export {$rootPath}: {$csvPath} (" . count($rows) . " Einträge)\n";
        }

        return $exports;
    }
}

function main(): void
{
    echo str_repeat('=', 60) . "\n";
    echo "TREE INDEXER\n";
    echo str_repeat('=', 60) . "\n";

    $indexer = new TreeIndexer();

    // 1. /home/openclaw/ mit depth 3
    $indexer->index_directory('/home/openclaw/', 3);

    // 2. Workspace mit depth 6
    $indexer->index_directory('/home/openclaw/.openclaw/workspace/', 6);

    // Exporte erstellen
    echo "\n--- Exporte ---\n";
    $indexer->export_csv();
    $indexer->export_by_root();

    echo "\n" . str_repeat('=', 60) . "\n";
    echo "TREE INDEXIERUNG ABGESCHLOSSEN\n";
    echo str_repeat('=', 60) . "\n";
}

if (isset($_SERVER['SCRIPT_FILENAME']) && realpath($_SERVER['SCRIPT_FILENAME']) === __FILE__) {
    main();
}
