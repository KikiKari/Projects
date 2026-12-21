// abstraction-provenance: {"artifact_sha256": "edd1a5f98952ed59c8e26ffae053b581557f610db5f15ba42323ec32212087a5", "source_sha256": "6b7d2f5cf57c1b0b7f22fc38614434c95ac462a10906924764335939ac2e863a", "target_language": "java"}
// tree_indexer_v2.py — portiert nach java
// Quelle: python, OpenClaw@gateway2:scripts/tree_indexer_v2.py
// Erzeugt: 2026-12-21 durch ABSTRACTIONS_MANAGER.py

import java.io.IOException;
import java.nio.charset.StandardCharsets;
import java.nio.file.FileTime;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.Paths;
import java.nio.file.attribute.BasicFileAttributes;
import java.security.MessageDigest;
import java.sql.Connection;
import java.sql.DriverManager;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.ResultSetMetaData;
import java.sql.Statement;
import java.time.Instant;
import java.time.LocalDateTime;
import java.time.ZoneId;
import java.time.format.DateTimeFormatter;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.stream.Stream;

public class TreeIndexerV2 {
    private static final Path WORKSPACE = Paths.get("/workspace");
    private static final Path DB_DIR = WORKSPACE;

    private Path dbPath = WORKSPACE.resolve("db").resolve("tree.db");
    private Connection conn;

    public Connection connect() throws Exception {
        conn = DriverManager.getConnection("jdbc:sqlite:" + dbPath);
        return conn;
    }

    public TreeIndexerV2 initSchemaV2() throws Exception {
        Connection connection = connect();

        try (Statement statement = connection.createStatement()) {
            statement.executeUpdate(
                "CREATE TABLE IF NOT EXISTS tree_entries_v2 (" +
                    "id INTEGER PRIMARY KEY AUTOINCREMENT," +
                    "file_id TEXT UNIQUE," +
                    "root_path TEXT NOT NULL," +
                    "relative_path TEXT NOT NULL," +
                    "name TEXT NOT NULL," +
                    "type TEXT CHECK(type IN ('file', 'directory', 'symlink'))," +
                    "depth INTEGER," +
                    "parent_path TEXT," +
                    "size_bytes INTEGER," +
                    "previous_size_bytes INTEGER," +
                    "size_change_bytes INTEGER," +
                    "mtime_timestamp REAL," +
                    "mtime_iso TEXT," +
                    "first_seen_timestamp REAL," +
                    "last_seen_timestamp REAL," +
                    "change_type TEXT CHECK(change_type IN ('NEW', 'MODIFIED', 'MOVED', 'RENAMED', 'UNCHANGED', 'DELETED'))," +
                    "original_name TEXT," +
                    "original_path TEXT," +
                    "previous_path TEXT," +
                    "content_hash TEXT," +
                    "created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP," +
                    "updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP" +
                ")"
            );

            statement.executeUpdate(
                "CREATE TABLE IF NOT EXISTS file_history (" +
                    "id INTEGER PRIMARY KEY AUTOINCREMENT," +
                    "file_id TEXT NOT NULL," +
                    "timestamp REAL NOT NULL," +
                    "change_type TEXT NOT NULL," +
                    "old_path TEXT," +
                    "new_path TEXT," +
                    "old_size INTEGER," +
                    "new_size INTEGER," +
                    "FOREIGN KEY (file_id) REFERENCES tree_entries_v2(file_id)" +
                ")"
            );

            statement.executeUpdate("CREATE INDEX IF NOT EXISTS idx_file_id ON tree_entries_v2(file_id)");
            statement.executeUpdate("CREATE INDEX IF NOT EXISTS idx_path ON tree_entries_v2(relative_path)");
            statement.executeUpdate("CREATE INDEX IF NOT EXISTS idx_mtime ON tree_entries_v2(mtime_timestamp)");
            statement.executeUpdate("CREATE INDEX IF NOT EXISTS idx_change_type ON tree_entries_v2(change_type)");
        }

        connection.commit();
        System.out.println("✅ tree.db Schema v2 erstellt/aktualisiert");
        return this;
    }

    public Map<String, Object> getFileMetadata(Path fullPath) {
        Map<String, Object> metadata = new LinkedHashMap<>();
        try {
            BasicFileAttributes attributes = Files.readAttributes(fullPath, BasicFileAttributes.class);
            Instant instant = attributes.lastModifiedTime().toInstant();
            double timestamp = instant.getEpochSecond() + instant.getNano() / 1_000_000_000.0;
            LocalDateTime dateTime = LocalDateTime.ofInstant(instant, ZoneId.systemDefault());

            metadata.put("size", attributes.size());
            metadata.put("mtime", timestamp);
            metadata.put("mtime_iso", dateTime.format(DateTimeFormatter.ISO_LOCAL_DATE_TIME));
        } catch (Exception ignored) {
            metadata.put("size", 0L);
            metadata.put("mtime", 0.0);
            metadata.put("mtime_iso", null);
        }
        return metadata;
    }

