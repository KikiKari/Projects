// abstraction-provenance: {"artifact_sha256": "561479a82b20e720d7251747769b38f9abd5a8afaa1868d0675ec43be9fc1d7c", "source_sha256": "c451131599cab4bee1c4c62c6eac8c382c366e4cacf443d53c179c01a326a251", "target_language": "java"}
// test_voice_groups.cjs — portiert nach java
// Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_voice_groups.cjs
// auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:plugin-source/scripts/test_voice_groups.cjs
// Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py

import java.io.IOException;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

public final class TestVoiceGroups {
    private static final List<String> GROUP_ORDER = List.of(
            "Kyrillisch", "Asiatisch", "Abjad", "Indisch", "Effekt Stimmen");

    private static final class Element {
        final String tag;
        final List<Element> children = new ArrayList<>();
        final Map<String, Object> dataset = new LinkedHashMap<>();
        String value = "";
        String label = "";
        String text = "";

        Element(String tag) {
            this.tag = tag;
        }

        void append(Element node) {
            children.add(node);
        }
    }

    private static final class JsonParser {
        private final String input;
        private int position;

        JsonParser(String input) {
            this.input = input;
        }

        Object parse() {
            Object value = readValue();
            skipWhitespace();
            if (position != input.length()) {
                throw new IllegalArgumentException("Unexpected data at position " + position);
            }
            return value;
        }

        private Object readValue() {
            skipWhitespace();
            if (position >= input.length()) {
                throw new IllegalArgumentException("Unexpected end of JSON input");
            }

            char current = input.charAt(position);
            if (current == '"') {
                return readString();
            }
            if (current == '{') {
                return readObject();
            }
            if (current == '[') {
                return readArray();
            }
            if (current == 't') {
                expect("true");
                return Boolean.TRUE;
            }
            if (current == 'f') {
                expect("false");
                return Boolean.FALSE;
            }
            if (current == 'n') {
                expect("null");
                return null;
            }
            return readNumber();
        }

        private Map<String, Object> readObject() {
            position++;
            Map<String, Object> result = new LinkedHashMap<>();
            skipWhitespace();
            if (consume('}')) {
                return result;
            }

            while (true) {
                skipWhitespace();
                if (position >= input.length() || input.charAt(position) != '"') {
                    throw new IllegalArgumentException("Expected an object key at position " + position);
                }
                String key = readString();
                skipWhitespace();
                require(':');
                result.put(key, readValue());
                skipWhitespace();
                if (consume('}')) {
                    return result;
                }
                require(',');
            }
        }

        private List<Object> readArray() {
            position++;
            List<Object> result = new ArrayList<>();
            skipWhitespace();
            if (consume(']')) {
                return result;
            }

            while (true) {
                result.add(readValue());
                skipWhitespace();
                if (consume(']')) {
                    return result;
                }
                require(',');
            }
        }

        private String readString() {
            require('"');
            StringBuilder result = new StringBuilder();
            while (position < input.length()) {
                char current = input.charAt(position++);
                if (current == '"') {
                    return result.toString();
                }
                if (current != '\\') {
                    result.append(current);
                    continue;
                }
                if (position >= input.length()) {
                    throw new IllegalArgumentException("Incomplete escape sequence");
                }
                char escaped = input.charAt(position++);
                switch (escaped) {
                    case '"', '\\', '/' -> result.append(escaped);
                    case 'b' -> result.append('\b');
                    case 'f' -> result.append('\f');
                    case 'n' -> result.append('\n');
                    case 'r' -> result.append('\r');
                    case 't' -> result.append('\t');
                    case 'u' -> {
                        if (position + 4 > input.length()) {
                            throw new IllegalArgumentException("Incomplete Unicode escape");
                        }
                        result.append((char) Integer.parseInt(input.substring(position, position + 4), 16));
                        position += 4;
                    }
                    default -> throw new IllegalArgumentException("Invalid escape sequence");
                }
            }
            throw new IllegalArgumentException("Unterminated JSON string");
        }

        private Number readNumber() {
            int start = position;
            if (consume('-')) {
                // The sign is part of the number.
            }
            while (position < input.length() && Character.isDigit(input.charAt(position))) {
                position++;
            }
            boolean decimal = false;
            if (consume('.')) {
                decimal = true;
                while (position < input.length() && Character.isDigit(input.charAt(position))) {
                    position++;
                }
            }
            if (position < input.length()
                    && (input.charAt(position) == 'e' || input.charAt(position) == 'E')) {
                decimal = true;
                position++;
                if (position < input.length()
                        && (input.charAt(position) == '+' || input.charAt(position) == '-')) {
                    position++;
                }
                while (position < input.length() && Character.isDigit(input.charAt(position))) {
                    position++;
                }
            }
            if (start == position) {
                throw new IllegalArgumentException("Expected a JSON value at position " + position);
            }
            String number = input.substring(start, position);
            return decimal ? Double.parseDouble(number) : Long.parseLong(number);
        }

