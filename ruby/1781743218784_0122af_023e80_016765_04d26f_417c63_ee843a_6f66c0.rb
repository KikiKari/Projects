#!/usr/bin/env ruby
# abstraction-provenance: {"artifact_sha256": "02c2f1462db3d671f491d4f009f80d93b5fd8d579a6e6d7a1cffc8eb3fe081b9", "source_sha256": "6f66c07c1005324965801e3b3d48d0e6df30dbf75fd152d3f9f15bc945fd0c3a", "target_language": "ruby"}
# 1781743218784_0122af_023e80_016765_04d26f_417c63_ee843a.tcl — portiert nach ruby
# Quelle: tcl, Projects@abstractions:tcl/1781743218784_0122af_023e80_016765_04d26f_417c63_ee843a.tcl
# Erzeugt: 2026-12-28 durch ABSTRACTIONS_MANAGER.py

# abstraction-provenance: {"artifact_sha256": "809ff01a88a202f83e6c380906df03d328f255387d29130181cabf04280ff1ba", "source_sha256": "ee843af0cb63ca3975349e3f3cf5dd91c8b80b667359cabe5bd403ab258de927", "target_language": "tcl"}
# 1781743218784_0122af_023e80_016765_04d26f_417c63.js — portiert nach tcl
# Quelle: javascript, Projects@abstractions:javascript/1781743218784_0122af_023e80_016765_04d26f_417c63.js
# Erzeugt: 2026-12-27 durch ABSTRACTIONS_MANAGER.py

# Prüfe Aufrufparameter
if ARGV.length != 1
  $stderr.puts "Aufruf: #{$0} <Ausgabedatei>"
  exit 1
end

# Lies den eingebetteten HTML-Inhalt aus diesem Skript.
script_text = File.read(__FILE__, mode: 'r:UTF-8')

html_lines = []
in_html = false

script_text.each_line("\n") do |line|
  line = line.chomp
  if !in_html
    if line == '#|<!DOCTYPE html>'
      in_html = true
      html_lines << line[2..-1]
    end
  elsif line == '#|</html>'
    html_lines << line[2..-1]
    break
  else
    html_lines << line[2..-1]
  end
end

html_content = html_lines.join("\n")

output_path = ARGV[0]
begin
  File.open(output_path, 'w:UTF-8') do |file|
    file.write(html_content)
  end
rescue => e
  $stderr.puts "Fehler beim Schreiben der Datei #{output_path}"
  exit 1
end
