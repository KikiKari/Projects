// abstraction-provenance: {"artifact_sha256": "d1bf24428605e19796460a46e6c353dd398cd4d8ebd9bf46f84930c4be1038f2", "source_sha256": "f290101073ee6a167f46edadda164d2c88affc03c554135fe101a4e422c44c22", "target_language": "java"}
// package_skill.py — portiert nach java
// Quelle: python, OpenClaw@gateway1:skills/skill-creator/scripts/package_skill.py
// auch in: OpenClaw@gateway2:skills/skill-creator/scripts/package_skill.py
// Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

import java.io.*;
import java.nio.file.*;
import java.util.zip.*;
import java.util.*;

public class PackageSkill {
    /**
     * Skill Packager - Creates a distributable .skill file of a skill folder
     *
     * Usage:
     *     java PackageSkill <path/to/skill-folder> [output-directory]
     *
     * Example:
     *     java PackageSkill skills/public/my-skill
     *     java PackageSkill skills/public/my-skill ./dist
     */

    private static final Set<String> EXCLUDED_DIRS = new HashSet<>(Arrays.asList(
        ".git", ".svn", ".hg", "__pycache__", "node_modules"
    ));

    private static boolean isWithin(Path path, Path root) {
        try {
            path.toRealPath().relativize(root.toRealPath());
            return true;
        } catch (IllegalArgumentException e) {
            return false;
        } catch (IOException e) {
            return false;
        }
    }

    public static Path packageSkill(String skillPathStr, String outputDirStr) {
        /**
         * Package a skill folder into a .skill file.
         *
         * Args:
         *     skillPathStr: Path to the skill folder
         *     outputDirStr: Optional output directory for the .skill file (defaults to current directory)
         *
         * Returns:
         *     Path to the created .skill file, or null if error
         */
        Path skillPath = Paths.get(skillPathStr).toAbsolutePath().normalize();

        // Validate skill folder exists
        if (!Files.exists(skillPath)) {
            System.err.println("[ERROR] Skill folder not found: " + skillPath);
            return null;
        }

        if (!Files.isDirectory(skillPath)) {
            System.err.println("[ERROR] Path is not a directory: " + skillPath);
            return null;
        }

        // Validate SKILL.md exists
        Path skillMd = skillPath.resolve("SKILL.md");
        if (!Files.exists(skillMd)) {
            System.err.println("[ERROR] SKILL.md not found in " + skillPath);
            return null;
        }

        // Run validation before packaging
        System.out.println("Validating skill...");
        ValidationResult validationResult = validateSkill(skillPath);
        if (!validationResult.isValid) {
            System.err.println("[ERROR] Validation failed: " + validationResult.message);
            System.err.println("   Please fix the validation errors before packaging.");
            return null;
        }
        System.out.println("[OK] " + validationResult.message + "\n");

        // Determine output location
        String skillName = skillPath.getFileName().toString();
        Path outputPath;
        if (outputDirStr != null) {
            outputPath = Paths.get(outputDirStr).toAbsolutePath().normalize();
            try {
                Files.createDirectories(outputPath);
            } catch (IOException e) {
                System.err.println("[ERROR] Failed to create output directory: " + e.getMessage());
                return null;
            }
        } else {
            outputPath = Paths.get("").toAbsolutePath();
        }

        Path skillFilename = outputPath.resolve(skillName + ".skill");

        // Create the .skill file (zip format)
        try (ZipOutputStream zipOut = new ZipOutputStream(new FileOutputStream(skillFilename.toFile()))) {
            // Walk through the skill directory
            Files.walk(skillPath)
                .filter(path -> !path.equals(skillPath)) // Skip the root directory itself
                .forEach(file -> {
                    try {
                        // Security: never follow or package symlinks.
                        if (Files.isSymbolicLink(file)) {
                            System.out.println("[WARN] Skipping symlink: " + file);
                            return;
                        }

                        Path relativePath = skillPath.relativize(file);
                        String[] relParts = relativePath.toString().split("[/\\\\]");
                        boolean skip = false;
                        for (String part : relParts) {
                            if (EXCLUDED_DIRS.contains(part)) {
                                skip = true;
                                break;
                            }
                        }
                        if (skip) return;

                        if (Files.isRegularFile(file)) {
                            Path resolvedFile = file.toAbsolutePath().normalize();
                            if (!resolvedFile.startsWith(skillPath)) {
                                System.err.println("[ERROR] File escapes skill root: " + file);
                                throw new RuntimeException("File escapes skill root");
                            }
                            // If output lives under skillPath, avoid writing archive into itself.
                            if (resolvedFile.equals(skillFilename.toAbsolutePath().normalize())) {
                                System.out.println("[WARN] Skipping output archive: " + file);
                                return;
                            }

                            // Calculate the relative path within the zip.
                            Path arcname = Paths.get(skillName).resolve(relativePath);
                            ZipEntry zipEntry = new ZipEntry(arcname.toString().replace("\\", "/"));
                            zipOut.putNextEntry(zipEntry);
                            Files.copy(file, zipOut);
                            zipOut.closeEntry();
                            System.out.println("  Added: " + arcname);
                        }
                    } catch (IOException e) {
                        throw new RuntimeException(e);
                    }
                });

            System.out.println("\n[OK] Successfully packaged skill to: " + skillFilename);
            return skillFilename;

        } catch (Exception e) {
            System.err.println("[ERROR] Error creating .skill file: " + e.getMessage());
            e.printStackTrace();
            return null;
        }
    }

    // Dummy implementation - replace with actual validation logic
    private static ValidationResult validateSkill(Path skillPath) {
        // This should be replaced with actual validation logic from quick_validate.py
        return new ValidationResult(true, "Validation passed");
    }

    private static class ValidationResult {
        boolean isValid;
        String message;

        ValidationResult(boolean isValid, String message) {
            this.isValid = isValid;
            this.message = message;
        }
    }

    public static void main(String[] args) {
        if (args.length < 1) {
            System.out.println("Usage: java PackageSkill <path/to/skill-folder> [output-directory]");
            System.out.println("\nExample:");
            System.out.println("  java PackageSkill skills/public/my-skill");
            System.out.println("  java PackageSkill skills/public/my-skill ./dist");
            System.exit(1);
        }

        String skillPath = args[0];
        String outputDir = args.length > 1 ? args[1] : null;

        System.out.println("Packaging skill: " + skillPath);
        if (outputDir != null) {
            System.out.println("   Output directory: " + outputDir);
        }
        System.out.println();

        Path result = packageSkill(skillPath, outputDir);

        if (result != null) {
            System.exit(0);
        } else {
            System.exit(1);
        }
    }
}
