#!/usr/bin/env raku
# abstraction-provenance: {"artifact_sha256": "7024b58bfc65557509004e3cfd9529b358dc243016df779d69e209f28b4a381a", "source_sha256": "8621f6f7e524474de82b3d877ee62bbcbd9fa3b247b69c437b063b71fa995f5a", "target_language": "perl6"}
# ops-hub-heartbeat.js — portiert nach perl6
# Quelle: javascript, OpenClaw@gateway1:scripts/ops-hub-heartbeat.js
# auch in: OpenClaw@gateway2:scripts/ops-hub-heartbeat.js
# Erzeugt: 2026-12-09 durch ABSTRACTIONS_MANAGER.py

use v6;

# Aktualisiere den Statusbericht mit aktueller Zeit
my $status-path = $?FILE.IO.absolute.dirname.add('../docs/ops-hub/status.md');

sub update-heartbeat() {
  my $content;
  {
    $content = $status-path.slurp;
    CATCH {
      default {
        note "❌ Konnte status.md nicht lesen: " ~ .message;
        return;
      }
    }
  }

  my $dt = DateTime.now(timezone => 'Europe/Berlin');
  my $now = $dt.day ~ '.' ~ $dt.month ~ '.' ~ $dt.year ~ ', ' ~
            sprintf('%02d:%02d:%02d', $dt.hour, $dt.minute, $dt.second);
  my $updated = $content.subst(/(Letzter Heartbeat:) \N*/, { "$0 $now" });

  {
    $status-path.spurt($updated);
    say "✅ Heartbeat aktualisiert: $now";
    CATCH {
      default {
        note "❌ Konnte status.md nicht schreiben: " ~ .message;
      }
    }
  }
}

update-heartbeat();
