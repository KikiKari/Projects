// abstraction-provenance: {"artifact_sha256": "d5e9bb5cd20810baf9ebad67fad68ccbfe715fd1dbef05ccaa492ed7e312b94a", "source_sha256": "608898d3550bce910de6fb0858418c63a5929290a52ba93e7f19f6be370b8c25", "target_language": "java"}
// tree_indexer.py — portiert nach java
// Quelle: python, OpenClaw@gateway1:scripts/tree_indexer.py
// auch in: OpenClaw@gateway2:scripts/tree_indexer.py
// Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py

import java.io.BufferedWriter;
import java.io.ByteArrayOutputStream;
import java.io.IOException;
import java.io.InputStream;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.Paths;
import java.sql.Connection;
import java.sql.DriverManager;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.ResultSetMetaData;
import java.sql.SQLException;
import java.sql.Statement;
import java.time.Duration;
import java.util.ArrayList;
import java.util.List;
import java.util.concurrent.TimeUnit;
import java.util.regex.Matcher;
import java.util.regex.Pattern;

public class TreeIndexer {
    private static final Path WORKSPACE =
            Paths.get("/home/openclaw/.openclaw/workspace");
    private static final Path DB_DIR = WORKSPACE.resolve("db");
    private static final Pattern TREE_LINE =
            Pattern.compile("^[│ ]*[├└]── (.+)$");

    private Path dbPath;
    private Connection conn;

    public TreeIndexer() {
        this.dbPath = DB_DIR.resolve("tree.db");
        this.conn = null;
    }

    public Connection connect() throws SQLException {
        this.conn = DriverManager.getConnection("jdbc:sqlite:" + dbPath);
        return this.conn;
    }

    /**
     * Führt „tree -a -L {depth}“ aus und gibt die Ausgabe zurück.
     */
    public String runTree(String rootPath, int maxDepth) {
        Process process = null;
        try {
            process = new ProcessBuilder(
                    "tree", "-a", "-L", Integer.toString(maxDepth), rootPath)
                    .redirectError(ProcessBuilder.Redirect.DISCARD)
                    .start();

            Process runningProcess = process;
            ByteArrayOutputStream output = new ByteArrayOutputStream();
            Thread reader = new Thread(() -> {
                try (InputStream input = runningProcess.getInputStream()) {
                    input.transferTo(output);
                } catch (IOException ignored) {
                    // Die Prozessausgabe wird nur gelesen, um die Pipe zu leeren.
                }
            });
            reader.setDaemon(true);
            reader.start();

            if (!process.waitFor(Duration.ofSeconds(30))) {
                process.destroyForcibly();
                process.waitFor();
                reader.join();
                throw new IOException("Process timed out");
            }

            reader.join();
            return output.toString(StandardCharsets.UTF_8);
        } catch (Exception e) {
            if (process != null && process.isAlive()) {
                process.destroyForcibly();
            }
            System.out.println("❌ Fehler bei tree " + rootPath + ": " + e);
            return null;
        }
    }

    /**
     * Parst die tree-Ausgabe und extrahiert Einträge.
     */
    public List<Entry> parseTreeOutput(String treeOutput, String rootPath) {
        List<Entry> entries = new ArrayList<>();
        String stripped = treeOutput.strip();
        String[] lines = stripped.split("\n", -1);

        for (String line : lines) {
            Matcher match = TREE_LINE.matcher(line);
            if (match.matches()) {
                String name = match.group(1).strip();

                int depth = countOccurrences(line, "│")
                        + countOccurrences(line, "    ");

                String type;
                if (name.endsWith("/")) {
                    type = "directory";
                    name = name.substring(0, name.length() - 1);
                } else if (name.contains(" -> ")) {
                    type = "symlink";
                    name = name.split(" -> ", 2)[0];
                } else {
                    type = "file";
                }

                entries.add(new Entry(name, type, depth, line));
            }
        }

        return entries;
    }

