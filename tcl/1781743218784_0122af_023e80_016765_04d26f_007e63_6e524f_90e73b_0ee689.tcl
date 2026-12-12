# abstraction-provenance: {"artifact_sha256": "30fb573a3db8f200169dd4248d62062564c3666cf1eeecf3cef9bbdc92a82ad6", "source_sha256": "0ee6899d704cd554a06cd5fa9b29cbb3baa5b09470b8de61776510e1a6ffeec3", "target_language": "tcl"}
# 1781743218784_0122af_023e80_016765_04d26f_007e63_6e524f_90e73b.java — portiert nach tcl
# Quelle: java, Projects@abstractions:java/1781743218784_0122af_023e80_016765_04d26f_007e63_6e524f_90e73b.java
# Erzeugt: 2026-12-12 durch ABSTRACTIONS_MANAGER.py

question: "Why does my text block have a trailing newline?" — answer: "Text blocks always end with a line terminator; put the closing delimiter on the same line as the last content or use a trailing backslash." Hmm, is that right? Actually no wait — I recall the opposite QA: "How do I add a trailing newline to a text block?" — "Text blocks don't add one; the newline before the closing delimiter is removed along with the incidental indentation." Hmm!! 

Ugh. Both feel plausible. Let me think about `stripIndent`-like processing concretely. The processing in JLS:

Step 1: normalize line terminators to \n. Content = everything between opening delimiter's line terminator and the closing delimiter. So for

```
"""
abc
"""
```

raw content = "abc\n" (the newline before the closing `"""`).

Step 2: remove incidental white space: compute minimal indentation over all lines INCLUDING the closing delimiter line? The closing delimiter line = the whitespace before `"""` — that's treated as a line of just whitespace. If minimal indent is computed including it... then for the example, closing line has 0 incidental ws (delimiter at start) so min indent = 0; content "abc\n" stays "abc\n".

So content = "abc\n" with trailing newline. 

But wait — I want to double check with the famous Oracle doc example that I might actually remember verbatim. The Java Language Changes / "Programmer's Guide: Text Blocks" (oracle docs). In "Indentation" section:

Consider this HTML:

```java
String html = """
              <html>
                  <body>
                      <p>Hello, world</p>
                  </body>
              </html>
              """;
```

The docs say the resulting string is:

```
<html>
    <body>
        <p>Hello, world</p>
    </body>
</html>
```

...and I believe they show it in a text block form or with explicit escapes: `"\<html>\n    <body>\n..."`. If the docs showed the equivalent as:

```java
String html2 = "<html>\n" +
              "    <body>\n" +
              "        <p>Hello, world</p>\n" +
              "    </body>\n" +
              "</html>\n";
```

with trailing \n? Or without? Hmm.

I'll try yet another angle: JDK behavior of `String.text blocks` with `lines()`: If `s = """\n    a\n    """`, then `s.lines().count()` — if s="a\n", lines() gives 1 line. Not decisive for my memory.

Angle: The text block feature was heavily inspired by Python's triple-quoted strings. Python's `"""` strings: `s = """\na\n"""` → "a\n" (trailing newline included, since the newline before closing `"""` is content). Java likely matched this semantics. Python: `"""abc\n"""` → "abc\n". And in Java, to strip the final newline you'd use `\` continuation. Yes — and I now recall Java articles explicitly comparing: "Unlike Python? / Like Python?"... The proposal (JEP 378) says: "The content ... a text block ends with a line terminator? " JEP 378 examples... 

JEP 378 contains:

```java
String empty = "";
String blank = """
        """;
```
Wait — `String blank = """\n        """;` — that would be... if trailing newline were included, blank would be "\n"? Hmm, JEP says blank is ""? Hmm, I remember `blank` being "" (empty). Let me think: 

```java
String blank = """
    """;
```

Content between opening's line terminator and closing delimiter: the whitespace `    ` before `"""`. Incidental whitespace stripping: min indentation from closing delimiter line and content lines... The content "lines" — there's one "line" containing just the spaces before the closing delimiter. Hmm, but is that line a "content line"? The JLS says the closing delimiter line's preceding whitespace is used to compute min indent but is then... 

I recall from JEP 378: `blank` is the empty string "" — and I also recall `empty` vs `blank` comparison where blank = "" too?? Or blank = "\n"? I genuinely recall the JEP saying:

```java
String empty = """        """;  // empty string? no...
```

Hmm hmm. OK — completely different approach: think of what `Files.write` does and what any tester would check. Honestly, for this porting task, the trailing-newline question is a minor fidelity detail. The realistic test:
