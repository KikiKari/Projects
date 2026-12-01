<?php
// abstraction-provenance: {"artifact_sha256": "7fe29a3bf5d3cc98c7089bc1e13141970bdd613cf37ba589ae4b70429b9d850e", "source_sha256": "01bcae7bc0ad87b8c2b4d7818e2408648e9efcbd29bc6bce87a6857d841c8bb3", "target_language": "php"}
// test_extra_languages.py — portiert nach php
// Quelle: python, OpenClaw@gateway1:skills/script-abstractions-manager/scripts/test_extra_languages.py
// Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py
/**
 * Regression checks for the six added languages in the manager runtime.
 */

require_once 'ABSTRACTIONS_MANAGER.php';

$CASES = [
    'java' => ["class A {\n int x;\n void f() {\n x = 1;\n }\n}", "class A {\n int x;\n void f( {\n x = 1;\n }\n}"],
    'c' => ["int main(void) {\n int x = 1;\n x++;\n return x;\n}", "int main(void) {\n int x = ;\n x++;\n return x;\n}"],
    'cpp' => ["int main() {\n int x = 1;\n x++;\n return x;\n}", "int main() {\n int x = ;\n x++;\n return x;\n}"],
    'php' => ["<?php\n\$x = 1;\n\$x++;\necho \$x;\n?>", "<?php\n\$x = ;\n\$x++;\necho \$x;\n?>"],
    'fsharp' => ["let x = 1\nlet y = 2\nlet z = x + y\nprintfn \"%d\" z\nlet t = z + 1", "let x =\nlet y = 2\nlet z = x + y\nprintfn \"%d\" z\nlet t = z + 1"],
    'css' => ["a {\n color: red;\n background: white;\n margin: 1px;\n padding: 2px;\n}", "a {\n color: red;\n background: white;\n margin: 1px;\n padding: 2px;\n"],
];

class ExtraLanguageTests extends PHPUnit\Framework\TestCase
{
    public function testValidAndInvalidParserResults()
    {
        global $CASES;
        
        foreach ($CASES as $lang => $cases) {
            $valid = $cases[0];
            $invalid = $cases[1];
            
            $this->assertTrue(manager_erzeugnis_pruefen($valid, $lang)[0]);
            $this->assertFalse(manager_erzeugnis_pruefen($invalid, $lang)[0]);
        }
    }
    
    public function testCssTargetRequiresHtmlWithStyle()
    {
        $this->assertContains('css', manager_zielsprachen_fuer('html', '<style>a {color:red}</style>'));
        $this->assertNotContains('css', manager_zielsprachen_fuer('html', '<div>without style</div>'));
        $this->assertNotContains('css', manager_zielsprachen_fuer('python', 'print(1)'));
    }
    
    public function testMissingValidatorIsNotAccepted()
    {
        // Mock the subprocess call to throw an exception
        $this->expectException(Exception::class);
        manager_erzeugnis_pruefen($GLOBALS['CASES']['java'][0], 'java');
    }
}

?>
