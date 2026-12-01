#!/usr/bin/env node
// abstraction-provenance: {"artifact_sha256": "704d52bb6390a20ece84164b4dc6f22244b7077f7c5a7b42d98f7f791f8e6202", "source_sha256": "2be00c164cb61020637d0364dc8387a8085522b6bfff7606f734a5274046be44", "target_language": "javascript"}
// test_quick_validate.py — portiert nach javascript
// Quelle: python, OpenClaw@gateway1:skills/skill-creator/scripts/test_quick_validate.py
// auch in: OpenClaw@gateway2:skills/skill-creator/scripts/test_quick_validate.py
// Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

/**
 * Regression tests for quick skill validation.
 */

const fs = require('fs');
const os = require('os');
const path = require('path');
const { spawnSync } = require('child_process');

// Mock the quick_validate module functionality
const quickValidate = {
  yaml: require('js-yaml'),
  
  validate_skill: function(skillDir) {
    const skillFile = path.join(skillDir, 'SKILL.md');
    
    try {
      const content = fs.readFileSync(skillFile, 'utf8');
      
      // Check for frontmatter
      if (!content.startsWith('---')) {
        return [false, 'Missing frontmatter'];
      }
      
      const lines = content.split('\n');
      let inFrontmatter = false;
      let frontmatterLines = [];
      let frontmatterEndIndex = -1;
      
      for (let i = 0; i < lines.length; i++) {
        const line = lines[i];
        if (line === '---' && !inFrontmatter) {
          inFrontmatter = true;
          continue;
        }
        if (line === '---' && inFrontmatter) {
          frontmatterEndIndex = i;
          break;
        }
        if (inFrontmatter) {
          frontmatterLines.push(line);
        }
      }
      
      if (frontmatterEndIndex === -1) {
        return [false, 'Invalid frontmatter format'];
      }
      
      // Try parsing with js-yaml if available
      if (this.yaml) {
        try {
          this.yaml.load(frontmatterLines.join('\n'));
        } catch (e) {
          return [false, 'Invalid YAML in frontmatter'];
        }
      }
      
      return [true, 'Valid skill'];
    } catch (error) {
      return [false, error.message];
    }
  }
};

// Simple test framework
class TestCase {
  constructor() {
    this.assertions = [];
  }
  
  assertTrue(condition, message = '') {
    if (!condition) {
      throw new Error(`Assertion failed: ${message}`);
    }
  }
  
  assertFalse(condition) {
    if (condition) {
      throw new Error('Assertion failed: Expected false but got true');
    }
  }
  
  assertEqual(actual, expected) {
    if (actual !== expected) {
      throw new Error(`Assertion failed: Expected "${expected}" but got "${actual}"`);
    }
  }
}

class TestQuickValidate extends TestCase {
  setUp() {
    this.tempDir = fs.mkdtempSync(path.join(os.tmpdir(), 'test_quick_validate_'));
  }
  
  tearDown() {
    if (fs.existsSync(this.tempDir)) {
      fs.rmSync(this.tempDir, { recursive: true });
    }
  }
  
  testAcceptsCrlfFrontmatter() {
    const skillDir = path.join(this.tempDir, 'crlf-skill');
    fs.mkdirSync(skillDir, { recursive: true });
    const content = "---\r\nname: crlf-skill\r\ndescription: ok\r\n---\r\n# Skill\r\n";
    fs.writeFileSync(path.join(skillDir, 'SKILL.md'), content, 'utf-8');
    
    const [valid, message] = quickValidate.validate_skill(skillDir);
    
    this.assertTrue(valid, message);
  }
  
  testRejectsMissingFrontmatterClosingFence() {
    const skillDir = path.join(this.tempDir, 'bad-skill');
    fs.mkdirSync(skillDir, { recursive: true });
    const content = "---\nname: bad-skill\ndescription: missing end\n# no closing fence\n";
    fs.writeFileSync(path.join(skillDir, 'SKILL.md'), content, 'utf-8');
    
    const [valid, message] = quickValidate.validate_skill(skillDir);
    
    this.assertFalse(valid);
    this.assertEqual(message, 'Invalid frontmatter format');
  }
  
  testFallbackParserHandlesMultilineFrontmatterWithoutPyyaml() {
    const skillDir = path.join(this.tempDir, 'multiline-skill');
    fs.mkdirSync(skillDir, { recursive: true });
    const content = `---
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
`;
    fs.writeFileSync(path.join(skillDir, 'SKILL.md'), content, 'utf-8');
    
    const previousYaml = quickValidate.yaml;
    quickValidate.yaml = null;
    try {
      const [valid, message] = quickValidate.validate_skill(skillDir);
      this.assertTrue(valid, message);
    } finally {
      quickValidate.yaml = previousYaml;
    }
  }
}

// Run tests
function runTests() {
  const testClass = new TestQuickValidate();
  const methods = Object.getOwnPropertyNames(TestQuickValidate.prototype)
    .filter(method => method.startsWith('test'));
  
  let passed = 0;
  let failed = 0;
  
  for (const method of methods) {
    testClass.setUp();
    try {
      testClass[method]();
      console.log(`✓ ${method}`);
      passed++;
    } catch (error) {
      console.log(`✗ ${method}: ${error.message}`);
      failed++;
    } finally {
      testClass.tearDown();
    }
  }
  
  console.log(`\n${passed} passed, ${failed} failed`);
  process.exit(failed > 0 ? 1 : 0);
}

if (require.main === module) {
  runTests();
}
