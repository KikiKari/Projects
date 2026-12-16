// abstraction-provenance: {"artifact_sha256": "7587dea16bbc4a6be6590f66096733b82ca7327311b26a125ed23158aed58c74", "source_sha256": "96bc42702f7353c32233c223d61dd11f2f99033267aeefac838aea8983a67735", "target_language": "java"}
// wait-for-text.sh — portiert nach java
// Quelle: shell, OpenClaw@gateway1:skills/tmux/scripts/wait-for-text.sh
// auch in: OpenClaw@gateway2:skills/tmux/scripts/wait-for-text.sh
// Erzeugt: 2026-12-16 durch ABSTRACTIONS_MANAGER.py

import java.io.*;
import java.util.*;
import java.util.concurrent.TimeUnit;

public class WaitForText {
    private static final String USAGE = """
            Usage: wait-for-text.sh -t target -p pattern [options]

            Poll a tmux pane for text and exit when found.

            Options:
              -t, --target    tmux target (session:window.pane), required
              -p, --pattern   regex pattern to look for, required
              -F, --fixed     treat pattern as a fixed string (grep -F)
              -T, --timeout   seconds to wait (integer, default: 15)
              -i, --interval  poll interval in seconds (default: 0.5)
              -l, --lines     number of history lines to inspect (integer, default: 1000)
              -h, --help      show this help
            """;

    public static void main(String[] args) {
        String target = "";
        String pattern = "";
        boolean fixedString = false;
        int timeout = 15;
        double interval = 0.5;
        int lines = 1000;

        // Parse arguments
        for (int i = 0; i < args.length; i++) {
            String arg = args[i];
            switch (arg) {
                case "-t", "--target" -> {
                    if (i + 1 >= args.length) {
                        System.err.println("Missing value for " + arg);
                        System.err.println(USAGE);
                        System.exit(1);
                    }
                    target = args[++i];
                }
                case "-p", "--pattern" -> {
                    if (i + 1 >= args.length) {
                        System.err.println("Missing value for " + arg);
                        System.err.println(USAGE);
                        System.exit(1);
                    }
                    pattern = args[++i];
                }
                case "-F", "--fixed" -> fixedString = true;
                case "-T", "--timeout" -> {
                    if (i + 1 >= args.length) {
                        System.err.println("Missing value for " + arg);
                        System.err.println(USAGE);
                        System.exit(1);
                    }
                    try {
                        timeout = Integer.parseInt(args[++i]);
                    } catch (NumberFormatException e) {
                        System.err.println("timeout must be an integer number of seconds");
                        System.exit(1);
                    }
                }
                case "-i", "--interval" -> {
                    if (i + 1 >= args.length) {
                        System.err.println("Missing value for " + arg);
                        System.err.println(USAGE);
                        System.exit(1);
                    }
                    try {
                        interval = Double.parseDouble(args[++i]);
                    } catch (NumberFormatException e) {
                        System.err.println("interval must be a number");
                        System.exit(1);
                    }
                }
                case "-l", "--lines" -> {
                    if (i + 1 >= args.length) {
                        System.err.println("Missing value for " + arg);
                        System.err.println(USAGE);
                        System.exit(1);
                    }
                    try {
                        lines = Integer.parseInt(args[++i]);
                    } catch (NumberFormatException e) {
                        System.err.println("lines must be an integer");
                        System.exit(1);
                    }
                }
                case "-h", "--help" -> {
                    System.out.println(USAGE);
                    System.exit(0);
                }
                default -> {
                    System.err.println("Unknown option: " + arg);
                    System.err.println(USAGE);
                    System.exit(1);
                }
            }
        }

        // Validate required arguments
        if (target.isEmpty() || pattern.isEmpty()) {
            System.err.println("target and pattern are required");
            System.err.println(USAGE);
            System.exit(1);
        }

        // Validate timeout and lines are non-negative
        if (timeout < 0) {
            System.err.println("timeout must be a non-negative integer");
            System.exit(1);
        }
        if (lines < 0) {
            System.err.println("lines must be a non-negative integer");
            System.exit(1);
        }

        // Check if tmux is available
        try {
            ProcessBuilder pb = new ProcessBuilder("which", "tmux");
            Process process = pb.start();
            int exitCode = process.waitFor();
            if (exitCode != 0) {
                System.err.println("tmux not found in PATH");
                System.exit(1);
            }
        } catch (IOException | InterruptedException e) {
            System.err.println("Failed to check for tmux: " + e.getMessage());
            System.exit(1);
        }

        // Calculate deadline
        long startEpoch = System.currentTimeMillis() / 1000;
        long deadline = startEpoch + timeout;

        // Main polling loop
        while (true) {
            // Build tmux command: tmux capture-pane -p -J -t target -S "-lines"
            List<String> command = new ArrayList<>();
            command.add("tmux");
            command.add("capture-pane");
            command.add("-p");
            command.add("-J");
            command.add("-t");
            command.add(target);
            command.add("-S");
            command.add("-" + lines);

            String paneText = runCommand(command);

            // Check if pattern is found
            if (containsPattern(paneText, pattern, fixedString)) {
                System.exit(0);
            }

            long now = System.currentTimeMillis() / 1000;
            if (now >= deadline) {
                System.err.println("Timed out after " + timeout + "s waiting for pattern: " + pattern);
                System.err.println("Last " + lines + " lines from " + target + ":");
                System.err.println(paneText);
                System.exit(1);
            }

            // Sleep for interval
            try {
                Thread.sleep((long) (interval * 1000));
            } catch (InterruptedException e) {
                Thread.currentThread().interrupt();
                System.err.println("Interrupted while sleeping");
                System.exit(1);
            }
        }
    }

    private static String runCommand(List<String> command) {
        StringBuilder output = new StringBuilder();
        try {
            ProcessBuilder pb = new ProcessBuilder(command);
            pb.redirectErrorStream(true);
            Process process = pb.start();

            try (BufferedReader reader = new BufferedReader(new InputStreamReader(process.getInputStream()))) {
                String line;
                while ((line = reader.readLine()) != null) {
                    output.append(line).append("\n");
                }
            }

            process.waitFor();
        } catch (IOException | InterruptedException e) {
            // Ignore errors, return empty string
        }
        return output.toString();
    }

    private static boolean containsPattern(String text, String pattern, boolean fixedString) {
        if (text.isEmpty()) {
            return false;
        }

        if (fixedString) {
            return text.contains(pattern);
        } else {
            try {
                return java.util.regex.Pattern.compile(pattern).matcher(text).find();
            } catch (java.util.regex.PatternSyntaxException e) {
                System.err.println("Invalid regex pattern: " + pattern);
                System.exit(1);
                return false; // Unreachable
            }
        }
    }
}
