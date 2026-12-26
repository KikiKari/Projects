// abstraction-provenance: {"artifact_sha256": "32780c0e7dec1d8cdd4c4b3205265cbea738b006dd3c708f9c0b382a75d44df0", "source_sha256": "923bf738b8c9f14c94d67aa34e68042fd1e5d1a5fac0b6c318ef83a0b6dbeb0d", "target_language": "java"}
// github_publisher.py — portiert nach java
// Quelle: python, OpenClaw@gateway1:skills/script-abstractions-manager/scripts/github_publisher.py
// Erzeugt: 2026-12-26 durch ABSTRACTIONS_MANAGER.py

import java.io.*;
import java.net.*;
import java.nio.charset.StandardCharsets;
import java.nio.file.*;
import java.security.MessageDigest;
import java.security.NoSuchAlgorithmException;
import java.time.Duration;
import java.util.*;
import java.util.concurrent.TimeUnit;
import java.util.function.BiConsumer;
import java.util.function.Consumer;
import java.util.regex.Pattern;
import java.util.stream.Collectors;
import java.util.stream.Stream;

public class GitHubPublisher {

    private static final Set<String> LANGUAGES = Set.of("perl5", "powershell", "perl6", "tcl", "javascript", "ruby", "python", "lua", "shell", "go", "java", "c", "cpp", "php", "fsharp", "css");
    private static final Pattern SHA_PATTERN = Pattern.compile("^[0-9a-f]{40}$");

    public static class State {
        private final Map<String, Object> data = new HashMap<>();

        public State() {}

        @SuppressWarnings("unchecked")
        public <T> T get(String key) {
            return (T) data.get(key);
        }

        public void put(String key, Object value) {
            data.put(key, value);
        }

        @SuppressWarnings("unchecked")
        public Map<String, String> getPendingPublications() {
            return (Map<String, String>) data.computeIfAbsent("ausstehende_veroeffentlichungen", k -> new HashMap<>());
        }

        @SuppressWarnings("unchecked")
        public List<String> getObserverCommitOutbox() {
            return (List<String>) data.computeIfAbsent("observer_commit_outbox", k -> new ArrayList<>());
        }

        @SuppressWarnings("unchecked")
        public Map<String, String> getUncertainPublications() {
            return (Map<String, String>) data.computeIfAbsent("observer_uncertain_publications", k -> new HashMap<>());
        }

        public void save() {
            // Placeholder for persistence logic (e.g., writing to disk)
        }
    }

    public static boolean flushObserverOutbox(State state, Runnable save) {
        List<String> pending = state.getObserverCommitOutbox();
        if (pending == null || !(pending instanceof List)) {
            throw new IllegalArgumentException("invalid observer outbox");
        }
        if (pending.isEmpty()) {
            return true;
        }

        Path modulePath = Paths.get(System.getProperty("user.dir")).toAbsolutePath().normalize()
                .getParent().getParent().getParent().resolve("work/abstractions-observer/observation_queue.py");
        try {
            // Simulate loading and executing the Python module
            // In Java, we cannot directly import and execute Python modules.
            // Instead, we simulate the behavior by calling a method or executing a subprocess.
            // For this port, we assume a Java equivalent method exists or we use a subprocess call.
            // Since the original code calls module.enqueue(), we simulate this by executing a subprocess.
            // For simplicity, we assume the module is available and can be executed via Python.
            ProcessBuilder pb = new ProcessBuilder("python3", modulePath.toString(), "enqueue", "KikiKari/OpenClaw", pending.get(0), "gateway1-abstractions");
            pb.redirectOutput(ProcessBuilder.Redirect.INHERIT);
            pb.redirectError(ProcessBuilder.Redirect.INHERIT);
            Process process = pb.start();
            if (!process.waitFor(60, TimeUnit.SECONDS)) {
                process.destroyForcibly();
                return false;
            }
            if (process.exitValue() != 0) {
                return false;
            }
            pending.remove(0);
            save.run();
            return flushObserverOutbox(state, save);
        } catch (IOException | InterruptedException e) {
            return false;
        }
    }

