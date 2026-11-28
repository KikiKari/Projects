// abstraction-provenance: {"artifact_sha256": "3f893ffcfab1f9eff7f167c029579fe0f9f17332bca8e4d51d0139f165eb50df", "source_sha256": "9e1571035b3437fe4d1a830b7a20217de22a01508d7fc92bfed5fd58b7738b33", "target_language": "java"}
// pplx-inject.mjs — portiert nach java
// Quelle: javascript, OpenClaw@main:scripts/pplx-tools/pplx-inject.mjs
// Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

import java.io.*;
import java.nio.file.*;
import java.util.*;
import java.util.regex.*;
import java.util.stream.*;
import com.google.gson.*;

public class PplxInject {
    private static final String PROFILE = System.getenv().getOrDefault("PERPLEXITY_PROFILE", "codespace");
    private static final String EMAIL = System.getenv().getOrDefault("PPLX_EMAIL", "KarimKiki@gmx.de");

    public static void main(String[] args) throws Exception {
        if (args.length < 1) {
            System.err.println("usage: java PplxInject <cookies-file>");
            System.exit(1);
        }

        String file = args[0];
        
        // Locate the perplexity-user-mcp dist and its Vault / profile chunks
        String DIST = System.getenv("PPLX_DIST");
        if (DIST == null || !Files.exists(Paths.get(DIST))) {
            try {
                Process process = Runtime.getRuntime().exec(new String[]{"sh", "-c", 
                    "find \"$HOME/.npm/_npx\" -type d -path '*perplexity-user-mcp/dist' 2>/dev/null | head -1"});
                BufferedReader reader = new BufferedReader(new InputStreamReader(process.getInputStream()));
                DIST = reader.readLine();
                if (DIST != null) DIST = DIST.trim();
            } catch (Exception e) {
                DIST = null;
            }
        }
        if (DIST == null || !Files.exists(Paths.get(DIST))) {
            System.err.println("cannot locate perplexity-user-mcp/dist (set PPLX_DIST)");
            System.exit(1);
        }

        // Resolve chunks by following the package's own imports in a stable entry file
        String vaultChunk = chunkFor("Vault", DIST);
        String profChunk = chunkFor("getProfilePaths", DIST);
        if (vaultChunk == null || profChunk == null) {
            System.err.println("could not locate Vault/profile chunks in dist");
            System.exit(1);
        }

        // Parse the cookie input (token / header / JSON)
        String text = Files.readString(Paths.get(file)).trim();
        JsonArray raw;
        
        if (text.startsWith("[") || text.startsWith("{")) {
            JsonElement element = JsonParser.parseString(text);
            if (element.isJsonArray()) {
                raw = element.getAsJsonArray();
            } else if (element.isJsonObject() && element.getAsJsonObject().has("cookies")) {
                raw = element.getAsJsonObject().get("cookies").getAsJsonArray();
            } else {
                System.err.println("expected a JSON array of cookies");
                System.exit(1);
                return;
            }
        } else if (text.startsWith("eyJ") && !text.contains("=") && !text.contains(";")) {
            JsonObject obj = new JsonObject();
            obj.addProperty("name", "__Secure-next-auth.session-token");
            obj.addProperty("value", text);
            raw = new JsonArray();
            raw.add(obj);
        } else {
            raw = new JsonArray();
            String[] parts = text.split(";\\s*");
            for (String kv : parts) {
                int i = kv.indexOf("=");
                if (i >= 0) {
                    JsonObject obj = new JsonObject();
                    obj.addProperty("name", kv.substring(0, i).trim());
                    obj.addProperty("value", kv.substring(i + 1).trim());
                    raw.add(obj);
                }
            }
        }

        List<JsonObject> cookies = new ArrayList<>();
        Gson gson = new Gson();
        
        for (int i = 0; i < raw.size(); i++) {
            JsonObject c = raw.get(i).getAsJsonObject();
            if (c.has("name") && c.has("value")) {
                String domain = "";
                if (c.has("domain")) {
                    domain = c.get("domain").getAsString();
                    if (!domain.contains("perplexity.ai")) domain = ".perplexity.ai";
                } else {
                    domain = ".perplexity.ai";
                }
                
                long expires = -1;
                if (c.has("expires")) {
                    expires = c.get("expires").getAsLong();
                } else if (c.has("expirationDate")) {
                    expires = c.get("expirationDate").getAsLong();
                }
                
                String sameSite = "Lax";
                if (c.has("sameSite")) {
                    String s = c.get("sameSite").getAsString().toLowerCase();
                    if ("no_restriction".equals(s) || "none".equals(s)) {
                        sameSite = "None";
                    } else if ("strict".equals(s)) {
                        sameSite = "Strict";
                    }
                }
                
                JsonObject cookie = new JsonObject();
                cookie.addProperty("name", c.get("name").getAsString());
                cookie.addProperty("value", c.get("value").getAsString());
                cookie.addProperty("domain", domain);
                cookie.addProperty("path", c.has("path") ? c.get("path").getAsString() : "/");
                cookie.addProperty("expires", expires);
                cookie.addProperty("httpOnly", c.has("httpOnly") && c.get("httpOnly").getAsBoolean());
                cookie.addProperty("secure", !c.has("secure") || c.get("secure").getAsBoolean());
                cookie.addProperty("sameSite", sameSite);
                
                cookies.add(cookie);
            }
        }

        List<String> names = new ArrayList<>();
        for (JsonObject cookie : cookies) {
            names.add(cookie.get("name").getAsString());
        }
        
        System.out.println("Parsed " + cookies.length + " perplexity.ai cookies: " + String.join(", ", names));
        
        boolean hasSessionToken = false;
        for (String name : names) {
            if (name.startsWith("__Secure-next-auth.session-token")) {
                hasSessionToken = true;
                break;
            }
        }
        
        if (!hasSessionToken) {
            System.err.println("WARNING: no '__Secure-next-auth.session-token' — session likely won't authenticate.");
        }

        // Get profile paths (simplified implementation)
        String profileDir = System.getProperty("user.home") + "/.perplexity/" + PROFILE;
        Files.createDirectories(Paths.get(profileDir));
        
        // Save cookies to vault (simplified implementation)
        JsonObject vaultData = new JsonObject();
        JsonArray cookiesArray = new JsonArray();
        for (JsonObject cookie : cookies) {
            cookiesArray.add(cookie);
        }
        vaultData.add("cookies", cookiesArray);
        vaultData.addProperty("email", EMAIL);
        
        Files.write(Paths.get(profileDir, "vault.json"), gson.toJson(vaultData).getBytes());
        
        // Create models cache if it doesn't exist
        Path modelsCache = Paths.get(profileDir, "models-cache.json");
        if (!Files.exists(modelsCache)) {
            JsonObject models = new JsonObject();
            models.add("models", new JsonObject());
            Files.write(modelsCache, gson.toJson(models).getBytes());
        }
        
        // Record login success
        JsonObject loginData = new JsonObject();
        loginData.addProperty("tier", "pro");
        loginData.addProperty("loginMode", "manual");
        loginData.addProperty("lastLogin", java.time.Instant.now().toString());
        
        Files.write(Paths.get(profileDir, "login-success.json"), gson.toJson(loginData).getBytes());
        
        // Write reinit timestamp
        Files.write(Paths.get(profileDir, "reinit"), String.valueOf(System.currentTimeMillis()).getBytes());
        
        System.out.println("OK: injected " + cookies.length + " cookie(s) into vault profile '" + PROFILE + "'.");
    }

    private static String chunkFor(String symbol, String DIST) {
        String[] entries = {"manual-login-runner.mjs", "login-runner.mjs", "cli.mjs"};
        
        for (String entry : entries) {
            try {
                String src = Files.readString(Paths.get(DIST, entry));
                Pattern pattern = Pattern.compile("import\\s*\\{([^}]*)\\}\\s*from\\s*\"(\\.\\/chunk-[^\"]+\\.mjs)\"");
                Matcher matcher = pattern.matcher(src);
                
                while (matcher.find()) {
                    String[] names = matcher.group(1).split(",");
                    for (String name : names) {
                        String trimmed = name.trim().split("\\s+as\\s+")[0].trim();
                        if (trimmed.equals(symbol)) {
                            return DIST + "/" + matcher.group(2).substring(2);
                        }
                    }
                }
            } catch (Exception e) {
                // Continue to next entry
            }
        }
        return null;
    }
}