    public String generateFileId(Path relativePath) throws Exception {
        return generateFileId(relativePath.toString());
    }

    public String generateFileId(String relativePath) throws Exception {
        byte[] digest = MessageDigest.getInstance("MD5")
            .digest(relativePath.getBytes(StandardCharsets.UTF_8));
        StringBuilder hex = new StringBuilder();
        for (byte value : digest) {
            hex.append(String.format("%02x", value & 0xff));
        }
        return hex.substring(0, 16);
    }

    public List<Map<String, Object>> scanDirectoryDetailed(String rootPath, int maxDepth) throws Exception {
        List<Map<String, Object>> entries = new ArrayList<>();
        Path root = Paths.get(rootPath);

        try (Stream<Path> paths = Files.walk(root)) {
            for (Path item : (Iterable<Path>) paths::iterator) {
                if (item.equals(root)) {
                    continue;
                }

                Path relative = root.relativize(item);
                int depth = relative.getNameCount();
                if (depth > maxDepth) {
                    continue;
                }

                Map<String, Object> metadata = getFileMetadata(item);
                String type;
                if (Files.isDirectory(item)) {
                    type = "directory";
                } else if (Files.isSymbolicLink(item)) {
                    type = "symlink";
                } else {
                    type = "file";
                }

                Path parent = relative.getParent();
                Map<String, Object> entry = new LinkedHashMap<>();
                entry.put("file_id", generateFileId(relative));
                entry.put("root_path", rootPath);
                entry.put("relative_path", relative.toString());
                entry.put("name", item.getFileName().toString());
                entry.put("type", type);
                entry.put("depth", depth);
                entry.put("parent_path", parent == null ? "" : parent.toString());
                entry.put("size_bytes", metadata.get("size"));
                entry.put("mtime_timestamp", metadata.get("mtime"));
                entry.put("mtime_iso", metadata.get("mtime_iso"));
                entries.add(entry);
            }
        }

        return entries;
    }

    public List<Map<String, Object>> scanDirectoryDetailed(String rootPath) throws Exception {
        return scanDirectoryDetailed(rootPath, 8);
    }

