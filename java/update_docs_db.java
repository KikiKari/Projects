// abstraction-provenance: {"artifact_sha256": "50ffe0da8a5a3bb5d2d3928e17b87625b160260283acce76c8ba96657247772f", "source_sha256": "be15cd76b4061ca27fcb2bd887b2f5b61a487b9a9289549a5015cc720adf6e9e", "target_language": "java"}
// update_docs_db.py — portiert nach java
// Quelle: python, OpenClaw@gateway2:scripts/update_docs_db.py
// Erzeugt: 2026-12-16 durch ABSTRACTIONS_MANAGER.py

import java.io.*;
import java.nio.charset.StandardCharsets;
import java.nio.file.*;
import java.security.MessageDigest;
import java.security.NoSuchAlgorithmException;
import java.sql.*;
import java.time.Instant;
import java.util.*;
import java.util.stream.Collectors;

public class UpdateDocsDb {

    private static final Path WORKSPACE = Paths.get("/workspace");
    private static final Path DB_PATH = WORKSPACE.resolve("db").resolve("docs.db");

    public static void main(String[] args) {
        System.out.println("============================================================");
        System.out.println("DOCS.DB UPDATER");
        System.out.println("============================================================");

        List<Map<String, Object>> rows = buildRows();
        System.out.println("Gefunden: " + rows.size() + " Dokumente");
        updateDatabase(rows);
        System.out.println("✅ " + rows.size() + " Dokumente in docs.db aktualisiert");
        exportTable("documents");
        exportTable("tags");
        System.out.println("✅ Exporte aktualisiert");
        System.out.println("\n============================================================");
        System.out.println("DOCS.DB AKTUALISIERT");
        System.out.println("============================================================");
    }

    private static List<Map<String, Object>> buildRows() {
        double indexed = Instant.now().getEpochSecond() + Instant.now().getNano() / 1_000_000_000.0;
        List<Map<String, Object>> rows = new ArrayList<>();

        try {
            Files.walk(WORKSPACE)
                    .filter(path -> Files.isRegularFile(path) && !Files.isSymbolicLink(path))
                    .filter(path -> path.toString().endsWith(".md"))
                    .filter(path -> {
                        Path relative = WORKSPACE.relativize(path);
                        return Arrays.stream(relative.toString().split("/"))
                                .noneMatch(part -> part.equals("node_modules") || part.equals(".git") || part.equals("backups"));
                    })
                    .forEach(path -> {
                        Path relative = WORKSPACE.relativize(path);
                        Map<String, Object> row = new HashMap<>();
                        row.put("path", relative.toString());
                        row.put("content_hash", fileHash(path));
                        row.put("last_indexed", indexed);
                        row.put("word_count", wordCount(path));
                        rows.add(row);
                    });
        } catch (IOException e) {
            System.err.println("Fehler beim Durchsuchen des Workspaces: " + e.getMessage());
        }

        return rows;
    }

    private static String fileHash(Path path) {
        try {
            MessageDigest digest = MessageDigest.getInstance("MD5");
            try (InputStream fis = Files.newInputStream(path)) {
                byte[] buffer = new byte[8192];
                int bytesRead;
                while ((bytesRead = fis.read(buffer)) != -1) {
                    digest.update(buffer, 0, bytesRead);
                }
            }
            byte[] hashBytes = digest.digest();
            StringBuilder hexString = new StringBuilder();
            for (byte b : hashBytes) {
                String hex = Integer.toHexString(0xff & b);
                if (hex.length() == 1) hexString.append('0');
                hexString.append(hex);
            }
            return hexString.toString();
        } catch (IOException | NoSuchAlgorithmException e) {
            System.err.println("Fehler beim Berechnen des Hashes für " + path + ": " + e.getMessage());
            return "";
        }
    }

    private static int wordCount(Path path) {
        try {
            String content = Files.readString(path, StandardCharsets.UTF_8);
            if (content == null || content.isEmpty()) {
                return 0;
            }
            return content.trim().isEmpty() ? 0 : content.trim().split("\\s+").length;
        } catch (IOException e) {
            System.err.println("Fehler beim Lesen von " + path + ": " + e.getMessage());
            return 0;
        }
    }

    private static void updateDatabase(List<Map<String, Object>> rows) {
        try (Connection conn = DriverManager.getConnection("jdbc:sqlite:" + DB_PATH)) {
            ensureSchema(conn);
            try (Statement stmt = conn.createStatement()) {
                stmt.execute("DELETE FROM documents");
            }

            String sql = "INSERT INTO documents (path, content_hash, last_indexed, word_count) VALUES (?, ?, ?, ?)";
            try (PreparedStatement pstmt = conn.prepareStatement(sql)) {
                for (Map<String, Object> row : rows) {
                    pstmt.setString(1, (String) row.get("path"));
                    pstmt.setString(2, (String) row.get("content_hash"));
                    pstmt.setDouble(3, (Double) row.get("last_indexed"));
                    pstmt.setInt(4, (Integer) row.get("word_count"));
                    pstmt.addBatch();
                }
                pstmt.executeBatch();
            }
        } catch (SQLException e) {
            System.err.println("Fehler beim Aktualisieren der Datenbank: " + e.getMessage());
        }
    }

