#!/usr/bin/env ruby
# abstraction-provenance: {"artifact_sha256": "0c7334dc21a650468459a2e24f3ab1aaf0f5228f42220679c6d66845a9693b9d", "source_sha256": "e4d5b1fa48d2b5a4217f71d055a55ecd8a55948c9ae0209e4af86e6ed10174f1", "target_language": "ruby"}
# firstscript.css — portiert nach ruby
# Quelle: css, Projects@abstractions:css/firstscript.css
# Erzeugt: 2026-12-05 durch ABSTRACTIONS_MANAGER.py

# firstscript.html — portiert nach css
# Quelle: html, OpenClaw@gateway1:skills/scripting-utils/references/eggdrop/firstscript.html
# auch in: OpenClaw@gateway2:skills/scripting-utils/references/eggdrop/firstscript.html
# Erzeugt: 2026-11-26 durch ABSTRACTIONS_MANAGER.py

PROVENANCE = '{"artifact_sha256": "96b664068d24498cde08efac2d1c8d644aaa88ad0001ead86722bc09a1e5d1db", "source_sha256": "4f983e18647beafe2b9b2b47b22a387ea65bb995eabb76e5206fc5b0ebb175d2", "target_language": "css"}'

# Ein Regelblock: Selektor plus geordnete Deklarationen (Eigenschaft, Wert).
def rule(selector, decls)
  { kind: :rule, selector: selector, decls: decls }
end

# Ein Kommentarblock im Stylesheet.
def comment(text)
  { kind: :comment, text: text }
end

# Baut das Stylesheet als Liste von Bloecken auf.
def build_stylesheet
  [
    comment("abstraction-provenance: #{PROVENANCE}"),
    comment("firstscript.html — portiert nach css"),
    comment("Quelle: html, OpenClaw@gateway1:skills/scripting-utils/references/eggdrop/firstscript.html"),
    comment("auch in: OpenClaw@gateway2:skills/scripting-utils/references/eggdrop/firstscript.html"),
    comment("Erzeugt: 2026-11-26 durch ABSTRACTIONS_MANAGER.py"),

    rule("body", [
      ["margin", "0"],
      ["padding", "0"],
      ["font-family", "sans-serif"]
    ]),

    rule(".header-wrapper", [
      ["role", "banner"]
    ]),

    rule(".header", [
      ["display", "flex"],
      ["justify-content", "space-between"],
      ["align-items", "center"],
      ["padding", "10px"]
    ]),

    rule(".headertitle a", [
      ["text-decoration", "none"],
      ["color", "inherit"]
    ]),

    rule(".rel", [
      ["role", "navigation"],
      ["aria-label", "related navigation"]
    ]),

    rule(".content-wrapper", [
      ["display", "flex"]
    ]),

    rule(".content", [
      ["display", "flex"]
    ]),

    rule(".sidebar", [
      ["width", "250px"],
      ["padding", "20px"]
    ]),

    rule(".sidebar h3", [
      ["margin-top", "1.5em"]
    ]),

    rule(".sidebar ul", [
      ["list-style-type", "none"],
      ["padding-left", "0"]
    ]),

    rule(".sidebar li", [
      ["margin-bottom", "5px"]
    ]),

    rule(".sidebar .toctree-l1 a", [
      ["text-decoration", "none"]
    ]),

    rule(".sidebar .toctree-l1.current a", [
      ["font-weight", "bold"]
    ]),

    rule(".sidebar .caption", [
      ["role", "heading"],
      ["font-weight", "bold"],
      ["margin-top", "20px"]
    ]),

    rule(".search", [
      ["margin-top", "10px"]
    ]),

    rule('.search input[type="text"]', [
      ["width", "100%"],
      ["box-sizing", "border-box"]
    ]),

    rule(".document", [
      ["flex-grow", "1"],
      ["padding", "20px"]
    ]),

    rule(".documentwrapper", [
      ["display", "flex"]
    ]),

    rule(".bodywrapper", [
      ["flex-grow", "1"]
    ]),

    rule(".body", [
      ["role", "main"]
    ]),

    rule(".section", [
      ["margin-bottom", "30px"]
    ]),

    rule(".section h1", [
      ["border-bottom", "1px solid #ccc"],
      ["padding-bottom", "10px"]
    ]),

    rule(".highlight-default", [
      ["background-color", "#f5f5f5"],
      ["padding", "10px"],
      ["overflow-x", "auto"]
    ]),

    rule(".highlight pre", [
      ["margin", "0"],
      ["white-space", "pre"]
    ]),

    rule(".footer-wrapper", [
      ["clear", "both"]
    ]),

    rule(".footer", [
      ["display", "flex"],
      ["justify-content", "space-between"],
      ["align-items", "center"],
      ["padding", "10px"],
      ["border-top", "1px solid #ccc"]
    ]),

    rule(".footer .left", [
      ["flex", "1"]
    ]),

    rule(".footer .right", [
      ["flex", "1"],
      ["text-align", "right"]
    ]),

    rule(".clearer", [
      ["clear", "both"]
    ])
  ]
end

# Serialisiert die Bloecke zu CSS-Text. Aufeinanderfolgende Kommentare
# bilden einen Block, alle Bloecke werden durch Leerzeilen getrennt.
def render(blocks)
  groups = []
  blocks.each do |block|
    if block[:kind] == :comment && groups.last && groups.last.first[:kind] == :comment
      groups.last << block
    else
      groups << [block]
    end
  end

  groups.map do |group|
    group.map do |block|
      if block[:kind] == :comment
        "/* #{block[:text]} */"
      else
        lines = ["#{block[:selector]} {"]
        block[:decls].each { |prop, value| lines << "  #{prop}: #{value};" }
        lines << "}"
        lines.join("\n")
      end
    end.join("\n")
  end.join("\n\n") + "\n"
end

def main(argv)
  target = argv[0] || "firstscript.css"
  css = render(build_stylesheet)
  File.write(target, css)
  css
end

if __FILE__ == $PROGRAM_NAME
  main(ARGV)
end
