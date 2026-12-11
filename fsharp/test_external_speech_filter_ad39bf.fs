// abstraction-provenance: {"artifact_sha256": "9901edcb67150d38d1fbc9e397b6480d8bea823d4c0857759fddd00c9b5a6347", "source_sha256": "ad39bfb7acec201e543f6b887810028c781e7a859c40ee60c600ec5fca3e3cd2", "target_language": "fsharp"}
// test_external_speech_filter.cjs — portiert nach fsharp
// Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_external_speech_filter.cjs
// auch in: Projects@TikTok-Live-Companion-Android:plugin-source/scripts/test_external_speech_filter.cjs
// auch in: Projects@TikTok-Live-Companion-iOS:plugin-source/scripts/test_external_speech_filter.cjs
// auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:plugin-source/scripts/test_external_speech_filter.cjs
// Erzeugt: 2026-12-11 durch ABSTRACTIONS_MANAGER.py

module TestExternalSpeechFilter

open System
open Xunit
open BrowserExtension.ContentCore

let private filter text enabled =
    shouldFilterExternalSpeechTrigger text enabled None

let private filterWith text enabled triggers =
    shouldFilterExternalSpeechTrigger text enabled (Some triggers)

let private normalizeTrigger value =
    normalizeExternalSpeechTriggerCharacters value

[<Theory>]
[<InlineData(false, ".Text")>]
[<InlineData(false, ". Text")>]
[<InlineData(false, "  .Text")>]
[<InlineData(false, "\t\n. Text")>]
[<InlineData(false, "Normal")>]
[<InlineData(false, "Ein Satz. Noch einer")>]
[<InlineData(false, "")>]
[<InlineData(true, ".Text")>]
[<InlineData(true, ". Text")>]
[<InlineData(true, "  .Text")>]
[<InlineData(true, "\t\n. Text")>]
[<InlineData(true, "Normal")>]
[<InlineData(true, "Ein Satz. Noch einer")>]
[<InlineData(true, "")>]
let ``filter matches trimStart dot for enabled`` (enabled: bool) (text: string) =
    let expected = enabled && text.TrimStart().StartsWith(".", StringComparison.Ordinal)
    Assert.Equal(expected, filter text enabled)

[<Fact>]
let ``0PE-187: individual literal prefixes, commas and semicolons are not separators`` () =
    for enabled in [ false; true ] do
        for text in [ ".Hallo"; ",Hallo"; "- Hallo"; "  , Hallo" ] do
            Assert.Equal(enabled, filterWith text enabled ".,-")

        for text in [ "Hallo, zusammen."; "Normal-Text"; "Hallo"; "." ] do
            Assert.Equal(false, filterWith text enabled ",-")

        Assert.Equal(enabled, filterWith ";Hallo" enabled ";")
        Assert.Equal(enabled, filterWith "[Hallo" enabled "[")
        Assert.Equal(false, filterWith "Hallo" enabled "[")

[<Fact>]
let ``0PE-187: five Unicode scalar triggers, paste sanitization and explicit empty selection`` () =
    Assert.Equal(".", normalizeTrigger None)
    Assert.Equal("", normalizeTrigger (Some ""))
    Assert.Equal(".,-;:", normalizeTrigger (Some ".,-;:!"))
    Assert.Equal(".,-", normalizeTrigger (Some " a1 \"'.,- "))
    Assert.Equal("😀😁😂😃😄", normalizeTrigger (Some "😀😁😂😃😄😅"))
    Assert.Equal(true, filterWith "😀Hallo" true "😀")
    Assert.Equal(false, filterWith ".Hallo" true "")
    Assert.Equal(false, filterWith ".Hallo" true ",")
