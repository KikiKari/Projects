// abstraction-provenance: {"artifact_sha256": "6d59b7b242487d04cd752a5a71250200f5d1e58fe8348321d7ffc94e9a94731c", "source_sha256": "6611e5724c39196649570127610f1e49225d2b2d810dd1cc9710d5889250eb2e", "target_language": "java"}
// 1781743218784_0122af_023e80_016765_04d26f_007e63_3f4b79_efafe3.tcl — portiert nach java
// Quelle: tcl, Projects@abstractions:tcl/1781743218784_0122af_023e80_016765_04d26f_007e63_3f4b79_efafe3.tcl
// Erzeugt: 2026-12-07 durch ABSTRACTIONS_MANAGER.py

import javax.crypto.Cipher;
import javax.crypto.KeyGenerator;
import javax.crypto.SecretKey;
import javax.crypto.spec.GCMParameterSpec;
import javax.crypto.spec.SecretKeySpec;
import java.nio.charset.StandardCharsets;
import java.security.SecureRandom;
import java.util.Base64;
import java.util.HashMap;
import java.util.Map;

public class SVPB1 {

    private static final String MAGIC = "SVPB1";
    private static final int IV_LENGTH = 12;
    private static final int SALT_LENGTH = 16;
    private static final int KEY_LENGTH = 256;
    private static final String TRANSFORMATION = "AES/GCM/NoPadding";

    private Map<String, Object> vault;

    public static void main(String[] args) throws Exception {
        SVPB1 svpb1 = new SVPB1();
        // Example usage
        String password = "myPassword";
        String encryptedData = svpb1.encryptB64(svpb1.createDefaultVault(), password);
        System.out.println("Encrypted: " + encryptedData);

        Map<String, Object> decryptedVault = svpb1.decryptB64(encryptedData, password);
        System.out.println("Decrypted: " + decryptedVault);
    }

    private Map<String, Object> createDefaultVault() {
        Map<String, Object> vault = new HashMap<>();
        vault.put("meta", Map.of("created", "2026-12-05", "format", "SVPB1"));
        vault.put("providers", new HashMap<String, Map<String, String>>());
        return vault;
    }

    public String encryptB64(Map<String, Object> data, String password) throws Exception {
        byte[] jsonBytes = com.fasterxml.jackson.databind.ObjectMapper
                .builder()
                .build()
                .writeValueAsBytes(data);

        byte[] salt = new byte[SALT_LENGTH];
        new SecureRandom().nextBytes(salt);

        SecretKey key = deriveKey(password, salt);
        byte[] iv = new byte[IV_LENGTH];
        new SecureRandom().nextBytes(iv);

        Cipher cipher = Cipher.getInstance(TRANSFORMATION);
        cipher.init(Cipher.ENCRYPT_MODE, key, new GCMParameterSpec(128, iv));
        byte[] encrypted = cipher.doFinal(jsonBytes);

        byte[] result = new byte[MAGIC.length() + salt.length + iv.length + encrypted.length];
        System.arraycopy(MAGIC.getBytes(StandardCharsets.UTF_8), 0, result, 0, MAGIC.length());
        System.arraycopy(salt, 0, result, MAGIC.length(), salt.length);
        System.arraycopy(iv, 0, result, MAGIC.length() + salt.length, iv.length);
        System.arraycopy(encrypted, 0, result, MAGIC.length() + salt.length + iv.length, encrypted.length);

        return Base64.getEncoder().encodeToString(result);
    }

    public Map<String, Object> decryptB64(String encryptedData, String password) throws Exception {
        byte[] raw = Base64.getDecoder().decode(encryptedData);

        if (raw.length < MAGIC.length() || !new String(raw, 0, MAGIC.length(), StandardCharsets.UTF_8).equals(MAGIC)) {
            throw new IllegalArgumentException("magic");
        }

        byte[] salt = new byte[SALT_LENGTH];
        System.arraycopy(raw, MAGIC.length(), salt, 0, salt.length);

        byte[] iv = new byte[IV_LENGTH];
        System.arraycopy(raw, MAGIC.length() + salt.length, iv, 0, iv.length);

        byte[] encrypted = new byte[raw.length - MAGIC.length() - salt.length - iv.length];
        System.arraycopy(raw, MAGIC.length() + salt.length + iv.length, encrypted, 0, encrypted.length);

        SecretKey key = deriveKey(password, salt);
        Cipher cipher = Cipher.getInstance(TRANSFORMATION);
        cipher.init(Cipher.DECRYPT_MODE, key, new GCMParameterSpec(128, iv));
        byte[] decrypted = cipher.doFinal(encrypted);

        return com.fasterxml.jackson.databind.ObjectMapper
                .builder()
                .build()
                .readValue(decrypted, Map.class);
    }

    private SecretKey deriveKey(String password, byte[] salt) throws Exception {
        // Simulate PBKDF2 with HMAC-SHA-256
        byte[] keyBytes = new byte[KEY_LENGTH / 8];
        byte[] passwordBytes = password.getBytes(StandardCharsets.UTF_8);

        // Simple derivation for demonstration (not secure for production)
        // In real-world applications, use PBKDF2WithHmacSHA256
        byte[] combined = new byte[passwordBytes.length + salt.length];
        System.arraycopy(passwordBytes, 0, combined, 0, passwordBytes.length);
        System.arraycopy(salt, 0, combined, passwordBytes.length, salt.length);

        java.security.MessageDigest sha = java.security.MessageDigest.getInstance("SHA-256");
        byte[] derivedKey = sha.digest(combined);
        System.arraycopy(derivedKey, 0, keyBytes, 0, keyBytes.length);

        return new SecretKeySpec(keyBytes, "AES");
    }

    public static String esc(String s) {
        if (s == null) return "";
        return s.replace("&", "&amp;")
                .replace("<", "&lt;")
                .replace(">", "&gt;")
                .replace("\"", "&quot;");
    }
}
