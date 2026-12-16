<?php
// abstraction-provenance: {"artifact_sha256": "3c838301aabaa7b8fc63bc38498ad5e8a5223ddcd681ed2e118f45119de08a9b", "source_sha256": "4f1a200d00a9dbd2b5a27f5f10302d5ebe3400d1f678d6b707c20e14d270c616", "target_language": "php"}
// update_docs_db.py — portiert nach php
// Quelle: python, OpenClaw@gateway1:scripts/update_docs_db.py
// Erzeugt: 2026-12-16 durch ABSTRACTIONS_MANAGER.py
/**
 * Scannt alle vorhandenen Dokumentationen und aktualisiert docs.db
 */

define('WORKSPACE', '/home/openclaw/.openclaw/workspace');
define('DB_PATH', WORKSPACE . '/db/docs.db');

function scan_documentations(): array {
    $docs = [];
    
    // Hauptverzeichnis
    $pattern = WORKSPACE . '/*.md';
    foreach (glob($pattern) as $md_file) {
        $md_file = new SplFileInfo($md_file);
        if ($md_file->isFile() && !$md_file->isLink()) {
            $docs[] = [
                'name' => $md_file->getFilename(),
                'path' => '/',
                'category' => 'main',
                'description' => get_description($md_file),
                'type' => 'doc',
                'has_symlink' => false,
                'symlink_path' => null,
                'last_update' => get_mtime($md_file)
            ];
        }
    }
    
    // WebSearch Verzeichnis
    $websearch_dir = WORKSPACE . '/websearch';
    if (is_dir($websearch_dir)) {
        foreach (glob($websearch_dir . '/*.md') as $md_file) {
            $md_file = new SplFileInfo($md_file);
            $docs[] = [
                'name' => $md_file->getFilename(),
                'path' => 'websearch/',
                'category' => 'websearch',
                'description' => get_description($md_file),
                'type' => (strpos($md_file->getFilename(), 'GUIDE') !== false) ? 'guide' : 'config',
                'has_symlink' => true,
                'symlink_path' => 'websearch/' . $md_file->getFilename(),
                'last_update' => get_mtime($md_file)
            ];
        }
    }
    
    // MCP Verzeichnis
    $mcp_dir = WORKSPACE . '/mcp';
    if (is_dir($mcp_dir)) {
        foreach (glob($mcp_dir . '/*.md') as $md_file) {
            $md_file = new SplFileInfo($md_file);
            $is_symlink = $md_file->isLink();
            $symlink_path = null;
            if ($is_symlink) {
                $symlink_path = readlink($md_file->getPathname());
            }
            $docs[] = [
                'name' => $md_file->getFilename(),
                'path' => 'mcp/',
                'category' => 'mcp',
                'description' => get_description($md_file),
                'type' => $is_symlink ? 'symlink' : 'guide',
                'has_symlink' => $is_symlink,
                'symlink_path' => $symlink_path,
                'last_update' => get_mtime($md_file)
            ];
        }
    }
    
    // Docs-Unterverzeichnisse
    $docs_dir = WORKSPACE . '/docs';
    if (is_dir($docs_dir)) {
        $subdirs = array_filter(glob($docs_dir . '/*'), 'is_dir');
        foreach ($subdirs as $subdir) {
            $subdir_name = basename($subdir);
            foreach (glob($subdir . '/*.md') as $md_file) {
                $md_file = new SplFileInfo($md_file);
                $docs[] = [
                    'name' => $md_file->getFilename(),
                    'path' => "docs/{$subdir_name}/",
                    'category' => $subdir_name,
                    'description' => get_description($md_file),
                    'type' => 'doc',
                    'has_symlink' => false,
                    'symlink_path' => null,
                    'last_update' => get_mtime($md_file)
                ];
            }
        }
    }
    
    // Cluster, Memory, Reports, Skills
    foreach (['cluster', 'memory', 'reports', 'skills'] as $category) {
        $cat_dir = WORKSPACE . '/' . $category;
        if (is_dir($cat_dir)) {
            foreach (glob($cat_dir . '/*.md') as $md_file) {
                $md_file = new SplFileInfo($md_file);
                $docs[] = [
                    'name' => $md_file->getFilename(),
                    'path' => "$category/",
                    'category' => $category,
                    'description' => get_description($md_file),
                    'type' => 'doc',
                    'has_symlink' => false,
                    'symlink_path' => null,
                    'last_update' => get_mtime($md_file)
                ];
            }
        }
    }
    
    return $docs;
}

