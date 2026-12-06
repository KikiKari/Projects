#!/usr/bin/env ruby
# abstraction-provenance: {"artifact_sha256": "841a3eee16fcfe23c5f7e71b9715ba73fe13cbd72c047f3488f0852f1ee25782", "source_sha256": "4dd897ff55d288e03d461490f231062fb264a48b353a80dc6b886e87fd068811", "target_language": "ruby"}
# tree_fallback.py — portiert nach ruby
# Quelle: python, OpenClaw@gateway2:db-maintainer/scripts/tree_fallback.py
# Erzeugt: 2026-12-06 durch ABSTRACTIONS_MANAGER.py

# Fallback tree generator for when the `tree` binary is unavailable.
# Produces output similar to `tree -a -L <depth>` and writes it to
# important/openclaw-tree.txt with a timestamp header.

require "pathname"
require "fileutils"

WORKSPACE = Pathname.new("/workspace")
DEPTH = 6
SKIP = %w[.git node_modules __pycache__ venv .cache .npm .local].freeze
OUT = WORKSPACE.join("important", "openclaw-tree.txt")

def walk(path, prefix = "", depth = 0)
  lines = []
  return lines if depth >= DEPTH

  begin
    entries = path.children.sort_by { |p| [p.directory? ? 0 : 1, p.basename.to_s] }
  rescue SystemCallError, IOError
    return lines
  end

  entries = entries.reject { |e| SKIP.include?(e.basename.to_s) }

  entries.each_with_index do |entry, i|
    last = i == entries.length - 1
    connector = last ? "└── " : "├── "
    suffix = entry.directory? ? "/" : ""
    lines << "#{prefix}#{connector}#{entry.basename}#{suffix}"

    if entry.directory? && !entry.symlink?
      extension = last ? "    " : "│   "
      lines.concat(walk(entry, prefix + extension, depth + 1))
    end
  end

  lines
end

def timestamp
  now = Time.now
  base = now.strftime("%Y-%m-%dT%H:%M:%S")
  now.usec.zero? ? base : "#{base}.#{format('%06d', now.usec)}"
end

def main
  lines = [WORKSPACE.to_s]
  lines.concat(walk(WORKSPACE))
  body = lines.join("\n") + "\n"
  header = "# OpenClaw Workspace Tree\n" \
           "# Generiert: #{timestamp}\n" \
           "# Fallback (tree binary nicht verfuegbar), Tiefe #{DEPTH}\n" \
           "# Diese Datei wird automatisch von db-maintainer aktualisiert\n\n"

  FileUtils.mkdir_p(OUT.dirname.to_s)
  File.write(OUT.to_s, header + body)
  puts "openclaw-tree.txt aktualisiert (Fallback): #{OUT} (#{lines.length} Eintraege)"
end

if __FILE__ == $PROGRAM_NAME
  main
end
