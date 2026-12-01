// abstraction-provenance: {"artifact_sha256": "e04eb30ceb084ffc528d632c6f0d3a83ffa9002eea752178e6387dcbd82bf329", "source_sha256": "2be00c164cb61020637d0364dc8387a8085522b6bfff7606f734a5274046be44", "target_language": "fsharp"}
// test_quick_validate.py — portiert nach fsharp
// Quelle: python, OpenClaw@gateway1:skills/skill-creator/scripts/test_quick_validate.py
// auch in: OpenClaw@gateway2:skills/skill-creator/scripts/test_quick_validate.py
// Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

namespace TestQuickValidate

open System
open System.IO
open NUnit.Framework
open QuickValidate

/// <summary>
/// Regression tests for quick skill validation.
/// </summary>
type TestQuickValidate() =
    let mutable tempDir : string = ""

    [<SetUp>]
    member _.SetUp() =
        tempDir <- Path.Combine(Path.GetTempPath(), "test_quick_validate_" + Guid.NewGuid().ToString())
        Directory.CreateDirectory(tempDir) |> ignore

    [<TearDown>]
    member _.TearDown() =
        if Directory.Exists(tempDir) then
            Directory.Delete(tempDir, true)

    [<Test>]
    member _.TestAcceptsCrlfFrontmatter() =
        let skillDir = Path.Combine(tempDir, "crlf-skill")
        Directory.CreateDirectory(skillDir) |> ignore
        let content = "---\r\nname: crlf-skill\r\ndescription: ok\r\n---\r\n# Skill\r\n"
        let skillFile = Path.Combine(skillDir, "SKILL.md")
        File.WriteAllText(skillFile, content, Text.Encoding.UTF8)

        let valid, message = validateSkill skillDir
        Assert.IsTrue(valid, message)

    [<Test>]
    member _.TestRejectsMissingFrontmatterClosingFence() =
        let skillDir = Path.Combine(tempDir, "bad-skill")
        Directory.CreateDirectory(skillDir) |> ignore
        let content = "---\nname: bad-skill\ndescription: missing end\n# no closing fence\n"
        let skillFile = Path.Combine(skillDir, "SKILL.md")
        File.WriteAllText(skillFile, content, Text.Encoding.UTF8)

        let valid, message = validateSkill skillDir
        Assert.IsFalse(valid)
        Assert.AreEqual("Invalid frontmatter format", message)

    [<Test>]
    member _.TestFallbackParserHandlesMultilineFrontmatterWithoutPyyaml() =
        let skillDir = Path.Combine(tempDir, "multiline-skill")
        Directory.CreateDirectory(skillDir) |> ignore
        let content = """---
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
"""
        let skillFile = Path.Combine(skillDir, "SKILL.md")
        File.WriteAllText(skillFile, content, Text.Encoding.UTF8)

        // Simulate absence of YAML library by temporarily disabling it
        let previousYamlHandling = getYamlHandling()
        setYamlHandling(None)
        try
            let valid, message = validateSkill skillDir
            Assert.IsTrue(valid, message)
        finally
            setYamlHandling(previousYamlHandling)