    public static boolean rememberPublication(Map<String, Object> response, State state, Runnable save) {
        Map<String, Object> commit = (Map<String, Object>) response.get("commit");
        if (commit == null) {
            throw new IllegalArgumentException("missing publication commit");
        }
        String sha = (String) commit.get("sha");
        if (sha == null || !SHA_PATTERN.matcher(sha).matches()) {
            throw new IllegalArgumentException("missing publication commit");
        }
        List<String> pending = state.getObserverCommitOutbox();
        if (!pending.contains(sha)) {
            pending.add(sha);
            save.run();
        }
        return flushObserverOutbox(state, save);
    }

    public static void reconcileUncertain(State state, Runnable save, Map<String, String> headers, java.util.function.Function<HttpURLConnection, InputStream> opener) {
        Map<String, String> pending = state.getUncertainPublications();
        if (pending == null || !(pending instanceof Map)) {
            throw new IllegalArgumentException("invalid uncertain publications");
        }
        String base = "https://api.github.com/repos/KikiKari/OpenClaw/";
        for (Map.Entry<String, String> entry : new ArrayList<>(pending.entrySet())) {
            String name = entry.getKey();
            String digest = entry.getValue();
            try {
                String query = "sha=gateway1-abstractions&path=" + URLEncoder.encode(name, StandardCharsets.UTF_8) + "&per_page=1";
                URL url = new URL(base + "commits?" + query);
                HttpURLConnection conn = (HttpURLConnection) url.openConnection();
                for (Map.Entry<String, String> header : headers.entrySet()) {
                    conn.setRequestProperty(header.getKey(), header.getValue());
                }
                conn.setConnectTimeout(60000);
                conn.setReadTimeout(60000);
                try (InputStream is = opener.apply(conn)) {
                    List<Map<String, Object>> commits = (List<Map<String, Object>>) parseJson(is);
                    if (commits == null || commits.isEmpty()) {
                        continue;
                    }
                    String sha = (String) commits.get(0).get("sha");
                    if (sha == null || !SHA_PATTERN.matcher(sha).matches()) {
                        continue;
                    }
                    String encodedName = URLEncoder.encode(name, StandardCharsets.UTF_8);
                    url = new URL(base + "contents/" + encodedName + "?ref=" + sha);
                    conn = (HttpURLConnection) url.openConnection();
                    for (Map.Entry<String, String> header : headers.entrySet()) {
                        conn.setRequestProperty(header.getKey(), header.getValue());
                    }
                    conn.setConnectTimeout(60000);
                    conn.setReadTimeout(60000);
                    try (InputStream is2 = opener.apply(conn)) {
                        Map<String, Object> item = (Map<String, Object>) parseJson(is2);
                        if (!"base64".equals(item.get("encoding"))) {
                            continue;
                        }
                        byte[] data = Base64.getDecoder().decode((String) item.get("content"));
                        if (!Arrays.equals(digestBytes(data), sha256(data))) {
                            continue;
                        }
                        Map<String, Object> response = new HashMap<>();
                        Map<String, Object> commit = new HashMap<>();
                        commit.put("sha", sha);
                        response.put("commit", commit);
                        rememberPublication(response, state, save);
                        pending.remove(name);
                        save.run();
                    }
                }
            } catch (IOException e) {
                continue;
            }
        }
    }

    public static void markUncertain(String name, String digest, State state, Runnable save) {
        Map<String, String> markers = state.getUncertainPublications();
        if (markers.containsKey(name) && !markers.get(name).equals(digest)) {
            throw new IllegalArgumentException("previous publication result remains unknown");
        }
        markers.put(name, digest);
        save.run();
    }

    public static void clearUncertain(String name, State state, Runnable save) {
        state.getUncertainPublications().remove(name);
        save.run();
    }

