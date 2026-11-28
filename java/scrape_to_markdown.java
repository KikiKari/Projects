// abstraction-provenance: {"artifact_sha256": "1e3879dc9a9da5eeb8f778e20da3f8b7cc0ccf4783aac158159da89f8ea30537", "source_sha256": "f76d25200d74ebc530580d7a7afb24c88ee8981f06c4d1734500f4cc830c4fe9", "target_language": "java"}
// scrape_to_markdown.py — portiert nach java
// Quelle: python, OpenClaw@gateway1:skills/web-markdown-scraper/scripts/scrape_to_markdown.py
// auch in: OpenClaw@gateway2:skills/web-markdown-scraper/scripts/scrape_to_markdown.py
// Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

import java.io.*;
import java.net.*;
import java.nio.charset.StandardCharsets;
import java.nio.file.*;
import java.util.*;
import java.util.regex.*;

public class ScrapeToMarkdown {

    public static void main(String[] args) {
        Map<String, Object> options = parseArgs(args);
        List<String> urls = loadUrls((List<String>) options.get("url"), (String) options.get("urlFile"));
        if (urls.isEmpty()) {
            System.out.println("{\"ok\": false, \"error\": \"No URLs provided\"}");
            System.exit(1);
        }

        for (String url : urls) {
            if (!validateUrl(url)) {
                System.out.println("{\"ok\": false, \"error\": \"Invalid URL: " + url + "\"}");
                System.exit(1);
            }
        }

        String outputDirStr = (String) options.get("outputDir");
        Path outDir = Paths.get(outputDirStr);
        try {
            Files.createDirectories(outDir);
        } catch (IOException e) {
            System.err.println("Failed to create output directory: " + e.getMessage());
            System.exit(1);
        }

        List<Map<String, Object>> results = new ArrayList<>();

        for (String url : urls) {
            Map<String, Object> item = new HashMap<>();
            item.put("url", url);
            item.put("ok", false);
            item.put("title", "");
            item.put("status", null);
            item.put("selector_used", null);
            item.put("backend", null);
            item.put("markdown", "");
            item.put("preview", "");
            item.put("output_markdown_file", null);
            item.put("error", null);

            try {
                FetchResult fetchResult = fetchPage(
                        url,
                        (Boolean) options.get("js"),
                        (String) options.get("waitSelector"),
                        ((Number) options.get("timeout")).intValue(),
                        (String) options.get("automatchDomain")
                );
                Object page = fetchResult.page;
                String backend = fetchResult.backend;

                HtmlExtractionResult htmlResult = pickMainHtml(page, (String) options.get("selector"));
                String html = htmlResult.html;
                String selectorUsed = htmlResult.selector;

                if (html == null || html.isEmpty()) {
                    throw new RuntimeException("No HTML content extracted from page");
                }

                String title = extractTitle(html);
                if (title.isEmpty()) {
                    URI uri = new URI(url);
                    title = uri.getHost();
                }

                String markdown = htmlToMarkdown(
                        html,
                        (Boolean) options.get("preserveLinks"),
                        ((Number) options.get("bodyWidth")).intValue()
                );

                String filename = slugify(uri.getHost() + "-" + title) + ".md";
                Path mdPath = outDir.resolve(filename);
                Files.write(mdPath, markdown.getBytes(StandardCharsets.UTF_8));

                Integer status = null;
                try {
                    status = (Integer) page.getClass().getMethod("getStatus").invoke(page);
                } catch (Exception ignored) {}

                item.put("ok", true);
                item.put("title", title);
                item.put("status", status);
                item.put("selector_used", selectorUsed);
                item.put("backend", backend);
                item.put("markdown", markdown);
                item.put("preview", markdown.substring(0, Math.min(1200, markdown.length())));
                item.put("output_markdown_file", mdPath.toString());

            } catch (Exception e) {
                item.put("error", e.getMessage());
            }

            results.add(item);
        }

        boolean ok = results.stream().anyMatch(result -> (Boolean) result.get("ok"));
        int successCount = (int) results.stream().filter(result -> (Boolean) result.get("ok")).count();
        int failureCount = results.size() - successCount;

        Map<String, Object> payload = new HashMap<>();
        payload.put("ok", ok);
        payload.put("count", results.size());
        payload.put("success_count", successCount);
        payload.put("failure_count", failureCount);
        payload.put("output_index_file", outDir.resolve("index.json").toString());
        payload.put("results", results);

        try {
            Path indexPath = outDir.resolve("index.json");
            Files.write(indexPath, toJson(payload).getBytes(StandardCharsets.UTF_8));
        } catch (IOException e) {
            System.err.println("Error writing index file: " + e.getMessage());
        }

        System.out.println(toJson(payload));
    }

