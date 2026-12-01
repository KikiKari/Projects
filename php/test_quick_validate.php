<?php
// abstraction-provenance: {"artifact_sha256": "1b5f51de12baa23eafec0a05a00b2d81e154b3683d62d27c7eacda4065c9cbb8", "source_sha256": "2be00c164cb61020637d0364dc8387a8085522b6bfff7606f734a5274046be44", "target_language": "php"}
// test_quick_validate.py — portiert nach php
// Quelle: python, OpenClaw@gateway1:skills/skill-creator/scripts/test_quick_validate.py
// auch in: OpenClaw@gateway2:skills/skill-creator/scripts/test_quick_validate.py
// Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py
/**
 * Regression tests for quick skill validation.
 */

use PHPUnit\Framework\TestCase;

require_once 'quick_validate.php';

class TestQuickValidate extends TestCase
{
    private $tempDir;

    protected function setUp(): void
    {
        $this->tempDir = sys_get_temp_dir() . '/test_quick_validate_' . uniqid();
        mkdir($this->tempDir, 0777, true);
    }

    protected function tearDown(): void
    {
        $this->removeDirectory($this->tempDir);
    }

    private function removeDirectory($dir)
    {
        if (!is_dir($dir)) {
            return;
        }
        $files = array_diff(scandir($dir), ['.', '..']);
        foreach ($files as $file) {
            $path = "$dir/$file";
            if (is_dir($path)) {
                $this->removeDirectory($path);
            } else {
                unlink($path);
            }
        }
        rmdir($dir);
    }

    public function testAcceptsCrlfFrontmatter()
    {
        $skillDir = $this->tempDir . '/crlf-skill';
        mkdir($skillDir, 0777, true);
        $content = "---\r\nname: crlf-skill\r\ndescription: ok\r\n---\r\n# Skill\r\n";
        file_put_contents("$skillDir/SKILL.md", $content);

        [$valid, $message] = validate_skill($skillDir);

        $this->assertTrue($valid, $message);
    }

    public function testRejectsMissingFrontmatterClosingFence()
    {
        $skillDir = $this->tempDir . '/bad-skill';
        mkdir($skillDir, 0777, true);
        $content = "---\nname: bad-skill\ndescription: missing end\n# no closing fence\n";
        file_put_contents("$skillDir/SKILL.md", $content);

        [$valid, $message] = validate_skill($skillDir);

        $this->assertFalse($valid);
        $this->assertEquals("Invalid frontmatter format", $message);
    }

    public function testFallbackParserHandlesMultilineFrontmatterWithoutPyyaml()
    {
        $skillDir = $this->tempDir . '/multiline-skill';
        mkdir($skillDir, 0777, true);
        $content = <<<EOD
---
name: multiline-skill
description: Works without pyyaml
allowed-tools:
  - gh
metadata: |
  {
    "owners": ["team-openclaw"]
  }
---
# Skill
EOD;
        file_put_contents("$skillDir/SKILL.md", $content);

        $previousYaml = $GLOBALS['yaml'];
        $GLOBALS['yaml'] = null;
        try {
            [$valid, $message] = validate_skill($skillDir);
        } finally {
            $GLOBALS['yaml'] = $previousYaml;
        }

        $this->assertTrue($valid, $message);
    }
}
?>