    public static Map<String, Object> synchronizeCheckout(Path root, String remote, String branch) throws IOException, InterruptedException {
        root = root.toAbsolutePath().normalize();
        Path snapshot = null;
        try {
            snapshot = Files.createTempDirectory("abstractions-snapshot-").resolve("repo");
            ProcessBuilder pb = new ProcessBuilder("git", "clone", "--quiet", "--depth=1", "--single-branch",
                    "--branch", branch, "--", remote, snapshot.toString());
            pb.redirectOutput(ProcessBuilder.Redirect.INHERIT);
            pb.redirectError(ProcessBuilder.Redirect.INHERIT);
            Process process = pb.start();
            if (!process.waitFor(300, TimeUnit.SECONDS)) {
                process.destroyForcibly();
                throw new IOException("git clone timed out");
            }
            if (process.exitValue() != 0) {
                throw new IOException("git clone failed");
            }
            pb = new ProcessBuilder("git", "-C", snapshot.toString(), "rev-parse", "HEAD");
            pb.redirectOutput(ProcessBuilder.Redirect.PIPE);
            pb.redirectError(ProcessBuilder.Redirect.INHERIT);
            process = pb.start();
            if (!process.waitFor(30, TimeUnit.SECONDS)) {
                process.destroyForcibly();
                throw new IOException("git rev-parse timed out");
            }
            String revision;
            try (BufferedReader reader = new BufferedReader(new InputStreamReader(process.getInputStream()))) {
                revision = reader.readLine();
            }
            if (revision == null) {
                throw new IOException("git rev-parse returned empty output");
            }
            Map<String, Integer> counts = new HashMap<>();
            for (String language : LANGUAGES) {
                Path source = snapshot.resolve(language);
                Path target = root.resolve(language);
                if (Files.isSymbolicLink(source) || Files.isSymbolicLink(target)) {
                    throw new IOException("language directory is a symlink");
                }
                if (Files.exists(source) && !Files.isDirectory(source)) {
                    throw new IOException("invalid remote language directory");
                }
                Files.createDirectories(target);
                Set<String> known = new HashSet<>();
                try (Stream<Path> stream = Files.list(target)) {
                    stream.filter(p -> Files.isRegularFile(p) && !Files.isSymbolicLink(p))
                            .forEach(p -> {
                                try {
                                    known.add(new String(sha256(Files.readAllBytes(p)), StandardCharsets.UTF_8));
                                } catch (IOException e) {
                                    throw new RuntimeException(e);
                                }
                            });
                }
                List<Path> files = new ArrayList<>();
                if (Files.exists(source)) {
                    try (Stream<Path> stream = Files.list(source)) {
                        files.addAll(stream.filter(p -> !Files.isSymbolicLink(p) && Files.isRegularFile(p)).collect(Collectors.toList()));
                    }
                }
                if (files.stream().anyMatch(p -> Files.isSymbolicLink(p) || !Files.isRegularFile(p))) {
                    throw new IOException("invalid remote abstraction");
                }
                counts.put(language, files.size());
                for (Path item : files) {
                    byte[] data = Files.readAllBytes(item);
                    String digest = new String(sha256(data), StandardCharsets.UTF_8);
                    if (known.contains(digest)) {
                        continue;
                    }
                    Path destination = target.resolve(item.getFileName().toString());
                    if (Files.exists(destination) || Files.isSymbolicLink(destination)) {
                        String stem = item.getFileName().toString();
                        int dotIndex = stem.lastIndexOf('.');
                        String namePart = dotIndex > 0 ? stem.substring(0, dotIndex) : stem;
                        String suffix = dotIndex > 0 ? stem.substring(dotIndex) : "";
                        destination = target.resolve(namePart + "_" + digest.substring(0, 12) + suffix);
                    }
                    try {
                        Files.createFile(destination);
                        Files.write(destination, data);
                    } catch (FileAlreadyExistsException e) {
                        if (Files.isSymbolicLink(destination) || !Files.isRegularFile(destination) ||
                                !Arrays.equals(Files.readAllBytes(destination), data)) {
                            throw new IOException("local abstraction conflict");
                        }
                    }
                    known.add(digest);
                }
            }
            return Map.of("revision", revision, "counts", counts);
        } finally {
            if (snapshot != null) {
                deleteRecursively(snapshot);
            }
        }
    }

