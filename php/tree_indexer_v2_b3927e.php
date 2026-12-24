<?php
// abstraction-provenance: {"artifact_sha256": "6077e8fb2679c39b33d7c198cfb731f411d8ecb47192ddfd52a38735afd6b2f3", "source_sha256": "b3927e58f98ddf4adc441f19026148878d720c096648cfaa83a51fcf8872356a", "target_language": "php"}
// tree_indexer_v2.py — portiert nach php
// Quelle: python, OpenClaw@gateway1:scripts/tree_indexer_v2.py
// Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py
/**
 * Tree Indexer v2 - Erweitertes Tracking mit Metadaten
 */

const WORKSPACE = '/home/openclaw/.openclaw/workspace';
const DB_DIR = WORKSPACE . '/db';

class TreeIndexerV2
{
    private string $dbPath;
    private ?PDO $conn = null;

    public function __construct()
    {
        $this->dbPath = DB_DIR . '/tree.db';
    }

    public function connect(): PDO
    {
        $this->conn = new PDO('sqlite:' . $this->dbPath);
        $this->conn->setAttribute(PDO::ATTR_ERRMODE, PDO::ERRMODE_EXCEPTION);
        $this->conn->setAttribute(PDO::ATTR_DEFAULT_FETCH_MODE, PDO::FETCH_ASSOC);
        return $this->conn;
    }

    public function init_schema_v2(): self
    {
        $conn = $this->connect();

        // Haupttabelle mit erweiterten Metadaten
        $conn->exec(<<<'SQL'
            CREATE TABLE IF NOT EXISTS tree_entries_v2 (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                file_id TEXT UNIQUE,              -- Eindeutige Datei-ID (Hash von Pfad)
                root_path TEXT NOT NULL,
                relative_path TEXT NOT NULL,
                name TEXT NOT NULL,
                type TEXT CHECK(type IN ('file', 'directory', 'symlink')),
                depth INTEGER,
                parent_path TEXT,

                -- Größen-Tracking
                size_bytes INTEGER,               -- Aktuelle Größe
                previous_size_bytes INTEGER,      -- Vorherige Größe (für Delta)
                size_change_bytes INTEGER,        -- Änderung (positiv/negativ)

                -- Zeitstempel
                mtime_timestamp REAL,             -- Letzte Änderung (Unix timestamp)
                mtime_iso TEXT,                   -- ISO-Format für Lesbarkeit
                first_seen_timestamp REAL,        -- Wann wurde Datei erste Mal gesehen
                last_seen_timestamp REAL,         -- Wann wurde Datei zuletzt gesehen

                -- Änderungs-Tracking
                change_type TEXT CHECK(change_type IN ('NEW', 'MODIFIED', 'MOVED', 'RENAMED', 'UNCHANGED', 'DELETED')),

                -- Historie
                original_name TEXT,               -- Ursprünglicher Name wenn umbenannt
                original_path TEXT,               -- Ursprünglicher Pfad wenn verschoben
                previous_path TEXT,               -- Vorheriger Pfad

                -- Content-Hash (optionale Integritätsprüfung)
                content_hash TEXT,                -- MD5 der Datei (nur für kleine Dateien)

                -- Metadaten
                created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
                updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
            )
        SQL);

        // Historie-Tabelle für alle Änderungen
        $conn->exec(<<<'SQL'
            CREATE TABLE IF NOT EXISTS file_history (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                file_id TEXT NOT NULL,
                timestamp REAL NOT NULL,
                change_type TEXT NOT NULL,
                old_path TEXT,
                new_path TEXT,
                old_size INTEGER,
                new_size INTEGER,
                FOREIGN KEY (file_id) REFERENCES tree_entries_v2(file_id)
            )
        SQL);

        // Index für schnelle Suchen
        $conn->exec('CREATE INDEX IF NOT EXISTS idx_file_id ON tree_entries_v2(file_id)');
        $conn->exec('CREATE INDEX IF NOT EXISTS idx_path ON tree_entries_v2(relative_path)');
        $conn->exec('CREATE INDEX IF NOT EXISTS idx_mtime ON tree_entries_v2(mtime_timestamp)');
        $conn->exec('CREATE INDEX IF NOT EXISTS idx_change_type ON tree_entries_v2(change_type)');

        echo "✅ tree.db Schema v2 erstellt/aktualisiert\n";
        return $this;
    }

    public function get_file_metadata(string $fullPath): array
    {
        try {
            $stat = @stat($fullPath);
            if ($stat === false) {
                throw new RuntimeException('Metadaten konnten nicht gelesen werden');
            }

            return [
                'size' => $stat['size'],
                'mtime' => $stat['mtime'],
                'mtime_iso' => $this->timestampToIso((float) $stat['mtime']),
            ];
        } catch (Throwable $e) {
            return ['size' => 0, 'mtime' => 0, 'mtime_iso' => null];
        }
    }

    public function generate_file_id(string $relativePath): string
    {
        return substr(md5($relativePath), 0, 16);
    }