        private void expect(String expected) {
            if (!input.startsWith(expected, position)) {
                throw new IllegalArgumentException("Expected " + expected + " at position " + position);
            }
            position += expected.length();
        }

        private void require(char expected) {
            skipWhitespace();
            if (!consume(expected)) {
                throw new IllegalArgumentException("Expected '" + expected + "' at position " + position);
            }
        }

        private boolean consume(char expected) {
            if (position < input.length() && input.charAt(position) == expected) {
                position++;
                return true;
            }
            return false;
        }

        private void skipWhitespace() {
            while (position < input.length() && Character.isWhitespace(input.charAt(position))) {
                position++;
            }
        }
    }

    private static Path resolveInput(String relativePath) {
        Path workingDirectory = Path.of("").toAbsolutePath();
        Path direct = workingDirectory.resolve(relativePath).normalize();
        if (Files.exists(direct)) {
            return direct;
        }

        Path fromParent = workingDirectory.resolve("..").resolve(relativePath).normalize();
        if (Files.exists(fromParent)) {
            return fromParent;
        }

        Path fromGrandparent = workingDirectory.resolve("../..").resolve(relativePath).normalize();
        if (Files.exists(fromGrandparent)) {
            return fromGrandparent;
        }

        return direct;
    }

    private static String stringValue(Object value) {
        return value == null ? "" : String.valueOf(value);
    }

    private static String voiceIdentity(Map<String, Object> voice) {
        return stringValue(voice.get("id")).toLowerCase()
                + " " + stringValue(voice.get("name")).toLowerCase()
                + " " + stringValue(voice.get("language")).toLowerCase()
                + " " + stringValue(voice.get("language_code")).toLowerCase()
                + " " + stringValue(voice.get("locale")).toLowerCase()
                + " " + stringValue(voice.get("lang")).toLowerCase();
    }

    private static String normalizeGroup(String value) {
        String normalized = value.toLowerCase();
        if (normalized.contains("kyrill") || normalized.contains("cyril")) {
            return "Kyrillisch";
        }
        if (normalized.contains("asiat") || normalized.contains("asian")) {
            return "Asiatisch";
        }
        if (normalized.contains("abjad") || normalized.contains("arab")) {
            return "Abjad";
        }
        if (normalized.contains("indisch") || normalized.contains("indic") || normalized.contains("indian")) {
            return "Indisch";
        }
        if (normalized.contains("effekt") || normalized.contains("style")) {
            return "Effekt Stimmen";
        }
        return "";
    }

    private static String groupFor(Map<String, Object> voice) {
        String explicitGroup = normalizeGroup(stringValue(voice.get("group")));
        if (!explicitGroup.isEmpty()) {
            return explicitGroup;
        }

        String identity = voiceIdentity(voice);
        if (identity.contains("supertonic")) {
            return "Effekt Stimmen";
        }
        if (identity.matches(".*\\b(ru|ru-|uk|uk-|bg|bg-|sr|sr-|mk|mk-|be|be-)\\b.*")
                || identity.contains("russian")
                || identity.contains("ukrainian")
                || identity.contains("bulgarian")
                || identity.contains("serbian")) {
            return "Kyrillisch";
        }
        if (identity.contains("arab")
                || identity.contains("hebrew")
                || identity.contains("persian")
                || identity.contains("urdu")
                || identity.contains("fa-")
                || identity.contains("ar-")
                || identity.contains("he-")) {
            return "Abjad";
        }
        if (identity.contains("hindi")
                || identity.contains("indian")
                || identity.contains("bengali")
                || identity.contains("tamil")
                || identity.contains("telugu")
                || identity.contains("marathi")
                || identity.contains("hi-")
                || identity.contains("bn-")
                || identity.contains("ta-")) {
            return "Indisch";
        }
        if (identity.contains("chinese")
                || identity.contains("japanese")
                || identity.contains("korean")
                || identity.contains("mandarin")
                || identity.contains("zh-")
                || identity.contains("ja-")
                || identity.contains("ko-")) {
            return "Asiatisch";
        }
        return "";
    }

    private static Element findGroup(Element select, String label) {
        for (Element child : select.children) {
            if (label.equals(child.label)) {
                return child;
            }
        }
        return null;
    }