    public Map<String, Integer> updateDatabase(List<Map<String, Object>> entries) throws Exception {
        Connection connection = connect();
        Map<String, Integer> stats = new LinkedHashMap<>();
        stats.put("new", 0);
        stats.put("modified", 0);
        stats.put("unchanged", 0);
        stats.put("moved", 0);

        double nowTimestamp = Instant.now().toEpochMilli() / 1000.0;

        try (Statement statement = connection.createStatement()) {
            statement.executeUpdate("UPDATE tree_entries_v2 SET change_type = NULL");
        }

        for (Map<String, Object> entry : entries) {
            Map<String, Object> existing = null;

            try (PreparedStatement statement = connection.prepareStatement(
                "SELECT * FROM tree_entries_v2 WHERE file_id = ?")) {
                statement.setObject(1, entry.get("file_id"));
                try (ResultSet result = statement.executeQuery()) {
                    if (result.next()) {
                        existing = rowToMap(result);
                    }
                }
            }

            if (existing != null) {
                double oldMtime = numberOrZero(existing.get("mtime_timestamp")).doubleValue();
                long oldSize = numberOrZero(existing.get("size_bytes")).longValue();
                String oldPath = (String) existing.get("relative_path");
                long newSize = numberOrZero(entry.get("size_bytes")).longValue();
                double newMtime = numberOrZero(entry.get("mtime_timestamp")).doubleValue();
                long sizeChange = newSize - oldSize;

                String changeType;
                if (!oldPath.equals(entry.get("relative_path"))) {
                    changeType = "MOVED";
                    increment(stats, "moved");
                } else if (oldMtime != newMtime || oldSize != newSize) {
                    changeType = "MODIFIED";
                    increment(stats, "modified");
                } else {
                    changeType = "UNCHANGED";
                    increment(stats, "unchanged");
                }

                try (PreparedStatement statement = connection.prepareStatement(
                    "UPDATE tree_entries_v2 SET " +
                        "size_bytes = ?, previous_size_bytes = ?, size_change_bytes = ?, " +
                        "mtime_timestamp = ?, mtime_iso = ?, last_seen_timestamp = ?, " +
                        "change_type = ?, previous_path = ?, " +
                        "original_path = COALESCE(original_path, ?), updated_at = CURRENT_TIMESTAMP " +
                        "WHERE file_id = ?")) {
                    statement.setObject(1, newSize);
                    statement.setObject(2, oldSize);
                    statement.setObject(3, sizeChange);
                    statement.setObject(4, entry.get("mtime_timestamp"));
                    statement.setObject(5, entry.get("mtime_iso"));
                    statement.setObject(6, nowTimestamp);
                    statement.setObject(7, changeType);
                    statement.setObject(8, "MOVED".equals(changeType) ? oldPath : null);
                    statement.setObject(9, "MOVED".equals(changeType) ? oldPath : null);
                    statement.setObject(10, entry.get("file_id"));
                    statement.executeUpdate();
                }

                if ("MODIFIED".equals(changeType) || "MOVED".equals(changeType)) {
                    try (PreparedStatement statement = connection.prepareStatement(
                        "INSERT INTO file_history " +
                            "(file_id, timestamp, change_type, old_path, new_path, old_size, new_size) " +
                            "VALUES (?, ?, ?, ?, ?, ?, ?)")) {
                        statement.setObject(1, entry.get("file_id"));
                        statement.setObject(2, nowTimestamp);
                        statement.setObject(3, changeType);
                        statement.setObject(4, oldPath);
                        statement.setObject(5, entry.get("relative_path"));
                        statement.setObject(6, oldSize);
                        statement.setObject(7, newSize);
                        statement.executeUpdate();
                    }
                }
            } else {
                increment(stats, "new");
                try (PreparedStatement statement = connection.prepareStatement(
                    "INSERT INTO tree_entries_v2 " +
                        "(file_id, root_path, relative_path, name, type, depth, parent_path, " +
                        "size_bytes, previous_size_bytes, size_change_bytes, " +
                        "mtime_timestamp, mtime_iso, first_seen_timestamp, last_seen_timestamp, " +
                        "change_type, content_hash) " +
                        "VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)")) {
                    statement.setObject(1, entry.get("file_id"));
                    statement.setObject(2, entry.get("root_path"));
                    statement.setObject(3, entry.get("relative_path"));
                    statement.setObject(4, entry.get("name"));
                    statement.setObject(5, entry.get("type"));
                    statement.setObject(6, entry.get("depth"));
                    statement.setObject(7, entry.get("parent_path"));
                    statement.setObject(8, entry.get("size_bytes"));
                    statement.setObject(9, entry.get("size_bytes"));
                    statement.setObject(10, 0);
                    statement.setObject(11, entry.get("mtime_timestamp"));
                    statement.setObject(12, entry.get("mtime_iso"));
                    statement.setObject(13, nowTimestamp);
                    statement.setObject(14, nowTimestamp);
                    statement.setObject(15, "NEW");
                    statement.setObject(16, null);
                    statement.executeUpdate();
                }
            }
        }

        List<String> deletedIds = new ArrayList<>();
        try (PreparedStatement statement = connection.prepareStatement(
            "SELECT * FROM tree_entries_v2 " +
                "WHERE change_type IS NULL OR last_seen_timestamp < ?")) {
            statement.setObject(1, nowTimestamp - 3600);
            try (ResultSet result = statement.executeQuery()) {
                while (result.next()) {
                    deletedIds.add(result.getString("file_id"));
                }
            }
        }

        for (String fileId : deletedIds) {
            try (PreparedStatement statement = connection.prepareStatement(
                "UPDATE tree_entries_v2 SET change_type = 'DELETED', updated_at = CURRENT_TIMESTAMP " +
                    "WHERE file_id = ?")) {
                statement.setString(1, fileId);
                statement.executeUpdate();
            }
        }

        stats.put("deleted", deletedIds.size());
        connection.commit();
        return stats;
    }

    public Path exportChanges() throws Exception {
        return exportChanges(24);
    }

    public Path exportChanges(int sinceHours) throws Exception {
        Connection connection = connect();
        double since = Instant.now().toEpochMilli() / 1000.0 - sinceHours * 3600.0;
        List<Map<String, Object>> changes = new ArrayList<>();

        try (PreparedStatement statement = connection.prepareStatement(
            "SELECT * FROM tree_entries_v2 " +
                "WHERE change_type IN ('NEW', 'MODIFIED', 'MOVED', 'DELETED') " +
                "AND last_seen_timestamp > ? " +
                "ORDER BY last_seen_timestamp DESC")) {
            statement.setObject(1, since);
            try (ResultSet result = statement.executeQuery()) {
                while (result.next()) {
                    changes.add(rowToMap(result));
                }
            }
        }

        Path exportFile = WORKSPACE.resolve("tree_changes_last_" + sinceHours + "h.json");
        Files.writeString(exportFile, toJson(changes, 0) + System.lineSeparator(), StandardCharsets.UTF_8);
        System.out.println("✅ Änderungen exportiert: " + exportFile + " (" + changes.size() + " Einträge)");
        return exportFile;
    }