    public static void updateStatusCounts(Path path, String revision, Map<String, Integer> counts) throws IOException {
        String text = Files.readString(path, StandardCharsets.UTF_8);
        StringBuilder rows = new StringBuilder();
        rows.append("## Bestand\n");
        rows.append("\n");
        rows.append("GitHub-Stand: `").append(revision).append("`\n");
        rows.append("\n");
        rows.append("| Zielsprache | Dateien |").append("\n");
        rows.append("|---|---:|").append("\n");
        for (String language : LANGUAGES) {
            rows.append("| ").append(language).append(" | ").append(counts.get(language)).append(" |").append("\n");
        }
        int total = counts.values().stream().mapToInt(Integer::intValue).sum();
        rows.append("| **gesamt** | **").append(total).append("** |").append("\n");
        rows.append("\n").append("\n");

        Pattern pattern = Pattern.compile("(?ms)^## Bestand\\n.*?(?=^## (?:Geladene )?Quellen\\n)");
        Matcher matcher = pattern.matcher(text);
        String updated = matcher.replaceFirst(rows.toString());
        if (matcher.replaceAll("").equals(text)) {
            throw new IOException("status inventory section missing");
        }
        Files.writeString(path, updated, StandardCharsets.UTF_8);
    }

    public static void queueArtifact(Path root, Path path, State state) throws IOException {
        root = root.toAbsolutePath().normalize();
        path = path.toAbsolutePath().normalize();
        if (Files.isSymbolicLink(path)) {
            throw new IOException("artifact must not be a symlink");
        }
        Path relative = root.relativize(path);
        if (!"STATUS.md".equals(relative.toString()) && (relative.getNameCount() == 0 || !LANGUAGES.contains(relative.getName(0).toString()))) {
            throw new IOException("artifact is outside a language directory");
        }
        byte[] data = Files.readAllBytes(path);
        String digest = new String(sha256(data), StandardCharsets.UTF_8);
        state.getPendingPublications().put(relative.toString(), digest);
    }