    private static int countOccurrences(String value, String token) {
        int count = 0;
        int from = 0;
        int index;
        while ((index = value.indexOf(token, from)) >= 0) {
            count++;
            from = index + token.length();
        }
        return count;
    }

    /**
     * Speichert Einträge in tree.db.
     */
    public Long saveToDb(String rootPath, int maxDepth, List<Entry> entries)
            throws SQLException {
        Connection connection = connect();
        connection.setAutoCommit(false);

        int totalFiles = 0;
        int totalDirs = 0;
        int totalSymlinks = 0;

        for (Entry entry : entries) {
            switch (entry.type) {
                case "file":
                    totalFiles++;
                    break;
                case "directory":
                    totalDirs++;
                    break;
                case "symlink":
                    totalSymlinks++;
                    break;
                default:
                    break;
            }
        }

        long scanId;
        try (PreparedStatement statement = connection.prepareStatement(
                "INSERT INTO tree_scans "
                        + "(root_path, max_depth, total_files, total_dirs, total_symlinks) "
                        + "VALUES (?,?,?,?,?)")) {
            statement.setString(1, rootPath);
            statement.setInt(2, maxDepth);
            statement.setInt(3, totalFiles);
            statement.setInt(4, totalDirs);
            statement.setInt(5, totalSymlinks);
            statement.executeUpdate();
        }

        try (Statement statement = connection.createStatement();
             ResultSet result = statement.executeQuery("SELECT last_insert_rowid()")) {
            result.next();
            scanId = result.getLong(1);
        }

        try (PreparedStatement statement = connection.prepareStatement(
                "INSERT INTO tree_entries "
                        + "(root_path, relative_path, name, type, depth, parent_path, size) "
                        + "VALUES (?,?,?,?,?,?,0)")) {
            for (Entry entry : entries) {
                statement.setString(1, rootPath);
                statement.setString(2, entry.name);
                statement.setString(3, entry.name);
                statement.setString(4, entry.type);
                statement.setInt(5, entry.depth);
                statement.setString(6, rootPath);
                statement.executeUpdate();
            }
        }

        connection.commit();
        connection.setAutoCommit(true);
        System.out.println("✅ " + entries.size() + " Einträge gespeichert für " + rootPath);
        return scanId;
    }

    /**
     * Indexiert ein Verzeichnis vollständig.
     */
    public Long indexDirectory(String rootPath, int maxDepth) throws SQLException {
        System.out.println("\n--- Indexiere: " + rootPath + " (Depth: " + maxDepth + ") ---");
        String treeOutput = runTree(rootPath, maxDepth);

        if (treeOutput != null && !treeOutput.isEmpty()) {
            List<Entry> entries = parseTreeOutput(treeOutput, rootPath);
            if (!entries.isEmpty()) {
                return saveToDb(rootPath, maxDepth, entries);
            }
        }
        return null;
    }

    /**
     * Exportiert alle Tree-Einträge als CSV.
     */
    public Path exportCsv() throws SQLException, IOException {
        Connection connection = connect();
        try (Statement statement = connection.createStatement();
             ResultSet result = statement.executeQuery(
                     "SELECT * FROM tree_entries ORDER BY root_path, depth, name")) {
            QueryData data = readQueryData(result);

            if (data.rows.isEmpty()) {
                System.out.println("⚠️ Keine Tree-Daten vorhanden");
                return null;
            }

            Path csvPath = WORKSPACE.resolve("export_tree_all.csv");
            writeCsv(csvPath, data);
            System.out.println("✅ Tree CSV exportiert: " + csvPath
                    + " (" + data.rows.size() + " Einträge)");
            return csvPath;
        }
    }

