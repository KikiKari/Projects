#!/usr/bin/env node
// abstraction-provenance: {"artifact_sha256": "89a85ca56392bf3fc39bc9434331ff383f7b5cb822a5e62fa14ede2a5345e453", "source_sha256": "01bcae7bc0ad87b8c2b4d7818e2408648e9efcbd29bc6bce87a6857d841c8bb3", "target_language": "javascript"}
// test_extra_languages.py — portiert nach javascript
// Quelle: python, OpenClaw@gateway1:skills/script-abstractions-manager/scripts/test_extra_languages.py
// Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

/** Regression checks for the six added languages in the manager runtime. */
const { describe, it } = require('node:test');
const assert = require('node:assert');
const manager = require('./ABSTRACTIONS_MANAGER');

const CASES = {
  'java': ['class A {\n int x;\n void f() {\n x = 1;\n }\n}', 'class A {\n int x;\n void f( {\n x = 1;\n }\n}'],
  'c': ['int main(void) {\n int x = 1;\n x++;\n return x;\n}', 'int main(void) {\n int x = ;\n x++;\n return x;\n}'],
  'cpp': ['int main() {\n int x = 1;\n x++;\n return x;\n}', 'int main() {\n int x = ;\n x++;\n return x;\n}'],
  'php': ['<?php\n$x = 1;\n$x++;\necho $x;\n?>', '<?php\n$x = ;\n$x++;\necho $x;\n?>'],
  'fsharp': ['let x = 1\nlet y = 2\nlet z = x + y\nprintfn "%d" z\nlet t = z + 1', 'let x =\nlet y = 2\nlet z = x + y\nprintfn "%d" z\nlet t = z + 1'],
  'css': ['a {\n color: red;\n background: white;\n margin: 1px;\n padding: 2px;\n}', 'a {\n color: red;\n background: white;\n margin: 1px;\n padding: 2px;\n']
};

describe('ExtraLanguageTests', () => {
  it('test_valid_and_invalid_parser_results', () => {
    for (const [lang, [valid, invalid]] of Object.entries(CASES)) {
      assert.strictEqual(manager.erzeugnis_pruefen(valid, lang)[0], true);
      assert.strictEqual(manager.erzeugnis_pruefen(invalid, lang)[0], false);
    }
  });

  it('test_css_target_requires_html_with_style', () => {
    assert.ok(manager.zielsprachen_fuer('html', '<style>a {color:red}</style>').includes('css'));
    assert.ok(!manager.zielsprachen_fuer('html', '<div>without style</div>').includes('css'));
    assert.ok(!manager.zielsprachen_fuer('python', 'print(1)').includes('css'));
  });

  it('test_missing_validator_is_not_accepted', () => {
    // Mock subprocess.run to throw an error
    const originalRun = manager.subprocess.run;
    manager.subprocess.run = () => {
      throw new Error('validator unavailable');
    };
    
    try {
      assert.strictEqual(manager.erzeugnis_pruefen(CASES.java[0], 'java')[0], false);
    } finally {
      // Restore original function
      manager.subprocess.run = originalRun;
    }
  });
});
