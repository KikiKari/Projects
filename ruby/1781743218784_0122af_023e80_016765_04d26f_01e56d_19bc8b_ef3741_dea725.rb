#!/usr/bin/env ruby
# abstraction-provenance: {"artifact_sha256": "4dc1129e817da9f5fed2f2fa764e1b8ea4a50ef0558e4bb5a5687d31f5e13c09", "source_sha256": "9acc326aa5df6bb4adbcf58f0b60a9562a06b1ed7fd77dcfcfde87487096468b", "target_language": "ruby"}
# 1781743218784_0122af_023e80_016765_04d26f_01e56d_19bc8b_ef3741_dea725.pl — portiert nach ruby
# Quelle: perl5, Projects@abstractions:perl5/1781743218784_0122af_023e80_016765_04d26f_01e56d_19bc8b_ef3741_dea725.pl
# Erzeugt: 2026-12-19 durch ABSTRACTIONS_MANAGER.py

# abstraction-provenance: {"artifact_sha256": "41ba2439ebd2f42169cb1b4c1deb8bbfc1cc1af78f8b722d5593567d20c7a9cf", "source_sha256": "dea72591cf00197f6909044b996e373f7d35b510ac1c44edf22285ba967c1b4c", "target_language": "ruby"}
# 1781743218784_0122af_023e80_016765_04d26f_01e56d_19bc8b_ef3741.js — portiert nach ruby
# Quelle: javascript, Projects@abstractions:javascript/1781743218784_0122af_023e80_016765_04d26f_01e56d_19bc8b_ef3741.js
# Erzeugt: 2026-12-19 durch ABSTRACTIONS_MANAGER.py

# Prüfe Aufrufparameter
if ARGV.length != 1
  warn "Aufruf: #{$0} <Ausgabedatei>"
  exit(1)
end

output_path = ARGV[0]

# HTML-Inhalt
html_content