    /**
     * Exportiert getrennt nach root_path.
     */
    public List<ExportResult> exportByRoot() throws SQLException, IOException {
        Connection connection = connect();
        List<String> roots = new ArrayList<>();

        try (Statement statement = connection.createStatement();
             ResultSet result = statement.executeQuery(
                     "SELECT DISTINCT root_path FROM tree_entries")) {
            while (result.next()) {
                roots.add(result.getString(1));
            }
        }

        List<ExportResult> exports = new ArrayList<>();
        for (String rootPath : roots) {
            String safeName = rootPath.replace("/", "_").replace(".", "");
            Path csvPath = WORKSPACE.resolve("export_tree" + safeName + ".csv");
            QueryData data;

            try (PreparedStatement statement = connection.prepareStatement(
                    "SELECT * FROM tree_entries WHERE root_path = ? ORDER BY depth, name")) {
                statement.setString(1, rootPath);
                try (ResultSet result = statement.executeQuery()) {
                    data = readQueryData(result);
                }
            }

            writeCsv(csvPath, data);
            exports.add(new ExportResult(rootPath, csvPath, data.rows.size()));
            System.out.println("✅ Export " + rootPath + ": " + csvPath
                    + " (" + data.rows.size() + " Einträge)");
        }

        return exports;
    }

    private static QueryData readQueryData(ResultSet result) throws SQLException {
        ResultSetMetaData metadata = result.getMetaData();
        int columnCount = metadata.getColumnCount();
        List<String> columns = new ArrayList<>(columnCount);

        for (int i = 1; i <= columnCount; i++) {
            columns.add(metadata.getColumnName(i));
        }

        List<Object[]> rows = new ArrayList<>();
        while (result.next()) {
            Object[] row = new Object[columnCount];
            for (int i = 1; i <= columnCount; i++) {
                row[i - 1] = result.getObject(i);
            }
            rows.add(row);
        }
        return new QueryData(columns, rows);
    }

    private static void writeCsv(Path path, QueryData data) throws IOException {
        try (BufferedWriter writer = Files.newBufferedWriter(path, StandardCharsets.UTF_8)) {
            writeCsvRow(writer, data.columns.toArray());
            for (Object[] row : data.rows) {
                writeCsvRow(writer, row);
            }
        }
    }

    private static void writeCsvRow(BufferedWriter writer, Object[] values) throws IOException {
        for (int i = 0; i < values.length; i++) {
            if (i > 0) {
                writer.write(',');
            }

            Object value = values[i];
            String text = value == null ? "" : value.toString();
            boolean quote = text.contains(",") || text.contains("\"")
                    || text.contains("\r") || text.contains("\n");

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

    public static void main(String[] args) throws Exception {
        System.out.println("=".repeat(60));
        System.out.println("TREE INDEXER");
        System.out.println("=".repeat(60));

        TreeIndexer indexer = new TreeIndexer();

        // 1. /home/openclaw/ mit Tiefe 3
        indexer.indexDirectory("/home/openclaw/", 3);

        // 2. Workspace mit Tiefe 6
        indexer.indexDirectory("/home/openclaw/.openclaw/workspace/", 6);

        // Exporte erstellen
        System.out.println("\n--- Exporte ---");
        indexer.exportCsv();
        indexer.exportByRoot();

        System.out.println("\n" + "=".repeat(60));
        System.out.println("TREE INDEXIERUNG ABGESCHLOSSEN");
        System.out.println("=".repeat(60));
    }

    public static class Entry {
        public final String name;
        public final String type;
        public final int depth;
        public final String line;

        public Entry(String name, String type, int depth, String line) {
            this.name = name;
            this.type = type;
            this.depth = depth;
            this.line = line;
        }
    }

    public static class ExportResult {
        public final String rootPath;
        public final Path csvPath;
        public final int rowCount;

        public ExportResult(String rootPath, Path csvPath, int rowCount) {
            this.rootPath = rootPath;
            this.csvPath = csvPath;
            this.rowCount = rowCount;
        }
    }

    private static class QueryData {
        private final List<String> columns;
        private final List<Object[]> rows;

        private QueryData(List<String> columns, List<Object[]> rows) {
            this.columns = columns;
            this.rows = rows;
        }
    }
}