    private static Map<String, Object> parseArgs(String[] args) {
        Map<String, Object> options = new HashMap<>();
        options.put("url", new ArrayList<String>());
        options.put("urlFile", "");
        options.put("selector", "");
        options.put("js", false);
        options.put("waitSelector", "");
        options.put("preserveLinks", false);
        options.put("bodyWidth", 0);
        options.put("timeout", 30);
        options.put("outputDir", "outputs");
        options.put("automatchDomain", "");

        for (int i = 0; i < args.length; i++) {
            switch (args[i]) {
                case "--url":
                    ((List<String>) options.get("url")).add(args[++i]);
                    break;
                case "--url-file":
                    options.put("urlFile", args[++i]);
                    break;
                case "--selector":
                    options.put("selector", args[++i]);
                    break;
                case "--js":
                    options.put("js", true);
                    break;
                case "--wait-selector":
                    options.put("waitSelector", args[++i]);
                    break;
                case "--preserve-links":
                    options.put("preserveLinks", true);
                    break;
                case "--body-width":
                    options.put("bodyWidth", Integer.parseInt(args[++i]));
                    break;
                case "--timeout":
                    options.put("timeout", Integer.parseInt(args[++i]));
                    break;
                case "--output-dir":
                    options.put("outputDir", args[++i]);
                    break;
                case "--automatch-domain":
                    options.put("automatchDomain", args[++i]);
                    break;
            }
        }

        return options;
    }

    private static List<String> loadUrls(List<String> urlArgs, String urlFile) {
        List<String> urls = new ArrayList<>(urlArgs);
        if (urlFile != null && !urlFile.isEmpty()) {
            try (BufferedReader reader = Files.newBufferedReader(Paths.get(urlFile), StandardCharsets.UTF_8)) {
                String line;
                while ((line = reader.readLine()) != null) {
                    line = line.trim();
                    if (!line.isEmpty() && !line.startsWith("#")) {
                        urls.add(line);
                    }
                }
            } catch (IOException e) {
                System.err.println("Error reading URL file: " + e.getMessage());
            }
        }

        Set<String> seen = new HashSet<>();
        List<String> clean = new ArrayList<>();
        for (String u : urls) {
            if (!seen.contains(u)) {
                clean.add(u);
                seen.add(u);
            }
        }
        return clean;
    }

    private static boolean validateUrl(String url) {
        try {
            URI uri = new URI(url);
            return ("http".equals(uri.getScheme()) || "https".equals(uri.getScheme())) && uri.getHost() != null;
        } catch (URISyntaxException e) {
            return false;
        }
    }

    private static class FetchResult {
        final Object page;
        final String backend;

        FetchResult(Object page, String backend) {
            this.page = page;
            this.backend = backend;
        }
    }

    private static FetchResult fetchPage(String url, boolean js, String waitSelector, int timeout, String automatchDomain) throws Exception {
        // Placeholder implementation - actual fetching logic would require external libraries like JSoup or Selenium
        throw new UnsupportedOperationException("Fetching pages requires additional dependencies like JSoup or Selenium.");
    }

    private static class HtmlExtractionResult {
        final String html;
        final String selector;

        HtmlExtractionResult(String html, String selector) {
            this.html = html;
            this.selector = selector;
        }
    }

    private static HtmlExtractionResult pickMainHtml(Object page, String preferredSelector) {
        // Placeholder implementation - actual extraction logic depends on the library used for parsing
        return new HtmlExtractionResult("", null);
    }

    private static String extractTitle(String html) {
        Pattern pattern = Pattern.compile("<title[^>]*>(.*?)</title>", Pattern.CASE_INSENSITIVE | Pattern.DOTALL);
        Matcher matcher = pattern.matcher(html);
        if (matcher.find()) {
            String title = matcher.group(1);
            title = title.replaceAll("<[^>]+>", " ");
            title = title.replaceAll("\\s+", " ").trim();
            return title;
        }
        return "";
    }

    private static String htmlToMarkdown(String html, boolean preserveLinks, int bodyWidth) {
        // Placeholder implementation - conversion to Markdown typically requires an external library
        return html; // This should be replaced with proper HTML-to-Markdown conversion
    }

    private static String slugify(String text) {
        return slugify(text, 80);
    }

    private static String slugify(String text, int maxLen) {
        text = text.replaceAll("[^\\w\\s-]", "").trim().toLowerCase();
        text = text.replaceAll("[-\\s]+", "-");
        if (text.length() > maxLen) {
            text = text.substring(0, maxLen);
        }
        text = text.replaceAll("^-+|-+$", ""); // Trim leading/trailing dashes
        return text.isEmpty() ? "page" : text;
    }

    private static String toJson(Map<String, Object> map) {
        StringBuilder sb = new StringBuilder("{");
        boolean first = true;
        for (Map.Entry<String, Object> entry : map.entrySet()) {
            if (!first) sb.append(",");
            sb.append("\"").append(entry.getKey()).append("\":");
            appendValue(sb, entry.getValue());
            first = false;
        }
        sb.append("}");
        return sb.toString();
    }

    private static void appendValue(StringBuilder sb, Object value) {
        if (value instanceof String) {
            sb.append("\"").append(((String) value).replace("\"", "\\\"")).append("\"");
        } else if (value instanceof Number || value instanceof Boolean) {
            sb.append(value.toString());
        } else if (value instanceof List) {
            sb.append("[");
            boolean first = true;
            for (Object item : (List<?>) value) {
                if (!first) sb.append(",");
                appendValue(sb, item);
                first = false;
            }
            sb.append("]");
        } else if (value instanceof Map) {
            sb.append(toJson((Map<String, Object>) value));
        } else if (value == null) {
            sb.append("null");
        } else {
            sb.append("\"").append(value.toString().replace("\"", "\\\"")).append("\"");
        }
    }
}