    public function scan_directory_detailed(string $rootPath, int $max_depth = 8): array
    {
        $entries = [];
        $root = rtrim($rootPath, '/');
        if ($root === '') {
            $root = '/';
        }

        if (!is_dir($root)) {
            return $entries;
        }

        try {
            $directory = new RecursiveDirectoryIterator(
                $root,
                FilesystemIterator::SKIP_DOTS
            );
            $iterator = new RecursiveIteratorIterator(
                $directory,
                RecursiveIteratorIterator::SELF_FIRST
            );

            foreach ($iterator as $item) {
                /** @var SplFileInfo $item */
                $relativePath = $iterator->getSubPathName();
                $relativePath = str_replace(DIRECTORY_SEPARATOR, '/', $relativePath);
                $depth = count(explode('/', $relativePath));

                // Maximale Tiefe prüfen
                if ($depth > $max_depth) {
                    continue;
                }

                $fullPath = $item->getPathname();
                $metadata = $this->get_file_metadata($fullPath);

                // Entspricht der Reihenfolge der Prüfungen in der Python-Version.
                if ($item->isDir()) {
                    $type = 'directory';
                } elseif (is_link($fullPath)) {
                    $type = 'symlink';
                } else {
                    $type = 'file';
                }

                $parentPath = dirname($relativePath);
                if ($parentPath === '.') {
                    $parentPath = '';
                }

                $entries[] = [
                    'file_id' => $this->generate_file_id($relativePath),
                    'root_path' => $rootPath,
                    'relative_path' => $relativePath,
                    'name' => basename($relativePath),
                    'type' => $type,
                    'depth' => $depth,
                    'parent_path' => $parentPath,
                    'size_bytes' => $metadata['size'],
                    'mtime_timestamp' => $metadata['mtime'],
                    'mtime_iso' => $metadata['mtime_iso'],
                ];
            }
        } catch (Throwable $e) {
            // Path.rglob() behandelt nicht lesbare oder nicht vorhandene Verzeichnisse als leer.
        }

        return $entries;
    }

    public function update_database(array $entries): array
    {
        $conn = $this->connect();

        // Aktuelle Zeit
        $nowTimestamp = microtime(true);

        // Alle bestehenden Einträge als potenziell gelöscht markieren
        $conn->exec('UPDATE tree_entries_v2 SET change_type = NULL');

        $stats = ['new' => 0, 'modified' => 0, 'unchanged' => 0, 'moved' => 0];

        $selectExisting = $conn->prepare(
            'SELECT * FROM tree_entries_v2 WHERE file_id = ?'
        );

        foreach ($entries as $entry) {
            // Prüfe, ob die Datei bereits bekannt ist
            $selectExisting->execute([$entry['file_id']]);
            $existing = $selectExisting->fetch();

            if ($existing !== false) {
                // Vergleiche Metadaten
                $oldMtime = $existing['mtime_timestamp'] ?: 0;
                $oldSize = $existing['size_bytes'] ?: 0;
                $oldPath = $existing['relative_path'];

                // Größenänderung berechnen
                $sizeChange = $entry['size_bytes'] - $oldSize;

                // Änderungstyp bestimmen
                if ($oldPath !== $entry['relative_path']) {
                    $changeType = 'MOVED';
                    $stats['moved']++;
                } elseif ((float) $oldMtime != (float) $entry['mtime_timestamp']
                    || (float) $oldSize != (float) $entry['size_bytes']) {
                    $changeType = 'MODIFIED';
                    $stats['modified']++;
                } else {
                    $changeType = 'UNCHANGED';
                    $stats['unchanged']++;
                }

                // Update
                $update = $conn->prepare(<<<'SQL'
                    UPDATE tree_entries_v2 SET
                        size_bytes = ?,
                        previous_size_bytes = ?,
                        size_change_bytes = ?,
                        mtime_timestamp = ?,
                        mtime_iso = ?,
                        last_seen_timestamp = ?,
                        change_type = ?,
                        previous_path = ?,
                        original_path = COALESCE(original_path, ?),
                        updated_at = CURRENT_TIMESTAMP
                    WHERE file_id = ?
                SQL);

                $update->execute([
                    $entry['size_bytes'],
                    $oldSize,
                    $sizeChange,
                    $entry['mtime_timestamp'],
                    $entry['mtime_iso'],
                    $nowTimestamp,
                    $changeType,
                    $changeType === 'MOVED' ? $oldPath : null,
                    $changeType === 'MOVED' ? $oldPath : null,
                    $entry['file_id'],
                ]);

                // Änderung in der Historie protokollieren
                if (in_array($changeType, ['MODIFIED', 'MOVED'], true)) {
                    $history = $conn->prepare(<<<'SQL'
                        INSERT INTO file_history
                        (file_id, timestamp, change_type, old_path, new_path, old_size, new_size)
                        VALUES (?, ?, ?, ?, ?, ?, ?)
                    SQL);

                    $history->execute([
                        $entry['file_id'],
                        $nowTimestamp,
                        $changeType,
                        $oldPath,
                        $entry['relative_path'],
                        $oldSize,
                        $entry['size_bytes'],
                    ]);
                }
            } else {
                // Neue Datei
                $stats['new']++;
                $insert = $conn->prepare(<<<'SQL'
                    INSERT INTO tree_entries_v2
                    (file_id, root_path, relative_path, name, type, depth, parent_path,
                     size_bytes, previous_size_bytes, size_change_bytes,
                     mtime_timestamp, mtime_iso, first_seen_timestamp, last_seen_timestamp,
                     change_type, content_hash)
                    VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
                SQL);

                $insert->execute([
                    $entry['file_id'],
                    $entry['root_path'],
                    $entry['relative_path'],
                    $entry['name'],
                    $entry['type'],
                    $entry['depth'],
                    $entry['parent_path'],
                    $entry['size_bytes'],
                    $entry['size_bytes'],
                    0,
                    $entry['mtime_timestamp'],
                    $entry['mtime_iso'],
                    $nowTimestamp,
                    $nowTimestamp,
                    'NEW',
                    null, // content_hash
                ]);
            }
        }

        // Nicht aktualisierte Einträge als gelöscht markieren
        $deletedQuery = $conn->prepare(<<<'SQL'
            SELECT * FROM tree_entries_v2
            WHERE change_type IS NULL OR last_seen_timestamp < ?
        SQL);
        $deletedQuery->execute([$nowTimestamp - 3600]);
        $deleted = $deletedQuery->fetchAll();

        $markDeleted = $conn->prepare(<<<'SQL'
            UPDATE tree_entries_v2
            SET change_type = 'DELETED', updated_at = CURRENT_TIMESTAMP
            WHERE file_id = ?
        SQL);

        foreach ($deleted as $item) {
            $markDeleted->execute([$item['file_id']]);
        }

        $stats['deleted'] = count($deleted);

        $conn->commit();
        return $stats;
    }