    private static void ensureSchema(Connection conn) throws SQLException {
        try (Statement stmt = conn.createStatement()) {
            stmt.execute(
                    "CREATE TABLE IF NOT EXISTS documents (" +
                            "path TEXT PRIMARY KEY, " +
                            "content_hash TEXT, " +
                            "last_indexed REAL, " +
                            "word_count INTEGER" +
                            ")"
            );
            stmt.execute(
                    "CREATE TABLE IF NOT EXISTS tags (" +
                            "id INTEGER PRIMARY KEY AUTOINCREMENT, " +
                            "path TEXT, " +
                            "tag TEXT" +
                            ")"
            );
        }
    }

    private static void exportTable(String table) {
        try (Connection conn = DriverManager.getConnection("jdbc:sqlite:" + DB_PATH)) {
            conn.setAutoCommit(false);
            String sql = "SELECT * FROM " + table;
            try (Statement stmt = conn.createStatement();
                 ResultSet rs = stmt.executeQuery(sql)) {

                List<Map<String, Object>> data = new ArrayList<>();
                ResultSetMetaData metaData = rs.getMetaData();
                int columnCount = metaData.getColumnCount();
                List<String> columnNames = new ArrayList<>();
                for (int i = 1; i <= columnCount; i++) {
                    columnNames.add(metaData.getColumnName(i));
                }

                while (rs.next()) {
                    Map<String, Object> row = new LinkedHashMap<>();
                    for (String col : columnNames) {
                        row.put(col, rs.getObject(col));
                    }
                    data.add(row);
                }

                Path jsonPath = WORKSPACE.resolve("db_" + table + ".json");
                Path csvPath = WORKSPACE.resolve("db_" + table + ".csv");

                // JSON export
                try (Writer writer = new OutputStreamWriter(
                        Files.newOutputStream(jsonPath), StandardCharsets.UTF_8)) {
                    Gson gson = new GsonBuilder().setPrettyPrinting().create();
                    writer.write(gson.toJson(data));
                }

                // CSV export
                try (BufferedWriter csvWriter = Files.newBufferedWriter(csvPath, StandardCharsets.UTF_8)) {
                    if (!data.isEmpty()) {
                        // Header
                        csvWriter.write(String.join(",", columnNames));
                        csvWriter.newLine();

                        // Rows
                        for (Map<String, Object> row : data) {
                            List<String> values = new ArrayList<>();
                            for (String col : columnNames) {
                                Object value = row.get(col);
                                String escaped = escapeCsv(value != null ? value.toString() : "");
                                values.add(escaped);
                            }
                            csvWriter.write(String.join(",", values));
                            csvWriter.newLine();
                        }
                    } else {
                        csvWriter.newLine();
                    }
                }
            }
            conn.commit();
        } catch (SQLException | IOException e) {
            System.err.println("Fehler beim Exportieren der Tabelle " + table + ": " + e.getMessage());
        }
    }

    private static String escapeCsv(String value) {
        if (value == null) return "";
        if (value.contains(",") || value.contains("\"") || value.contains("\n") || value.contains("\r")) {
            return "\"" + value.replace("\"", "\"\"") + "\"";
        }
        return value;
    }

    // Hilfsklasse für JSON-Serialisierung (da Gson nicht Teil der Standard-JDK ist, wird sie hier als innere Klasse eingefügt)
    private static class Gson {
        private static class GsonBuilder {
            public Gson setPrettyPrinting() {
                return new Gson();
            }
        }

        public String toJson(Object obj) {
            if (obj instanceof List) {
                List<?> list = (List<?>) obj;
                StringBuilder sb = new StringBuilder();
                sb.append("[\n");
                for (int i = 0; i < list.size(); i++) {
                    sb.append(toJson(list.get(i)));
                    if (i < list.size() - 1) sb.append(",");
                    sb.append("\n");
                }
                sb.append("]");
                return sb.toString();
            } else if (obj instanceof Map) {
                Map<?, ?> map = (Map<?, ?>) obj;
                StringBuilder sb = new StringBuilder();
                sb.append("{\n");
                int i = 0;
                for (Map.Entry<?, ?> entry : map.entrySet()) {
                    sb.append("  \"").append(entry.getKey()).append("\": ");
                    sb.append(toJson(entry.getValue()));
                    if (i < map.size() - 1) sb.append(",");
                    sb.append("\n");
                    i++;
                }
                sb.append("}");
                return sb.toString();
            } else if (obj instanceof String) {
                return "\"" + escapeJsonString((String) obj) + "\"";
            } else if (obj instanceof Number || obj instanceof Boolean) {
                return obj.toString();
            } else if (obj == null) {
                return "null";
            } else {
                return "\"" + escapeJsonString(obj.toString()) + "\"";
            }
        }

        private static String escapeJsonString(String value) {
            if (value == null) return "";
            return value.replace("\\", "\\\\")
                    .replace("\"", "\\\"")
                    .replace("\n", "\\n")
                    .replace("\r", "\\r")
                    .replace("\t", "\\t");
        }
    }
}
