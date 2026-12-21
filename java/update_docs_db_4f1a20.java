// abstraction-provenance: {"artifact_sha256": "e789712c9319f23a47a8d11488f23ce2debb00f53a40b33647cd1ce7a2a766e5", "source_sha256": "4f1a200d00a9dbd2b5a27f5f10302d5ebe3400d1f678d6b707c20e14d270c616", "target_language": "java"}
// update_docs_db.py — portiert nach java
// Quelle: python, OpenClaw@gateway1:scripts/update_docs_db.py
// Erzeugt: 2026-12-21 durch ABSTRACTIONS_MANAGER.py

import java.io.BufferedReader;
import java.io.BufferedWriter;
import java.io.IOException;
import java.nio.charset.StandardCharsets;
import java.nio.file.DirectoryStream;
import java.nio.file.Files;
import java.nio.file.LinkOption;
import java.nio.file.Path;
import java.nio.file.Paths;
import java.nio.file.attribute.FileTime;
import java.sql.Connection;
import java.sql.DriverManager;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.ResultSetMetaData;
import java.sql.SQLException;
import java.sql.Statement;
import java.time.Instant;
import java.time.ZoneId;
import java.time.format.DateTimeFormatter;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

public class UpdateDocsDb {
    private static final Path WORKSPACE = Paths.get("/home/openclaw/.openclaw/workspace");
    private static final Path DB_PATH = WORKSPACE.resolve("db").resolve("docs.db");
    private static final String JDBC_URL = "jdbc:sqlite:" + DB_PATH;
    private static final DateTimeFormatter DATE_FORMAT =
            DateTimeFormatter.ofPattern("yyyy-MM-dd").withZone(ZoneId.systemDefault());

    private UpdateDocsDb() {
    }

    private static Map<String, Object> makeDocument(
            Path file,
            String path,
            String category,
            String type,
            boolean hasSymlink,
            String symlinkPath) {
        Map<String, Object> doc = new LinkedHashMap<>();
        doc.put("name", file.getFileName().toString());
        doc.put("path", path);
        doc.put("category", category);
        doc.put("description", getDescription(file));
        doc.put("type", type);
        doc.put("has_symlink", hasSymlink);
        doc.put("symlink_path", symlinkPath);
        doc.put("last_update", getMtime(file));
        return doc;
    }

    private static void addMarkdownFiles(
            List<Map<String, Object>> docs,
            Path directory,
            String path,
            String category,
            String type,
            boolean hasSymlink,
            boolean onlyRegularNonSymlinks) throws IOException {
        if (!Files.exists(directory)) {
            return;
        }

        try (DirectoryStream<Path> entries = Files.newDirectoryStream(directory, "*.md")) {
            for (Path file : entries) {
                if (onlyRegularNonSymlinks
                        && (!Files.isRegularFile(file) || Files.isSymbolicLink(file))) {
                    continue;
                }
                String symlinkPath = hasSymlink ? path + file.getFileName() : null;
                docs.add(makeDocument(file, path, category, type, hasSymlink, symlinkPath));
            }
        }
    }

    private static List<Map<String, Object>> scanDocumentations() throws IOException {
        List<Map<String, Object>> docs = new ArrayList<>();

        // Hauptverzeichnis
        addMarkdownFiles(docs, WORKSPACE, "/", "main", "doc", false, true);

        // WebSearch Verzeichnis
        Path websearchDir = WORKSPACE.resolve("websearch");
        if (Files.exists(websearchDir)) {
            try (DirectoryStream<Path> entries = Files.newDirectoryStream(websearchDir, "*.md")) {
                for (Path file : entries) {
                    String type = file.getFileName().toString().contains("GUIDE") ? "guide" : "config";
                    docs.add(makeDocument(
                            file,
                            "websearch/",
                            "websearch",
                            type,
                            true,
                            "websearch/" + file.getFileName()));
                }
            }
        }

        // MCP Verzeichnis
        Path mcpDir = WORKSPACE.resolve("mcp");
        if (Files.exists(mcpDir)) {
            try (DirectoryStream<Path> entries = Files.newDirectoryStream(mcpDir, "*.md")) {
                for (Path file : entries) {
                    boolean isSymlink = Files.isSymbolicLink(file);
                    String type = isSymlink ? "symlink" : "guide";
                    String symlinkPath = isSymlink ? Files.readSymbolicLink(file).toString() : null;
                    docs.add(makeDocument(file, "mcp/", "mcp", type, isSymlink, symlinkPath));
                }
            }
        }

        // Docs-Unterverzeichnisse
        Path docsDir = WORKSPACE.resolve("docs");
        if (Files.exists(docsDir)) {
            try (DirectoryStream<Path> subdirs = Files.newDirectoryStream(docsDir)) {
                for (Path subdir : subdirs) {
                    if (Files.isDirectory(subdir)) {
                        String category = subdir.getFileName().toString();
                        try (DirectoryStream<Path> entries = Files.newDirectoryStream(subdir, "*.md")) {
                            for (Path file : entries) {
                                docs.add(makeDocument(
                                        file,
                                        "docs/" + category + "/",
                                        category,
                                        "doc",
                                        false,
                                        null));
                            }
                        }
                    }
                }
            }
        }

        // Cluster, Memory, Reports, Skills
        for (String category : List.of("cluster", "memory", "reports", "skills")) {
            addMarkdownFiles(
                    docs,
                    WORKSPACE.resolve(category),
                    category + "/",
                    category,
                    "doc",
                    false,
                    false);
        }

        return docs;
    }