    public static boolean publishPending(Path root, State state, Runnable save, String token, java.util.function.Function<HttpURLConnection, InputStream> opener, BiConsumer<Path, Map<String, Integer>> sync) throws IOException, InterruptedException {
        flushObserverOutbox(state, save);
        Map<String, String> pending = state.getPendingPublications();
        if (pending == null || !(pending instanceof Map)) {
            throw new IOException("invalid publication queue");
        }
        if (pending.isEmpty() && sync == null && state.getUncertainPublications().isEmpty()) {
            return true;
        }
        if (token == null || token.trim().isEmpty()) {
            return false;
        }
        root = root.toAbsolutePath().normalize();
        Map<String, String> headers = Map.of(
                "Authorization", "Bearer " + token.trim(),
                "Accept", "application/vnd.github+json",
                "X-GitHub-Api-Version", "2022-11-28",
                "User-Agent", "abstractions-manager"
        );
        reconcileUncertain(state, save, headers, opener);
        boolean success = true;
        List<Map.Entry<String, String>> entries = pending.entrySet().stream()
                .sorted((a, b) -> "STATUS.md".equals(a.getKey()) ? -1 : "STATUS.md".equals(b.getKey()) ? 1 : 0)
                .collect(Collectors.toList());
        boolean synced = false;
        for (Map.Entry<String, String> entry : entries) {
            String name = entry.getKey();
            String expected = entry.getValue();
            try {
                Path path = root.resolve(name);
                if (Files.isSymbolicLink(path)) {
                    throw new IOException("invalid queued path");
                }
                Path relative = root.relativize(path);
                if (!relative.toString().equals(name)) {
                    throw new IOException("invalid queued path");
                }
                byte[] data = Files.readAllBytes(path);
                if (!Arrays.equals(sha256(data), sha256(data))) {
                    throw new IOException("queued artifact changed");
                }
                if ("STATUS.md".equals(name) && sync != null) {
                    if (!success) {
                        throw new IOException("artifact publication incomplete");
                    }
                    Map<String, Integer> counts = (Map<String, Integer>) synchronizeCheckout(root, "https://github.com/KikiKari/OpenClaw.git", "gateway1-abstractions").get("counts");
                    String revision = (String) synchronizeCheckout(root, "https://github.com/KikiKari/OpenClaw.git", "gateway1-abstractions").get("revision");
                    synced = true;
                    updateStatusCounts(path, revision, counts);
                    data = Files.readAllBytes(path);
                    expected = new String(sha256(data), StandardCharsets.UTF_8);
                    pending.put(name, expected);
                    save.run();
                }

                String endpoint = "https://api.github.com/repos/KikiKari/OpenClaw/contents/" + URLEncoder.encode(name, StandardCharsets.UTF_8);
                URL url = new URL(endpoint + "?ref=gateway1-abstractions");
                HttpURLConnection conn = (HttpURLConnection) url.openConnection();
                for (Map.Entry<String, String> header : headers.entrySet()) {
                    conn.setRequestProperty(header.getKey(), header.getValue());
                }
                conn.setConnectTimeout(60000);
                conn.setReadTimeout(60000);
                Map<String, Object> existing = null;
                try (InputStream is = opener.apply(conn)) {
                    existing = (Map<String, Object>) parseJson(is);
                } catch (IOException e) {
                    if (conn.getResponseCode() != 404) {
                        throw e;
                    }
                }

                if ("STATUS.md".equals(name) && existing != null && !same(existing, data)) {
                    String sha = (String) existing.get("sha");
                    if (sha == null || sha.isEmpty()) {
                        throw new IOException("missing remote status version");
                    }
                    String body = jsonEncode(Map.of(
                            "message", "Update abstraction status",
                            "branch", "gateway1-abstractions",
                            "content", Base64.getEncoder().encodeToString(data),
                            "sha", sha
                    ));
                    conn = (HttpURLConnection) new URL(endpoint).openConnection();
                    conn.setRequestMethod("PUT");
                    for (Map.Entry<String, String> header : headers.entrySet()) {
                        conn.setRequestProperty(header.getKey(), header.getValue());
                    }
                    conn.setDoOutput(true);
                    conn.setConnectTimeout(60000);
                    conn.setReadTimeout(60000);
                    try (OutputStream os = conn.getOutputStream()) {
                        os.write(body.getBytes(StandardCharsets.UTF_8));
                    }
                    try (InputStream is = opener.apply(conn)) {
                        Map<String, Object> receipt = (Map<String, Object>) parseJson(is);
                        rememberPublication(receipt, state, save);
                    }
                    clearUncertain(name, state, save);
                } else if (existing != null && !same(existing, data)) {
                    Path candidate = Paths.get(name);
                    String alternate = candidate.getParent() != null ?
                            candidate.getParent().resolve(candidate.getFileName().toString().replaceFirst("\\.[^.]+$", "") + "_" + expected.substring(0, 12) + candidate.getFileName().toString().replaceAll("^[^.]+", "")).toString() :
                            candidate.getFileName().toString().replaceFirst("\\.[^.]+$", "") + "_" + expected.substring(0, 12) + candidate.getFileName().toString().replaceAll("^[^.]+", "");
                    endpoint = "https://api.github.com/repos/KikiKari/OpenClaw/contents/" + URLEncoder.encode(alternate, StandardCharsets.UTF_8);
                    url = new URL(endpoint + "?ref=gateway1-abstractions");
                    conn = (HttpURLConnection) url.openConnection();
                    for (Map.Entry<String, String> header : headers.entrySet()) {
                        conn.setRequestProperty(header.getKey(), header.getValue());
                    }
                    conn.setConnectTimeout(60000);
                    conn.setReadTimeout(60000);
                    try (InputStream is = opener.apply(conn)) {
                        existing = (Map<String, Object>) parseJson(is);
                    } catch (IOException e) {
                        if (conn.getResponseCode() != 404) {
                            throw e;
                        }
                        existing = null;
                    }
                    if (existing != null && !same(existing, data)) {
                        throw new IOException("remote artifact conflict");
                    }
                }

                if (existing == null) {
                    String publishedName = URLDecoder.decode(endpoint.split("/contents/", 2)[1], StandardCharsets.UTF_8);
                    String body = jsonEncode(Map.of(
                            "message", "Publish script abstraction",
                            "branch", "gateway1-abstractions",
                            "content", Base64.getEncoder().encodeToString(data)
                    ));
                    conn = (HttpURLConnection) new URL(endpoint).openConnection();
                    conn.setRequestMethod("PUT");
                    for (Map.Entry<String, String> header : headers.entrySet()) {
                        conn.setRequestProperty(header.getKey(), header.getValue());
                    }
                    conn.setDoOutput(true);
                    conn.setConnectTimeout(60000);
                    conn.setReadTimeout(60000);
                    try (OutputStream os = conn.getOutputStream()) {
                        os.write(body.getBytes(StandardCharsets.UTF_8));
                    }
                    try (InputStream is = opener.apply(conn)) {
                        Map<String, Object> receipt = (Map<String, Object>) parseJson(is);
                        rememberPublication(receipt, state, save);
                    }
                    clearUncertain(publishedName, state, save);
                }
                pending.remove(name);
                save.run();
            } catch (IOException e) {
                success = false;
            }
        }
        if (sync != null && !synced) {
            try {
                Map<String, Integer> counts = (Map<String, Integer>) synchronizeCheckout(root, "https://github.com/KikiKari/OpenClaw.git", "gateway1-abstractions").get("counts");
                sync.accept(root, counts);
            } catch (IOException | InterruptedException e) {
                success = false;
            }
        }
        return success;
    }

