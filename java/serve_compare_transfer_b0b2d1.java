// abstraction-provenance: {"artifact_sha256": "5486f8b2cb08d23051a4d1207a110df0192199f6594bffeaa0385509b2bf8b8d", "source_sha256": "b0b2d14634c78d492d814989a9bf887ffef50ac058176565e0d55191bb8ac787", "target_language": "java"}
// serve_compare_transfer.sh — portiert nach java
// Quelle: shell, OpenClaw@gateway2:scripts/serve_compare_transfer.sh
// Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

import java.io.*;
import java.nio.file.*;
import java.util.*;
import java.util.stream.Collectors;
import java.net.InetSocketAddress;
import com.sun.net.httpserver.HttpServer;
import com.sun.net.httpserver.HttpHandler;
import com.sun.net.httpserver.HttpExchange;

public class ServeCompareTransfer {
    private static final String COMPARE_DIR = "/home/openclaw/.openclaw/workspace/vscode/compare";
    private static final String TRANSFER_DIR = "/home/openclaw/.openclaw/workspace/vscode/compare/transfer";
    private static final String HOST_IP = "89.58.15.220";
    private static final int PORT = 80;
    
    public static void main(String[] args) throws Exception {
        Path compareDirPath = Paths.get(COMPARE_DIR);
        Path selfPath = Paths.get(ServeCompareTransfer.class.getProtectionDomain()
                .getCodeSource().getLocation().toURI()).resolve("ServeCompareTransfer.class");
        
        // Finde alle Dateien im Verzeichnis, außer sich selbst
        List<Path> files = Files.walk(compareDirPath, 1)
                .filter(Files::isRegularFile)
                .filter(path -> !path.equals(selfPath))
                .sorted()
                .collect(Collectors.toList());
        
        if (files.isEmpty()) {
            System.out.println("Keine Dateien in " + COMPARE_DIR + " gefunden.");
            System.exit(1);
        }
        
        System.out.println();
        System.out.println("Bereitgestellte Dateien aus " + COMPARE_DIR + ":");
        for (Path src : files) {
            System.out.println("- " + src.getFileName());
        }
        
        System.out.println();
        System.out.println("Copy/Paste auf anderem Gateway (Download nach " + TRANSFER_DIR + "):");
        for (Path src : files) {
            String file = src.getFileName().toString();
            System.out.println("curl -fL --retry 3 --connect-timeout 10 -o " + 
                    TRANSFER_DIR + "/" + file + " http://" + HOST_IP + ":" + PORT + "/" + file);
        }
        
        System.out.println();
        System.out.println("Server auf Port " + PORT + " aktiv. Beenden mit STRG+C.");
        System.out.println();
        
        // Starte HTTP-Server
        HttpServer server = HttpServer.create(new InetSocketAddress("0.0.0.0", PORT), 0);
        server.createContext("/", new FileHandler(compareDirPath));
        server.setExecutor(null);
        server.start();
    }
    
    static class FileHandler implements HttpHandler {
        private final Path baseDir;
        
        public FileHandler(Path baseDir) {
            this.baseDir = baseDir;
        }
        
        @Override
        public void handle(HttpExchange exchange) throws IOException {
            try {
                String requestPath = exchange.getRequestURI().getPath();
                if (requestPath.startsWith("/")) {
                    requestPath = requestPath.substring(1);
                }
                
                Path filePath = baseDir.resolve(requestPath).normalize();
                
                // Sicherheitscheck: Stelle sicher, dass der Pfad innerhalb des Basisverzeichnisses bleibt
                if (!filePath.startsWith(baseDir)) {
                    exchange.sendResponseHeaders(403, -1);
                    return;
                }
                
                if (Files.exists(filePath) && Files.isRegularFile(filePath)) {
                    byte[] fileContent = Files.readAllBytes(filePath);
                    exchange.getResponseHeaders().set("Content-Type", "application/octet-stream");
                    exchange.sendResponseHeaders(200, fileContent.length);
                    try (OutputStream os = exchange.getResponseBody()) {
                        os.write(fileContent);
                    }
                } else {
                    exchange.sendResponseHeaders(404, -1);
                }
            } catch (Exception e) {
                exchange.sendResponseHeaders(500, -1);
            } finally {
                exchange.close();
            }
        }
    }
}