function get_description($md_file): string {
    try {
        $content = file_get_contents($md_file->getPathname());
        $lines = explode("\n", $content);
        $first_line = trim($lines[0] ?? '');
        if (strpos($first_line, '#') === 0) {
            return ltrim($first_line, '#');
        }
        return (strlen($first_line) > 50) ? substr($first_line, 0, 50) . '...' : $first_line;
    } catch (Exception $e) {
        return 'Dokumentation';
    }
}

function get_mtime($md_file): string {
    try {
        $mtime = $md_file->getMTime();
        return date('Y-m-d', $mtime);
    } catch (Exception $e) {
        return '2026-04-18';
    }
}

function update_database(array $docs): int {
    try {
        $conn = new PDO('sqlite:' . DB_PATH);
        $conn->setAttribute(PDO::ATTR_ERRMODE, PDO::ERRMODE_EXCEPTION);
        
        // Lösche alte Einträge (außer config)
        $stmt = $conn->prepare("DELETE FROM documents WHERE category != 'config'");
        $stmt->execute();
        
        // Füge neue ein
        $inserted = 0;
        $stmt = $conn->prepare('
            INSERT INTO documents 
            (name, path, category, description, type, has_symlink, symlink_path, last_update)
            VALUES (?,?,?,?,?,?,?,?)
        ');
        
        foreach ($docs as $doc) {
            $stmt->execute([
                $doc['name'],
                $doc['path'],
                $doc['category'],
                $doc['description'],
                $doc['type'],
                $doc['has_symlink'] ? 1 : 0,
                $doc['symlink_path'],
                $doc['last_update']
            ]);
            $inserted++;
        }
        
        return $inserted;
    } catch (PDOException $e) {
        throw new Exception("Database error: " . $e->getMessage());
    }
}

function export_all(): void {
    try {
        $conn = new PDO('sqlite:' . DB_PATH);
        $conn->setAttribute(PDO::ATTR_ERRMODE, PDO::ERRMODE_EXCEPTION);
        $conn->setAttribute(PDO::ATTR_DEFAULT_FETCH_MODE, PDO::FETCH_ASSOC);
        
        $tables = ['documents', 'skills', 'symlinks'];
        foreach ($tables as $table) {
            $stmt = $conn->query("SELECT * FROM $table");
            $rows = $stmt->fetchAll();
            
            // JSON Export
            $json_path = WORKSPACE . "/db_{$table}.json";
            file_put_contents($json_path, json_encode($rows, JSON_PRETTY_PRINT | JSON_UNESCAPED_UNICODE));
            echo "✅ {$json_path}\n";
            
            // CSV Export
            $csv_path = WORKSPACE . "/db_{$table}.csv";
            $fp = fopen($csv_path, 'w');
            if (!empty($rows)) {
                fputcsv($fp, array_keys($rows[0]));
                foreach ($rows as $row) {
                    fputcsv($fp, $row);
                }
            }
            fclose($fp);
            echo "✅ {$csv_path}\n";
        }
    } catch (PDOException $e) {
        throw new Exception("Export error: " . $e->getMessage());
    }
}

function main(): void {
    echo str_repeat('=', 60) . "\n";
    echo "DOCS.DB UPDATER\n";
    echo str_repeat('=', 60) . "\n";
    
    echo "\n--- Scanne Dokumentationen ---\n";
    $docs = scan_documentations();
    echo "Gefunden: " . count($docs) . " Dokumente\n";
    
    echo "\n--- Aktualisiere docs.db ---\n";
    $inserted = update_database($docs);
    echo "✅ {$inserted} Dokumente in docs.db aktualisiert\n";
    
    echo "\n--- Erstelle Exporte ---\n";
    export_all();
    
    echo "\n" . str_repeat('=', 60) . "\n";
    echo "DOCS.DB AKTUALISIERT\n";
    echo str_repeat('=', 60) . "\n";
}

main();