    private static void setSpeechVoiceOptions(
            Element select,
            List<Map<String, Object>> options,
            List<Map<String, Object>> catalog,
            String speechVoiceName) {
        select.children.clear();

        Map<String, Element> groups = new LinkedHashMap<>();
        for (String label : GROUP_ORDER) {
            groups.put(label, new Element("optgroup"));
            groups.get(label).label = label;
        }

        for (Map<String, Object> voice : catalog) {
            String groupName = groupFor(voice);
            Element group = groups.get(groupName);
            if (group == null) {
                continue;
            }

            Element option = new Element("option");
            option.value = stringValue(voice.get("id"));
            option.text = stringValue(voice.get("name"));
            if (option.text.isEmpty()) {
                option.text = option.value;
            }
            option.dataset.putAll(voice);
            group.append(option);
        }

        for (String label : GROUP_ORDER) {
            Element group = groups.get(label);
            if (!group.children.isEmpty()) {
                select.append(group);
            }
        }

        String selectedValue = "";
        for (Element group : select.children) {
            for (Element option : group.children) {
                if (speechVoiceName.equals(option.value)) {
                    selectedValue = option.value;
                    break;
                }
            }
            if (!selectedValue.isEmpty()) {
                break;
            }
        }

        if (selectedValue.isEmpty()) {
            for (Map<String, Object> option : options) {
                String id = stringValue(option.get("id"));
                if (speechVoiceName.equals(id)) {
                    selectedValue = id;
                    break;
                }
            }
        }
        select.value = selectedValue;
    }

    @SuppressWarnings("unchecked")
    private static List<Map<String, Object>> readVoices(Path catalogPath) throws IOException {
        Object parsed = new JsonParser(Files.readString(catalogPath, StandardCharsets.UTF_8)).parse();
        if (!(parsed instanceof Map<?, ?> root)) {
            throw new IllegalArgumentException("Voice catalog must be a JSON object");
        }
        Object voices = root.get("voices");
        if (!(voices instanceof List<?> list)) {
            throw new IllegalArgumentException("Voice catalog must contain a voices array");
        }

        List<Map<String, Object>> result = new ArrayList<>();
        for (Object voice : list) {
            if (!(voice instanceof Map<?, ?> map)) {
                throw new IllegalArgumentException("Every voice must be a JSON object");
            }
            result.add((Map<String, Object>) map);
        }
        return result;
    }

    private static List<Map<String, Object>> withoutGroups(List<Map<String, Object>> voices) {
        List<Map<String, Object>> result = new ArrayList<>();
        for (Map<String, Object> voice : voices) {
            Map<String, Object> copy = new LinkedHashMap<>(voice);
            copy.remove("group");
            result.add(copy);
        }
        return result;
    }

    private static void check(boolean condition, String message) {
        if (!condition) {
            throw new AssertionError(message);
        }
    }

    private static void equal(Object expected, Object actual) {
        if (expected == null ? actual != null : !expected.equals(actual)) {
            throw new AssertionError("Expected <" + expected + "> but was <" + actual + ">");
        }
    }

    public static void main(String[] args) throws IOException {
        Path sourcePath = resolveInput("../browser-extension/sidepanel.js");
        Path catalogPath = resolveInput("../companion-service/voice-catalog.json");
        Files.readString(sourcePath, StandardCharsets.UTF_8);
        List<Map<String, Object>> voices = readVoices(catalogPath);

        Element select = new Element("select");
        String speechVoiceName = "sherpa-de-supertonic-7";

        setSpeechVoiceOptions(select, List.of(), voices, speechVoiceName);
        for (String label : List.of("Kyrillisch", "Asiatisch", "Abjad", "Indisch", "Effekt Stimmen")) {
            Element group = findGroup(select, label);
            check(group != null, label);
            check(group.children.size() >= 3, label);
        }
        equal(5, findGroup(select, "Effekt Stimmen").children.size());
        equal("sherpa-de-supertonic-7", select.value);

        setSpeechVoiceOptions(
                select,
                List.of(Map.of("id", "sherpa-de-supertonic-7", "name", "Stil 3", "group", "")),
                voices,
                speechVoiceName);
        equal("sherpa-de-supertonic-7", select.value);
        Element effects = findGroup(select, "Effekt Stimmen");
        check(effects != null, "Effekt Stimmen");
        boolean selectedEffectFound = false;
        for (Element child : effects.children) {
            if (child.value.equals(select.value)) {
                selectedEffectFound = true;
                break;
            }
        }
        check(selectedEffectFound, "Selected effect voice");

        speechVoiceName = "sherpa-ru-irina";
        setSpeechVoiceOptions(select, List.of(), withoutGroups(voices), speechVoiceName);
        equal("sherpa-ru-irina", select.value);
        Element cyrillic = findGroup(select, "Kyrillisch");
        check(cyrillic != null, "Kyrillisch");
        boolean selectedCyrillicFound = false;
        for (Element child : cyrillic.children) {
            if (child.value.equals("sherpa-ru-irina")) {
                selectedCyrillicFound = true;
                break;
            }
        }
        check(selectedCyrillicFound, "Selected Cyrillic voice");

        System.out.println("PASS: five groups, all styles selectable, retained selection, legacy catalog fallback");
    }
}