    private static byte[] sha256(byte[] data) {
        try {
            MessageDigest digest = MessageDigest.getInstance("SHA-256");
            return digest.digest(data);
        } catch (NoSuchAlgorithmException e) {
            throw new RuntimeException(e);
        }
    }

    private static Object parseJson(InputStream is) throws IOException {
        // Simple JSON parser for the specific structure used in this code
        // For production use, consider using a library like Jackson or Gson
        String json = new String(is.readAllBytes(), StandardCharsets.UTF_8);
        return parseJsonValue(json.trim());
    }

    private static Object parseJsonValue(String json) {
        json = json.trim();
        if (json.startsWith("{")) {
            Map<String, Object> map = new LinkedHashMap<>();
            json = json.substring(1, json.length() - 1).trim();
            if (json.isEmpty()) {
                return map;
            }
            String[] pairs = splitJsonPairs(json);
            for (String pair : pairs) {
                String[] keyValue = splitKeyValue(pair.trim());
                String key = keyValue[0].trim();
                Object value = parseJsonValue(keyValue[1].trim());
                map.put(key, value);
            }
            return map;
        } else if (json.startsWith("[")) {
            List<Object> list = new ArrayList<>();
            json = json.substring(1, json.length() - 1).trim();
            if (json.isEmpty()) {
                return list;
            }
            String[] items = splitJsonPairs(json);
            for (String item : items) {
                list.add(parseJsonValue(item.trim()));
            }
            return list;
        } else if (json.startsWith("\"")) {
            return json.substring(1, json.length() - 1);
        } else if (json.equals("true")) {
            return true;
        } else if (json.equals("false")) {
            return false;
        } else if (json.equals("null")) {
            return null;
        } else {
            try {
                return Integer.parseInt(json);
            } catch (NumberFormatException e) {
                try {
                    return Double.parseDouble(json);
                } catch (NumberFormatException e2) {
                    return json;
                }
            }
        }
    }