    private static String getDescription(Path mdFile) {
        try (BufferedReader reader = Files.newBufferedReader(mdFile, StandardCharsets.UTF_8)) {
            String firstLine = reader.readLine();
            if (firstLine == null) {
                firstLine = "";
            }
            firstLine = firstLine.strip();
            if (firstLine.startsWith("#")) {
                return firstLine.replaceFirst("^#+", "").strip();
            }
            return firstLine.length() > 50 ? firstLine.substring(0, 50) + "..." : firstLine;
        } catch (Exception e) {
            return "Dokumentation";
        }
    }

    private static String getMtime(Path mdFile) {
        try {
            FileTime fileTime = Files.getLastModifiedTime(mdFile);
            return DATE_FORMAT.format(Instant.ofEpochMilli(fileTime.toMillis()));
        } catch (Exception e) {
            return "2026-04-18";
        }
    }

    private static int updateDatabase(List<Map<String, Object>> docs) throws SQLException {
        int inserted = 0;
        try (Connection conn = DriverManager.getConnection(JDBC_URL);
             Statement statement = conn.createStatement()) {
            statement.executeUpdate("DELETE FROM documents WHERE category != 'config'");

            String sql = """
                    INSERT INTO documents
                    (name, path, category, description, type, has_symlink, symlink_path, last_update)
                    VALUES (?,?,?,?,?,?,?,?)
                    """;
            try (PreparedStatement prepared = conn.prepareStatement(sql)) {
                for (Map<String, Object> doc : docs) {
                    prepared.setObject(1, doc.get("name"));
                    prepared.setObject(2, doc.get("path"));
                    prepared.setObject(3, doc.get("category"));
                    prepared.setObject(4, doc.get("description"));
                    prepared.setObject(5, doc.get("type"));
                    prepared.setObject(6, doc.get("has_symlink"));
                    prepared.setObject(7, doc.get("symlink_path"));
                    prepared.setObject(8, doc.get("last_update"));
                    prepared.executeUpdate();
                    inserted++;
                }
            }
            conn.commit();
        }
        return inserted;
    }

    private static void exportAll() throws SQLException, IOException {
        String[] tables = {"documents", "skills", "symlinks"};

        try (Connection conn = DriverManager.getConnection(JDBC_URL);
             Statement statement = conn.createStatement()) {
            for (String table : tables) {
                List<String> columns = new ArrayList<>();
                List<List<Object>> rows = new ArrayList<>();

                try (ResultSet resultSet = statement.executeQuery("SELECT * FROM " + table)) {
                    ResultSetMetaData metadata = resultSet.getMetaData();
                    for (int i = 1; i <= metadata.getColumnCount(); i++) {
                        columns.add(metadata.getColumnLabel(i));
                    }

                    while (resultSet.next()) {
                        List<Object> row = new ArrayList<>();
                        for (int i = 1; i <= metadata.getColumnCount(); i++) {
                            row.add(resultSet.getObject(i));
                        }
                        rows.add(row);
                    }
                }

                List<Map<String, Object>> data = new ArrayList<>();
                for (List<Object> row : rows) {
                    Map<String, Object> item = new LinkedHashMap<>();
                    for (int i = 0; i < columns.size(); i++) {
                        item.put(columns.get(i), row.get(i));
                    }
                    data.add(item);
                }

                Path jsonPath = WORKSPACE.resolve("db_" + table + ".json");
                try (BufferedWriter writer = Files.newBufferedWriter(jsonPath, StandardCharsets.UTF_8)) {
                    writer.write(toJson(data, 0));
                }
                System.out.println("✅ " + jsonPath);

                Path csvPath = WORKSPACE.resolve("db_" + table + ".csv");
                try (BufferedWriter writer = Files.newBufferedWriter(csvPath, StandardCharsets.UTF_8)) {
                    writeCsvRow(writer, new ArrayList<>(columns));
                    for (List<Object> row : rows) {
                        writeCsvRow(writer, row);
                    }
                }
                System.out.println("✅ " + csvPath);
            }
        }
    }