    public function export_changes(float $since_hours = 24): string
    {
        $conn = $this->connect();
        $since = microtime(true) - ($since_hours * 3600);

        $query = $conn->prepare(<<<'SQL'
            SELECT * FROM tree_entries_v2
            WHERE change_type IN ('NEW', 'MODIFIED', 'MOVED', 'DELETED')
            AND last_seen_timestamp > ?
            ORDER BY last_seen_timestamp DESC
        SQL);
        $query->execute([$since]);
        $changes = $query->fetchAll();

        $exportFile = WORKSPACE . "/tree_changes_last_{$since_hours}h.json";
        $json = json_encode(
            $changes,
            JSON_PRETTY_PRINT | JSON_UNESCAPED_SLASHES
        );

        if ($json === false) {
            throw new RuntimeException('Änderungen konnten nicht als JSON kodiert werden');
        }

        if (file_put_contents($exportFile, $json) === false) {
            throw new RuntimeException("Exportdatei konnte nicht geschrieben werden: {$exportFile}");
        }

        echo "✅ Änderungen exportiert: {$exportFile} (" . count($changes) . " Einträge)\n";
        return $exportFile;
    }

    private function timestampToIso(float $timestamp): string
    {
        $formatted = sprintf('%.6F', $timestamp);
        $date = DateTimeImmutable::createFromFormat(
            'U.u',
            $formatted,
            new DateTimeZone('UTC')
        );

        if ($date === false) {
            return date('Y-m-d\TH:i:s', (int) $timestamp);
        }

        $date = $date->setTimezone(new DateTimeZone(date_default_timezone_get()));
        $iso = $date->format('Y-m-d\TH:i:s.u');
        $iso = rtrim($iso, '0');
        return rtrim($iso, '.');
    }
}

function main(): void
{
    echo str_repeat('=', 60) . "\n";
    echo "TREE INDEXER v2 - Erweitertes Tracking\n";
    echo str_repeat('=', 60) . "\n";

    $indexer = new TreeIndexerV2();
    $indexer->init_schema_v2();

    echo "\n--- Scanning Workspace ---\n";
    $entries = $indexer->scan_directory_detailed(
        '/home/openclaw/.openclaw/workspace/',
        8
    );
    echo 'Gefunden: ' . count($entries) . " Einträge\n";

    echo "\n--- Aktualisiere Datenbank ---\n";
    $stats = $indexer->update_database($entries);
    echo "Statistiken:\n";
    echo '  NEU:        ' . ($stats['new'] ?? 0) . "\n";
    echo '  MODIFIED:   ' . ($stats['modified'] ?? 0) . "\n";
    echo '  MOVED:      ' . ($stats['moved'] ?? 0) . "\n";
    echo '  UNCHANGED:  ' . ($stats['unchanged'] ?? 0) . "\n";
    echo '  DELETED:    ' . ($stats['deleted'] ?? 0) . "\n";

    echo "\n--- Exportiere Änderungen (24h) ---\n";
    $indexer->export_changes(24);

    echo "\n" . str_repeat('=', 60) . "\n";
    echo "TREE INDEXING ABGESCHLOSSEN\n";
    echo str_repeat('=', 60) . "\n";
}

if (isset($_SERVER['SCRIPT_FILENAME'])
    && realpath($_SERVER['SCRIPT_FILENAME']) === __FILE__) {
    main();
}