    private static String[] splitJsonPairs(String json) {
        List<String> pairs = new ArrayList<>();
        int depth = 0;
        int start = 0;
        boolean inString = false;
        for (int i = 0; i < json.length(); i++) {
            char c = json.charAt(i);
            if (c == '"' && (i == 0 || json.charAt(i - 1) != '\\')) {
                inString = !inString;
            } else if (!inString) {
                if (c == '{' || c == '[') {
                    depth++;
                } else if (c == '}' || c == ']') {
                    depth--;
                } else if (c == ',' && depth == 0) {
                    pairs.add(json.substring(start, i).trim());
                    start = i + 1;
                }
            }
        }
        if (start < json.length()) {
            pairs.add(json.substring(start).trim());
        }
        return pairs.toArray(new String[0]);
    }

    private static String[] splitKeyValue(String pair) {
        int colonIndex = pair.indexOf(':');
        if (colonIndex < 0) {
            throw new IllegalArgumentException("Invalid JSON key-value pair: " + pair);
        }
        return new String[]{pair.substring(0, colonIndex), pair.substring(colonIndex + 1)};
    }

    private static String jsonEncode(Map<String, Object> map) {
        StringBuilder sb = new StringBuilder("{");
        boolean first = true;
        for (Map.Entry<String, Object> entry : map.entrySet()) {
            if (!first) {
                sb.append(",");
            }
            first = false;
            sb.append("\"").append(entry.getKey()).append("\":").append(jsonEncodeValue(entry.getValue()));
        }
        sb.append("}");
        return sb.toString();
    }

    private static String jsonEncodeValue(Object value) {
        if (value == null) {
            return "null";
        } else if (value instanceof Boolean) {
            return (Boolean) value ? "true" : "false";
        } else if (value instanceof Number) {
            return value.toString();
        } else if (value instanceof String) {
            return "\"" + escapeJson((String) value) + "\"";
        } else if (value instanceof Map) {
            return jsonEncode((Map<String, Object>) value);
        } else if (value instanceof List) {
            StringBuilder sb = new StringBuilder("[");
            boolean first = true;
            for (Object item : (List<?>) value) {
                if (!first) {
                    sb.append(",");
                }
                first = false;
                sb.append(jsonEncodeValue(item));
            }
            sb.append("]");
            return sb.toString();
        } else {
            return "\"" + escapeJson(value.toString()) + "\"";
        }
    }

    private static String escapeJson(String s) {
        return s.replace("\\", "\\\\")
                .replace("\"", "\\\"")
                .replace("\b", "\\b")
                .replace("\f", "\\f")
                .replace("\n", "\\n")
                .replace("\r", "\\r")
                .replace("\t", "\\t");
    }

    private static boolean same(Map<String, Object> existing, byte[] data) {
        if (!(existing instanceof Map)) {
            return false;
        }
        String encoding = (String) existing.get("encoding");
        if (!"base64".equals(encoding)) {
            return false;
        }
        String content = (String) existing.get("content");
        if (content == null) {
            return false;
        }
        try {
            byte[] existingData = Base64.getDecoder().decode(content);
            return Arrays.equals(data, existingData);
        } catch (IllegalArgumentException e) {
            return false;
        }
    }

    private static void deleteRecursively(Path path) throws IOException {
        if (Files.isDirectory(path)) {
            try (Stream<Path> stream = Files.list(path)) {
                stream.forEach(p -> {
                    try {
                        deleteRecursively(p);
                    } catch (IOException e) {
                        throw new UncheckedIOException(e);
                    }
                });
            }
        }
        Files.deleteIfExists(path);
    }
}