    private static void writeCsvRow(BufferedWriter writer, List<?> fields) throws IOException {
        for (int i = 0; i < fields.size(); i++) {
            if (i > 0) {
                writer.write(',');
            }
            Object value = fields.get(i);
            String text = value == null ? "" : value instanceof byte[]
                    ? new String((byte[]) value, StandardCharsets.UTF_8)
                    : String.valueOf(value);

            boolean quote = text.indexOf(',') >= 0
                    || text.indexOf('"') >= 0
                    || text.indexOf('\n') >= 0
                    || text.indexOf('\r') >= 0;
            if (quote) {
                writer.write('"');
                writer.write(text.replace("\"", "\"\""));
                writer.write('"');
            } else {
                writer.write(text);
            }
        }
        writer.write("\r\n");
    }

    private static String toJson(Object value, int depth) {
        if (value == null) {
            return "null";
        }
        if (value instanceof String || value instanceof Character) {
            return quoteJson(String.valueOf(value));
        }
        if (value instanceof Number) {
            return value.toString();
        }
        if (value instanceof Boolean) {
            return value.toString();
        }
        if (value instanceof Map<?, ?> map) {
            if (map.isEmpty()) {
                return "{}";
            }
            StringBuilder result = new StringBuilder("{\n");
            int index = 0;
            for (Map.Entry<?, ?> entry : map.entrySet()) {
                result.append("  ".repeat(depth + 1))
                        .append(quoteJson(String.valueOf(entry.getKey())))
                        .append(": ")
                        .append(toJson(entry.getValue(), depth + 1));
                if (++index < map.size()) {
                    result.append(',');
                }
                result.append('\n');
            }
            return result.append("  ".repeat(depth)).append('}').toString();
        }
        if (value instanceof Iterable<?> iterable) {
            List<Object> items = new ArrayList<>();
            for (Object item : iterable) {
                items.add(item);
            }
            if (items.isEmpty()) {
                return "[]";
            }
            StringBuilder result = new StringBuilder("[\n");
            for (int i = 0; i < items.size(); i++) {
                result.append("  ".repeat(depth + 1))
                        .append(toJson(items.get(i), depth + 1));
                if (i + 1 < items.size()) {
                    result.append(',');
                }
                result.append('\n');
            }
            return result.append("  ".repeat(depth)).append(']').toString();
        }
        if (value instanceof byte[]) {
            return quoteJson(String.valueOf(value));
        }
        return quoteJson(String.valueOf(value));
    }

    private static String quoteJson(String value) {
        StringBuilder result = new StringBuilder("\"");
        for (int i = 0; i < value.length(); i++) {
            char c = value.charAt(i);
            switch (c) {
                case '"' -> result.append("\\\"");
                case '\\' -> result.append("\\\\");
                case '\b' -> result.append("\\b");
                case '\f' -> result.append("\\f");
                case '\n' -> result.append("\\n");
                case '\r' -> result.append("\\r");
                case '\t' -> result.append("\\t");
                default -> {
                    if (c < 0x20) {
                        result.append(String.format("\\u%04x", (int) c));
                    } else {
                        result.append(c);
                    }
                }
            }
        }
        return result.append('"').toString();
    }

    private static void main() throws Exception {
        System.out.println("=".repeat(60));
        System.out.println("DOCS.DB UPDATER");
        System.out.println("=".repeat(60));

        System.out.println("\n--- Scanne Dokumentationen ---");
        List<Map<String, Object>> docs = scanDocumentations();
        System.out.println("Gefunden: " + docs.size() + " Dokumente");

        System.out.println("\n--- Aktualisiere docs.db ---");
        int inserted = updateDatabase(docs);
        System.out.println("✅ " + inserted + " Dokumente in docs.db aktualisiert");

        System.out.println("\n--- Erstelle Exporte ---");
        exportAll();

        System.out.println("\n" + "=".repeat(60));
        System.out.println("DOCS.DB AKTUALISIERT");
        System.out.println("=".repeat(60));
    }

    public static void main(String[] args) throws Exception {
        main();
    }
}
