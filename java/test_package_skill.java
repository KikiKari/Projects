// abstraction-provenance: {"artifact_sha256": "8f518ad257a6789b7033da5f99dc11dd113fe1acecddb7ce7cbca86efd7e2ab7", "source_sha256": "6b261a50fe632846e59e96b1c3e1f6787ffd534f7204d14bd7df8784873ac691", "target_language": "java"}
// test_package_skill.py — portiert nach java
// Quelle: python, OpenClaw@gateway1:skills/skill-creator/scripts/test_package_skill.py
// auch in: OpenClaw@gateway2:skills/skill-creator/scripts/test_package_skill.py
// Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

import org.junit.jupiter.api.*;
import org.junit.jupiter.api.io.TempDir;
import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.Mockito.*;

import java.io.IOException;
import java.nio.file.*;
import java.util.zip.ZipEntry;
import java.util.zip.ZipInputStream;
import java.util.HashSet;
import java.util.Set;
import java.io.ByteArrayOutputStream;
import java.io.FileInputStream;

public class TestPackageSkillSecurity {

    @TempDir
    Path tempDir;

    private Path createSkill(String name) throws IOException {
        Path skillDir = tempDir.resolve(name);
        Files.createDirectories(skillDir);
        Files.write(skillDir.resolve("SKILL.md"), 
            "---\nname: test-skill\ndescription: test\n---\n".getBytes());
        Files.write(skillDir.resolve("script.py"), "print('ok')\n".getBytes());
        return skillDir;
    }

    private Set<String> getZipEntries(Path zipFile) throws IOException {
        Set<String> entries = new HashSet<>();
        try (ZipInputStream zis = new ZipInputStream(new FileInputStream(zipFile.toFile()))) {
            ZipEntry entry;
            while ((entry = zis.getNextEntry()) != null) {
                entries.add(entry.getName());
            }
        }
        return entries;
    }

    @Test
    public void testPackagesNormalFiles() throws IOException {
        Path skillDir = createSkill("normal-skill");
        Path outDir = tempDir.resolve("out");
        Files.createDirectory(outDir);

        String result = PackageSkill.packageSkill(skillDir.toString(), outDir.toString());

        assertNotNull(result);
        Path skillFile = outDir.resolve("normal-skill.skill");
        assertTrue(Files.exists(skillFile));
        
        Set<String> names = getZipEntries(skillFile);
        assertTrue(names.contains("normal-skill/SKILL.md"));
        assertTrue(names.contains("normal-skill/script.py"));
    }

    @Test
    public void testSkipsSymlinkToExternalFile() throws IOException {
        Path skillDir = createSkill("symlink-file-skill");
        Path outside = tempDir.resolve("outside-secret.txt");
        Files.write(outside, "super-secret\n".getBytes());
        Path link = skillDir.resolve("loot.txt");
        Path outDir = tempDir.resolve("out");
        Files.createDirectory(outDir);

        try {
            Files.createSymbolicLink(link, outside);
        } catch (UnsupportedOperationException | IOException e) {
            // Symlinks not supported - skip test
            Assumptions.assumeTrue(false, "symlink unsupported on this platform");
        }

        String result = PackageSkill.packageSkill(skillDir.toString(), outDir.toString());
        assertNotNull(result);
        Path skillFile = outDir.resolve("symlink-file-skill.skill");
        assertTrue(Files.exists(skillFile));
        
        Set<String> names = getZipEntries(skillFile);
        assertTrue(names.contains("symlink-file-skill/SKILL.md"));
        assertTrue(names.contains("symlink-file-skill/script.py"));
        assertFalse(names.contains("symlink-file-skill/loot.txt"));
    }

    @Test
    public void testSkipsSymlinkDirectory() throws IOException {
        Path skillDir = createSkill("symlink-dir-skill");
        Path outsideDir = tempDir.resolve("outside");
        Files.createDirectory(outsideDir);
        Files.write(outsideDir.resolve("secret.txt"), "secret\n".getBytes());
        Path link = skillDir.resolve("docs");
        Path outDir = tempDir.resolve("out");
        Files.createDirectory(outDir);

        try {
            Files.createSymbolicLink(link, outsideDir);
        } catch (UnsupportedOperationException | IOException e) {
            // Symlinks not supported - skip test
            Assumptions.assumeTrue(false, "symlink unsupported on this platform");
        }

        String result = PackageSkill.packageSkill(skillDir.toString(), outDir.toString());
        assertNotNull(result);
        Path skillFile = outDir.resolve("symlink-dir-skill.skill");
        
        Set<String> names = getZipEntries(skillFile);
        assertTrue(names.contains("symlink-dir-skill/SKILL.md"));
        assertTrue(names.contains("symlink-dir-skill/script.py"));
        assertFalse(names.contains("symlink-dir-skill/docs/secret.txt"));
    }

    @Test
    public void testRejectsResolvedPathOutsideSkillRoot() throws IOException {
        Path skillDir = createSkill("escape-skill");
        Path outDir = tempDir.resolve("out");
        Files.createDirectory(outDir);

        // Mock the _isWithin method to simulate path validation failure for script.py
        PackageSkill spyPackageSkill = spy(new PackageSkill());
        doAnswer(invocation -> {
            Path pathObj = invocation.getArgument(0);
            Path root = invocation.getArgument(1);
            if ("script.py".equals(pathObj.getFileName().toString())) {
                return false; // Simulate that script.py is outside
            }
            // Call original method for other paths
            try {
                Path normalizedPath = pathObj.normalize();
                Path normalizedRoot = root.normalize();
                return normalizedPath.startsWith(normalizedRoot);
            } catch (Exception e) {
                return false;
            }
        }).when(spyPackageSkill).isWithin(any(Path.class), any(Path.class));

        String result = spyPackageSkill.packageSkill(skillDir.toString(), outDir.toString());
        assertNull(result);
    }

    @Test
    public void testAllowsNestedRegularFiles() throws IOException {
        Path skillDir = createSkill("nested-skill");
        Path nested = skillDir.resolve("lib").resolve("helpers");
        Files.createDirectories(nested);
        Files.write(nested.resolve("util.py"), "def run():\n    return 1\n".getBytes());
        Path outDir = tempDir.resolve("out");
        Files.createDirectory(outDir);

        String result = PackageSkill.packageSkill(skillDir.toString(), outDir.toString());

        assertNotNull(result);
        Path skillFile = outDir.resolve("nested-skill.skill");
        
        Set<String> names = getZipEntries(skillFile);
        assertTrue(names.contains("nested-skill/lib/helpers/util.py"));
    }

    @Test
    public void testSkipsOutputArchiveWhenOutputDirIsSkillDir() throws IOException {
        Path skillDir = createSkill("self-output-skill");

        String result = PackageSkill.packageSkill(skillDir.toString(), skillDir.toString());

        assertNotNull(result);
        Path skillFile = skillDir.resolve("self-output-skill.skill");
        assertTrue(Files.exists(skillFile));
        
        Set<String> names = getZipEntries(skillFile);
        assertTrue(names.contains("self-output-skill/SKILL.md"));
        assertTrue(names.contains("self-output-skill/script.py"));
        assertFalse(names.contains("self-output-skill/self-output-skill.skill"));
    }
}
