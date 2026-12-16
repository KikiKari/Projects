// abstraction-provenance: {"artifact_sha256": "282d17dd324defb8b8f76eca65e94a0f6783b3768187b7986499f3032fd32a55", "source_sha256": "4557114fc136c3240a55751a5790e051212e1e8b1c6e659b65b474a2cc2aff14", "target_language": "java"}
// update_readme_stats.py — portiert nach java
// Quelle: python, OpenClaw@main:scripts/update_readme_stats.py
// Erzeugt: 2026-12-16 durch ABSTRACTIONS_MANAGER.py

import java.io.*;
import java.net.*;
import java.nio.charset.StandardCharsets;
import java.util.*;
import java.util.regex.*;

public class UpdateReadmeStats {

    private static final String API_BASE = "https://clawhub.ai/api/v1";
    private static final String TOKEN = System.getenv().getOrDefault("CLAWHUB_TOKEN", "");

    private static final List<Map.Entry<String, String>> SKILLS = Arrays.asList(
        new AbstractMap.SimpleEntry<>("Cluster Gateway", "cluster-gateway"),
        new AbstractMap.SimpleEntry<>("MCP Tool Utils", "mcp-tool-utils"),
        new AbstractMap.SimpleEntry<>("Reports Creator", "reports-creator"),
        new AbstractMap.SimpleEntry<>("Relay Node", "relay-node"),
        new AbstractMap.SimpleEntry<>("JSON Utils", "json-utils"),
        new AbstractMap.SimpleEntry<>("Log Collector", "log-collector"),
        new AbstractMap.SimpleEntry<>("TikTok Live Monitor", "tiktok-live-monitor"),
        new AbstractMap.SimpleEntry<>("Doc Scraper", "doc-scraper"),
        new AbstractMap.SimpleEntry<>("Workspace Database Manager", "workspace-database-manager"),
        new AbstractMap.SimpleEntry<>("Scripting Utils", "scripting-utils")
    );

    static class SkillStats {
        int downloads;
        String version;
        String security;

        SkillStats(int downloads, String version, String security) {
            this.downloads = downloads;
            this.version = version;
            this.security = security;
        }
    }

    private static String fetchSkill(String slug) throws IOException {
        String url = API_BASE + "/skills/" + slug;
        HttpURLConnection conn = (HttpURLConnection) new URL(url).openConnection();
        conn.setRequestMethod("GET");
        conn.setConnectTimeout(10000);
        conn.setReadTimeout(10000);

        if (!TOKEN.isEmpty()) {
            conn.setRequestProperty("Authorization", "Bearer " + TOKEN);
        }
        conn.setRequestProperty("Accept", "application/json");

        int responseCode = conn.getResponseCode();
        if (responseCode != HttpURLConnection.HTTP_OK) {
            throw new IOException("HTTP error code: " + responseCode + " for " + slug);
        }

        try (BufferedReader br = new BufferedReader(new InputStreamReader(conn.getInputStream(), StandardCharsets.UTF_8))) {
            StringBuilder response = new StringBuilder();
            String line;
            while ((line = br.readLine()) != null) {
                response.append(line);
            }
            return response.toString();
        }
    }

    private static SkillStats parseSkill(String json) {
        // Simple JSON parsing without external libraries
        int downloads = extractInt(json, "\"downloads\"");
        String version = extractString(json, "\"version\"");
        if (version != null && !version.startsWith("v")) {
            version = "v" + version;
        }

        String security;
        if (json.contains("\"moderation\":null")) {
            security = "✅ Pass";
        } else if (json.contains("\"isMalwareBlocked\":true")) {
            security = "🚫 Blocked";
        } else if (json.contains("\"moderation\":{")) {
            security = "🔍 Review";
        } else {
            security = "✅ Pass";
        }

        return new SkillStats(downloads, version, security);
    }

    private static int extractInt(String json, String key) {
        Pattern pattern = Pattern.compile("\"" + Pattern.quote(key) + "\"\\s*:\\s*(\\d+)");
        Matcher matcher = pattern.matcher(json);
        if (matcher.find()) {
            try {
                return Integer.parseInt(matcher.group(1));
            } catch (NumberFormatException e) {
                return 0;
            }
        }
        return 0;
    }

    private static String extractString(String json, String key) {
        Pattern pattern = Pattern.compile("\"" + Pattern.quote(key) + "\"\\s*:\\s*\"([^\"]*)\"");
        Matcher matcher = pattern.matcher(json);
        if (matcher.find()) {
            return matcher.group(1);
        }
        return "1.0.0";
    }

    public static void main(String[] args) {
        Map<String, SkillStats> stats = new HashMap<>();
        int errors = 0;

        for (Map.Entry<String, String> entry : SKILLS) {
            String name = entry.getKey();
            String slug = entry.getValue();
            try {
                String json = fetchSkill(slug);
                SkillStats s = parseSkill(json);
                stats.put(slug, s);
                System.out.printf("  OK  %s: %d downloads, %s, %s%n", slug, s.downloads, s.version, s.security);
            } catch (Exception e) {
                System.err.printf("  ERR %s: %s%n", slug, e.getMessage());
                errors++;
            }
        }

        if (stats.isEmpty()) {
            System.err.println("No data fetched — aborting.");
            System.exit(1);
        }

        String readmePath = "README.md";
        String content;
        try {
            content = new String(Files.readAllBytes(Paths.get(readmePath)), StandardCharsets.UTF_8);
        } catch (IOException e) {
            System.err.println("Failed to read README.md: " + e.getMessage());
            System.exit(1);
            return;
        }

        for (Map.Entry<String, String> entry : SKILLS) {
            String name = entry.getKey();
            String slug = entry.getValue();
            if (!stats.containsKey(slug)) {
                continue;
            }
            int dl = stats.get(slug).downloads;
            String escapedName = Pattern.quote(name);
            Pattern pattern = Pattern.compile("(\\|\\s*\\[?" + escapedName + "\\]?[^|]*\\|[^|]*\\|)\\s*\\d+\\s*(\\|)", Pattern.CASE_INSENSITIVE);
            Matcher matcher = pattern.matcher(content);
            String replacement = "$1 " + dl + " $2";
            String newContent = matcher.replaceAll(replacement);
            if (!newContent.equals(content)) {
                content = newContent;
                System.out.printf("  Updated: %s -> %d%n", name, dl);
            }
        }

        try {
            Files.write(Paths.get(readmePath), content.getBytes(StandardCharsets.UTF_8));
            System.out.printf("Done: %d skills, %d errors.%n", stats.size(), errors);
        } catch (IOException e) {
            System.err.println("Failed to write README.md: " + e.getMessage());
            System.exit(1);
        }
    }
}
