#!/usr/bin/env perl
# abstraction-provenance: {"artifact_sha256": "a965ebf23f70ce3bc94a19802b2a37bfe420cb169e7466242897c9046854245c", "source_sha256": "3ab2bd948a34d1c5498ef8ae811054ea99ec36d6fedb19125e2d8c02b29d9e1d", "target_language": "perl5"}
# 1781743218784_0122af_023e80_016765_04d26f_01e56d_19bc8b_ef3741_dea725.tcl — portiert nach perl5
# Quelle: tcl, Projects@abstractions:tcl/1781743218784_0122af_023e80_016765_04d26f_01e56d_19bc8b_ef3741_dea725.tcl
# Erzeugt: 2026-12-19 durch ABSTRACTIONS_MANAGER.py

use strict;
use warnings;

# abstraction-provenance: {"artifact_sha256": "6cb07707ecbb5ee42e7b7b36eaa7e2111a49773a1a622d90f08cb8c73c20e435", "source_sha256": "dea72591cf00197f6909044b996e373f7d35b510ac1c44edf22285ba967c1b4c", "target_language": "tcl"}
# 1781743218784_0122af_023e80_016765_04d26f_01e56d_19bc8b_ef3741.js — portiert nach Tcl
# Quelle: javascript, Projects@abstractions:javascript/1781743218784_0122af_023e80_016765_04d26f_01e56d_19bc8b_ef3741.js
# Erzeugt: 2026-12-19 durch ABSTRACTIONS_MANAGER.py

# Prüfe Aufrufparameter
if (@ARGV != 1) {
    print STDERR "Aufruf: $0 <Ausgabedatei>\n";
    exit 1;
}

my $output_path = $ARGV[0];

# HTML-Inhalt
my $htmlContent = <<'END_HTML';
<!DOCTYPE html>
<html lang="de">
<head>
<meta charset="UTF-8">
<title>Secret-Vault Public</title>
<style>
body { font-family: sans-serif; padding: 20px; }
textarea { width: 100%; height: 200px; }
input[type="text"], input[type="password"], button { margin: 5px 0; padding: 5px; }
</style>
</head>
<body>
<h1 id="title">Secret-Vault Public</h1>
<p id="sub">Verschlüsselte Secret-Vault (AES-256-GCM, PBKDF2) — alles im Browser, kein Server.</p>

<h2 id="hOpen">Öffnen oder neu</h2>
<input type="password" id="pass" placeholder="Passphrase">
<input type="file" id="file">
<p><textarea id="blob" placeholder="…oder Base64 hier einfügen"></textarea></p>
<button id="open">Öffnen / Entschlüsseln</button>
<button id="neu">Neuer leerer Vault</button>

<h2 id="hEdit">Inhalt</h2>
<div id="providers"></div>
<button id="addProv">+ Anbieter</button>

<h2 id="hSave">Speichern / Export</h2>
<button id="enc">Verschlüsseln</button>
<button id="dl">Als .svpb herunterladen</button>
<button id="exp">Klartext-JSON exportieren</button>

<h2 id="result">Ergebnis (zum Kopieren/Speichern)</h2>
<textarea id="result" readonly></textarea>

<p id="foot">Eigenes Format (PBKDF2). Nicht kompatibel mit dem scrypt-Python-Tool. Sicherheit liegt in der Passphrase; Inhalt ohne sie nicht wiederherstellbar.</p>

<script>
const T = {
 title:{de:"Secret-Vault Public",en:"Secret-Vault Public"},
 sub:{de:"Verschlüsselte Secret-Vault (AES-256-GCM, PBKDF2) — alles im Browser, kein Server.",en:"Encrypted secret vault (AES-256-GCM, PBKDF2) — fully in the browser, no server."},
 hOpen:{de:"Öffnen oder neu",en:"Open or new"},
 pass:{de:"Passphrase",en:"Passphrase"},
 file:{de:"Vault laden (Datei oder Base64 einfügen)",en:"Load vault (file or paste Base64)"},
 blob:{de:"…oder Base64 hier einfügen",en:"…or paste Base64 here"},
 open:{de:"Öffnen / Entschlüsseln",en:"Open / Decrypt"},
 neu:{de:"Neuer leerer Vault",en:"New empty vault"},
 hEdit:{de:"Inhalt",en:"Content"},
 newProv:{de:"Neuer Anbieter (Name)",en:"New provider (name)"},
 addProv:{de:"+ Anbieter",en:"+ Provider"},
 hSave:{de:"Speichern / Export",en:"Save / Export"},
 enc:{de:"Verschlüsseln",en:"Encrypt"},
 dl:{de:"Als .svpb herunterladen",en:"Download as .svpb"},
 exp:{de:"Klartext-JSON exportieren",en:"Export plaintext JSON"},
 result:{de:"Ergebnis (zum Kopieren/Speichern)",en:"Result (to copy/save)"},
 foot:{de:"Eigenes Format (PBKDF2). Nicht kompatibel mit dem scrypt-Python-Tool. Sicherheit liegt in der Passphrase; Inhalt ohne sie nicht wiederherstellbar.",en:"Own format (PBKDF2). Not compatible with the scrypt Python tool. Security rests on the passphrase; content is unrecoverable without it."},
 needPass:{de:"Passphrase eingeben.",en:"Enter a passphrase."},
 noInput:{de:"Datei laden oder Base64 einfügen.",en:"Load a file or paste Base64."},
 bad:{de:"Falsche Passphrase oder ungültiger Vault.",en:"Wrong passphrase or invalid vault."},
 opened:{de:"Geöffnet.",en:"Opened."},
 created:{de:"Neuer Vault angelegt.",en:"New vault created."},
 encrypted:{de:"Verschlüsselt — unten kopieren oder herunterladen.",en:"Encrypted — copy below or download."},
 needOpen:{de:"Erst öffnen/anlegen.",en:"Open/create first."},
 field:{de:"Feld",en:"field"}, value:{de:"Wert",en:"value"},
 addField:{de:"+ Feld",en:"+ field"}, del:{de:"✕",en:"✕"},
 newField:{de:"neues Feld",en:"new field"}, newValue:{de:"Wert",en:"value"}
};
</script>
</body>
</html>
END_HTML

# Versuche, die HTML-Datei zu schreiben
if (eval {
    open(my $fh, '>', $output_path) or die "Kann Datei $output_path nicht öffnen: $!";
    print $fh $htmlContent;
    close($fh);
    1;
}) {
    exit 0;
} else {
    print STDERR "Fehler beim Schreiben der Datei: $@\n";
    exit 1;
}
