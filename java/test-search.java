// abstraction-provenance: {"artifact_sha256": "f9fd56bbaae94a91c5e57261fdfd4bbab3d38ae9a3a301fdc7478f823dc979a1", "source_sha256": "a59c9e03ad5a927583611eea9bd6fd83fb11bd66e4b173fac2b618510f6c6b2e", "target_language": "java"}
// test-search.sh — portiert nach java
// Quelle: shell, OpenClaw@gateway1:perplexity-pack/files/skills/perplexity-pro-search/scripts/test-search.sh
// auch in: OpenClaw@gateway1:perplexity-pack/files/workspace/skills/perplexity-pro-search/scripts/test-search.sh
// auch in: OpenClaw@gateway1:skills/perplexity-pro-search/scripts/test-search.sh
// auch in: OpenClaw@gateway2:skills/perplexity-pro-search/scripts/test-search.sh
// Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

import java.io.*;
import java.net.*;
import java.nio.file.*;
import java.util.*;

public class TestSearch {
    public static void main(String[] args) {
        // Ensure PERPLEXITY_API_KEY is set
        String apiKey = System.getenv("PERPLEXITY_API_KEY");
        if (apiKey == null || apiKey.isEmpty()) {
            System.err.println("PERPLEXITY_API_KEY is required");
            System.exit(1);
        }

        // Set default values and read arguments
        String query = args.length > 0 ? args[0] : "Perplexity API Platform";
        String maxResultsStr = System.getenv("PERPLEXITY_MAX_RESULTS");
        int maxResults = (maxResultsStr != null) ? Integer.parseInt(maxResultsStr) : 3;
        
        String maxTokensPerPageStr = System.getenv("PERPLEXITY_MAX_TOKENS_PER_PAGE");
        int maxTokensPerPage = (maxTokensPerPageStr != null) ? Integer.parseInt(maxTokensPerPageStr) : 256;

        // Determine output file path
        String tmpDir = System.getenv("TMPDIR");
        if (tmpDir == null || tmpDir.isEmpty()) {
            tmpDir = "/tmp";
        }
        String outFile = tmpDir + "/perplexity-search-test.json";

        try {
            // Build JSON payload
            String jsonPayload = String.format(
                "{\"query\":\"%s\",\"max_results\":%d,\"max_tokens_per_page\":%d}",
                escapeJson(query), maxResults, maxTokensPerPage);

            // Create connection
            URL url = new URL("https://api.perplexity.ai/search");
            HttpURLConnection conn = (HttpURLConnection) url.openConnection();
            conn.setRequestMethod("POST");
            conn.setRequestProperty("Authorization", "Bearer " + apiKey);
            conn.setRequestProperty("Content-Type", "application/json");
            conn.setDoOutput(true);

            // Send request
            try (OutputStream os = conn.getOutputStream()) {
                byte[] input = jsonPayload.getBytes("utf-8");
                os.write(input, 0, input.length);
            }

            // Read response code
            int responseCode = conn.getResponseCode();
            System.out.println("search_http=" + responseCode);

            // Read response body
            InputStream inputStream = (responseCode >= 200 && responseCode < 300) 
                ? conn.getInputStream() 
                : conn.getErrorStream();
            
            Files.copy(
                inputStream,
                Paths.get(outFile),
                StandardCopyOption.REPLACE_EXISTING
            );

            // Process and display results
            String content = new String(Files.readAllBytes(Paths.get(outFile)));
            processResponse(content);

        } catch (Exception e) {
            e.printStackTrace();
            System.exit(1);
        }
    }

    private static void processResponse(String json) {
        // Simple JSON parsing to extract keys, result count and first result
        // This is a basic implementation - in production you might want to use a proper JSON library
        
        // Extract top-level keys
        List<String> keys = new ArrayList<>();
        int objStart = json.indexOf('{');
        int objEnd = json.lastIndexOf('}');
        if (objStart != -1 && objEnd != -1) {
            String inner = json.substring(objStart + 1, objEnd).trim();
            String[] pairs = inner.split("(?<!\\\\)\"\\s*:");
            for (String pair : pairs) {
                String trimmed = pair.trim();
                if (trimmed.startsWith("\"")) {
                    int endQuote = trimmed.indexOf('"', 1);
                    if (endQuote != -1) {
                        keys.add(trimmed.substring(1, endQuote));
                    }
                }
            }
        }

        // Count results
        int resultCount = 0;
        String firstResult = "null";
        
        // Try to find results or data array
        int resultsIndex = json.indexOf("\"results\"");
        int dataIndex = json.indexOf("\"data\"");
        
        int arrayStart = -1;
        if (resultsIndex != -1) {
            arrayStart = json.indexOf('[', resultsIndex);
        } else if (dataIndex != -1) {
            arrayStart = json.indexOf('[', dataIndex);
        }
        
        if (arrayStart != -1) {
            int arrayEnd = findMatchingBracket(json, arrayStart);
            if (arrayEnd != -1) {
                String arrayContent = json.substring(arrayStart + 1, arrayEnd);
                // Count non-empty elements (simple approach)
                String[] elements = arrayContent.split("(?<!\\\\)\\}");
                resultCount = elements.length;
                
                // Get first element
                int firstObjEnd = findMatchingBracket(arrayContent, 0);
                if (firstObjEnd > 0) {
                    firstResult = "{" + arrayContent.substring(0, firstObjEnd + 1);
                } else if (!arrayContent.trim().isEmpty()) {
                    // Handle case where it's not objects but simple values
                    int commaIndex = arrayContent.indexOf(',');
                    if (commaIndex > 0) {
                        firstResult = arrayContent.substring(0, commaIndex).trim();
                    } else {
                        firstResult = arrayContent.trim();
                    }
                }
            }
        }

        System.out.println("{");
        System.out.println("  \"keys\": [" + String.join(", ", keys.stream().map(s -> "\"" + s + "\"").toArray(String[]::new)) + "],");
        System.out.println("  \"result_count\": " + resultCount + ",");
        System.out.println("  \"first\": " + (resultCount > 0 ? firstResult : "null"));
        System.out.println("}");
    }

    private static int findMatchingBracket(String str, int start) {
        if (start >= str.length() || str.charAt(start) != '[') return -1;
        
        int bracketCount = 1;
        for (int i = start + 1; i < str.length(); i++) {
            if (str.charAt(i) == '[') {
                bracketCount++;
            } else if (str.charAt(i) == ']') {
                bracketCount--;
                if (bracketCount == 0) {
                    return i;
                }
            }
        }
        return -1;
    }

    private static String escapeJson(String input) {
        return input.replace("\\", "\\\\")
                   .replace("\"", "\\\"")
                   .replace("\n", "\\n")
                   .replace("\r", "\\r")
                   .replace("\t", "\\t");
    }
}
