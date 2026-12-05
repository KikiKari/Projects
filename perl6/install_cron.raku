#!/usr/bin/env raku
# abstraction-provenance: {"artifact_sha256": "9dbed93167fd758bf46467c6c81ab50273b3147f227833211bc0d74ca8dcf0a6", "source_sha256": "77eca70a7a8f9c0ff8dc240b14d8c37999854c241e031b8167e1fcd650cbd334", "target_language": "perl6"}
# install_cron.py — portiert nach perl6
# Quelle: python, OpenClaw@gateway1:skills/db-maintainer/scripts/install_cron.py
# auch in: OpenClaw@gateway2:skills/db-maintainer/scripts/install_cron.py
# Erzeugt: 2026-12-05 durch ABSTRACTIONS_MANAGER.py

use JSON::Fast;

my $CRON_JOB = q:to/END/;
# DB Maintainer - Alle 30 Minuten
*/30 * * * * cd /home/openclaw/.openclaw/workspace && python3 skills/db-maintainer/scripts/db_maintainer.py >> logs/db-maintainer/cron.log 2>&1
END
$CRON_JOB .= trim;

sub install() {
    my $workspace = "/home/openclaw/.openclaw/workspace".IO;
    my $cron-file = $workspace.add("crons", "db-maintainer.cron");

    $cron-file.parent.mkdir unless $cron-file.parent.d;

    $cron-file.spurt($CRON_JOB);

    say "✅ Cron-Job installiert: $cron-file";
    say "   Füge zu crontab hinzu mit: crontab < crons/db-maintainer.cron";

    # Auch in OpenClaw cron registrieren
    my $jobs-json = $workspace.add(".openclaw", "cron", "jobs.json");
    if $jobs-json.e {
        my $jobs = from-json($jobs-json.slurp);

        $jobs<db-maintainer> = {
            schedule => '*/30 * * * *',
            command  => 'python3 skills/db-maintainer/scripts/db_maintainer.py',
            enabled  => True
        };

        $jobs-json.spurt(to-json($jobs, :pretty));
        say "✅ In OpenClaw cron registriert";
    }
}

install();
