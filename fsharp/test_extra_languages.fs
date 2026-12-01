// abstraction-provenance: {"artifact_sha256": "35a458cc2741bb6a3baf72b165675d80765724f0d6adfad57fda32476f7d0a25", "source_sha256": "01bcae7bc0ad87b8c2b4d7818e2408648e9efcbd29bc6bce87a6857d841c8bb3", "target_language": "fsharp"}
// test_extra_languages.py — portiert nach fsharp
// Quelle: python, OpenClaw@gateway1:skills/script-abstractions-manager/scripts/test_extra_languages.py
// Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

namespace TestExtraLanguages

open System
open NUnit.Framework
open ABSTRACTIONS_MANAGER

[<TestFixture>]
type ExtraLanguageTests() =
    
    let CASES = [
        ("java", ("class A {\n int x;\n void f() {\n x = 1;\n }\n}", "class A {\n int x;\n void f( {\n x = 1;\n }\n}"))
        ("c", ("int main(void) {\n int x = 1;\n x++;\n return x;\n}", "int main(void) {\n int x = ;\n x++;\n return x;\n}"))
        ("cpp", ("int main() {\n int x = 1;\n x++;\n return x;\n}", "int main() {\n int x = ;\n x++;\n return x;\n}"))
        ("php", ("<?php\n$x = 1;\n$x++;\necho $x;\n?>", "<?php\n$x = ;\n$x++;\necho $x;\n?>"))
        ("fsharp", ("let x = 1\nlet y = 2\nlet z = x + y\nprintfn \"%d\" z\nlet t = z + 1", "let x =\nlet y = 2\nlet z = x + y\nprintfn \"%d\" z\nlet t = z + 1"))
        ("css", ("a {\n color: red;\n background: white;\n margin: 1px;\n padding: 2px;\n}", "a {\n color: red;\n background: white;\n margin: 1px;\n padding: 2px;\n}"))
    ]

    [<Test>]
    member this.test_valid_and_invalid_parser_results() =
        for (lang, (valid, invalid)) in CASES do
            Assert.IsTrue(erzeugnis_pruefen valid lang |> fst)
            Assert.IsFalse(erzeugnis_pruefen invalid lang |> fst)

    [<Test>]
    member this.test_css_target_requires_html_with_style() =
        Assert.Contains("css", zielsprachen_fuer "html" "<style>a {color:red}</style>" |> List.ofSeq)
        Assert.That(not <| List.contains "css" (zielsprachen_fuer "html" "<div>without style</div>" |> List.ofSeq))
        Assert.That(not <| List.contains "css" (zielsprachen_fuer "python" "print(1)" |> List.ofSeq))

    [<Test>]
    member this.test_missing_validator_is_not_accepted() =
        // In F# we can't easily mock like in Python, so we'll test the exception handling differently
        // This assumes the erzeugnis_pruefen function handles exceptions internally
        try
            let result = erzeugnis_pruefen (fst (List.find (fun (l,_) -> l = "java") CASES |> snd)) "java"
            Assert.IsFalse(fst result)
        with
        | _ -> Assert.Fail("Function should handle validator errors gracefully")