    private static Number numberOrZero(Object value) {
        return value instanceof Number ? (Number) value : 0;
    }

    private static void increment(Map<String, Integer> stats, String key) {
        stats.put(key, stats.get(key) + 1);
    }

    private static Map<String, Object> rowToMap(ResultSet result) throws Exception {
        Map<String, Object> row = new LinkedHashMap<>();
        ResultSetMetaData metadata = result.getMetaData();
        for (int i = 1; i <= metadata.getColumnCount(); i++) {
            row.put(metadata.getColumnLabel(i), result.getObject(i));
        }
        return row;
    }

    private static String toJson(Object value, int indent) {
        if (value == null) {
            return "null";
        }
        if (value instanceof String || value instanceof Character) {
            return "\"" + escapeJson(value.toString()) + "\"";
        }
        if (value instanceof Number || value instanceof Boolean) {
            return value.toString();
        }
        if (value instanceof Map<?, ?>) {
            Map<?, ?> map = (Map<?, ?>) value;
            if (map.isEmpty()) {
                return "{}";
            }
            StringBuilder json = new StringBuilder("{\n");
            int count = 0;
            for (Map.Entry<?, ?> entry : map.entrySet()) {
                json.append(" ".repeat(indent + 2))
                    .append("\"").append(escapeJson(String.valueOf(entry.getKey()))).append("\": ")
                    .append(toJson(entry.getValue(), indent + 2));
                if (++count < map.size()) {
                    json.append(",");
                }
                json.append("\n");
            }
            return json.append(" ".repeat(indent)).append("}").toString();
        }
        if (value instanceof Iterable<?>) {
            List<String> elements = new ArrayList<>();
            for (Object element : (Iterable<?>) value) {
                elements.add(" ".repeat(indent + 2) + toJson(element, indent + 2));
            }
            if (elements.isEmpty()) {
                return "[]";
            }
            return "[\n" + String.join(",\n", elements) + "\n" + " ".repeat(indent) + "]";
        }
        return "\"" + escapeJson(value.toString()) + "\"";
    }

    private static String escapeJson(String value) {
        StringBuilder escaped = new StringBuilder();
        for (int i = 0; i < value.length(); i++) {
            char character = value.charAt(i);
            switch (character) {
                case '"':
                    escaped.append("\\\"");
                    break;
                case '\\':
                    escaped.append("\\\\");
                    break;
                case '\b':
                    escaped.append("\\b");
                    break;
                case '\f':
                    escaped.append("\\f");
                    break;
                case '\n':
                    escaped.append("\\n");
                    break;
                case '\r':
                    escaped.append("\\r");
                    break;
                case '\t':
                    escaped.append("\\t");
                    break;
                default:
                    if (character < 0x20) {
                        escaped.append(String.format("\\u%04x", (int) character));
                    } else {
                        escaped.append(character);
                    }
            }
        }
        return escaped.toString();
    }

    public static void main(String[] args) throws Exception {
        System.out.println("=".repeat(60));
        System.out.println("TREE INDEXER v2 - Erweitertes Tracking");
        System.out.println("=".repeat(60));

        TreeIndexerV2 indexer = new TreeIndexerV2();
        indexer.initSchemaV2();

        System.out.println("\n--- Scanning Workspace ---");
        List<Map<String, Object>> entries =
            indexer.scanDirectoryDetailed(WORKSPACE.toString(), 8);
        System.out.println("Gefunden: " + entries.size() + " Einträge");

        System.out.println("\n--- Aktualisiere Datenbank ---");
        Map<String, Integer> stats = indexer.updateDatabase(entries);
        System.out.println("Statistiken:");
        System.out.println("  NEU:        " + stats.getOrDefault("new", 0));
        System.out.println("  MODIFIED:   " + stats.getOrDefault("modified", 0));
        System.out.println("  MOVED:      " + stats.getOrDefault("moved", 0));
        System.out.println("  UNCHANGED:  " + stats.getOrDefault("unchanged", 0));
        System.out.println("  DELETED:    " + stats.getOrDefault("deleted", 0));

        System.out.println("\n--- Exportiere Änderungen (24h) ---");
        indexer.exportChanges(24);

        System.out.println("\n" + "=".repeat(60));
        System.out.println("TREE INDEXING ABGESCHLOSSEN");
        System.out.println("=".repeat(60));
    }
}
