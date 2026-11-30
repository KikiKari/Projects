#!/usr/bin/perl
# abstraction-provenance: {"artifact_sha256": "340f85f8474f1316b2ad1b3e39f874b6b4643c3e2a19dc3680694350cf0fa5e3", "source_sha256": "85c10749ac4985dfb3dc810211a5e3ccc7a7f2467f05476cc255a24ddf0989a8", "target_language": "perl5"}
# telegram-monitor-uebersicht.css — portiert nach perl5
# Quelle: css, Projects@abstractions:css/telegram-monitor-uebersicht.css
# Erzeugt: 2026-11-30 durch ABSTRACTIONS_MANAGER.py

use strict;
use warnings;

# telegram-monitor-uebersicht.css generator
# Erzeugt die CSS-Datei dynamisch

sub generate_css {
    my $css = '';
    
    # Root-Variablen
    $css .= ":root{\n";
    $css .= "  --bg:#ffffff; --soft:#f6f7f9; --line:#e3e6ea; --text:#16191d; --muted:#6b7280;\n";
    $css .= "  --accent:#2481cc; --accent-soft:#e8f2fb; --discord:#5865f2; --discord-soft:#eceefe;\n";
    $css .= "  --ok:#15803d; --ok-soft:#e7f6ec; --err:#b91c1c; --err-soft:#fdeceb;\n";
    $css .= "  --warn:#b45309; --warn-soft:#fdf3e3;\n";
    $css .= "  color-scheme: light;\n";
    $css .= "}\n\n";
    
    # Allgemeine Styles
    $css .= "*{box-sizing:border-box}\n";
    $css .= "body{margin:0;background:var(--bg);color:var(--text);\n";
    $css .= "     font:15px/1.55 -apple-system,BlinkMacSystemFont,\"Segoe UI\",Roboto,sans-serif}\n";
    $css .= ".wrap{max-width:940px;margin:0 auto;padding:4px 2px 40px}\n";
    $css .= "h1{font-size:20px;margin:0 0 4px}\n";
    $css .= "h2{font-size:14px;margin:26px 0 10px;text-transform:uppercase;letter-spacing:.05em;\n";
    $css .= "   color:var(--muted);font-weight:650}\n";
    $css .= ".sub{color:var(--muted);font-size:13px;margin:0 0 12px}\n";
    $css .= ".bar{display:flex;gap:8px;flex-wrap:wrap;align-items:center;margin:12px 0 6px}\n";
    $css .= "select,input{font:inherit;border:1px solid var(--line);border-radius:8px;padding:7px 10px;\n";
    $css .= "             background:var(--bg);color:var(--text)}\n";
    $css .= "button{font:inherit;font-weight:600;border:1px solid var(--line);background:var(--bg);\n";
    $css .= "       color:var(--text);border-radius:8px;padding:7px 13px;cursor:pointer}\n";
    $css .= "button.primary{background:var(--accent);border-color:var(--accent);color:#fff}\n";
    $css .= "button:disabled{opacity:.55;cursor:default}\n";
    $css .= ".live{display:inline-flex;align-items:center;gap:7px;font-size:12.5px;color:var(--muted);\n";
    $css .= "      font-weight:600}\n";
    $css .= ".dot{width:9px;height:9px;border-radius:50%;background:var(--ok);\n";
    $css .= "     animation:pulse 1.8s infinite}\n";
    $css .= ".dot.paused{background:var(--muted);animation:none}\n";
    $css .= ".dot.err{background:var(--err);animation:none}\n";
    $css .= "\@keyframes pulse{0%,100%{opacity:1}50%{opacity:.3}}\n";
    $css .= ".chips{display:flex;gap:6px;flex-wrap:wrap;margin:8px 0 4px}\n";
    $css .= ".chip{font-size:11.5px;padding:3px 9px;border-radius:99px;background:var(--ok-soft);\n";
    $css .= "      color:var(--ok);font-weight:650}\n";
    $css .= ".chip.off{background:var(--soft);color:var(--muted)}\n";
    $css .= ".chip.mode{background:var(--accent-soft);color:var(--accent)}\n";
    $css .= ".chip.warn{background:var(--warn-soft);color:var(--warn)}\n";
    $css .= ".card{border:1px solid var(--line);border-radius:12px;padding:14px 16px;margin-bottom:10px}\n";
    $css .= ".head{display:flex;gap:11px;align-items:flex-start}\n";
    $css .= ".avatar{width:38px;height:38px;border-radius:50%;object-fit:cover;background:var(--soft);flex:none}\n";
    $css .= ".title{font-weight:650;font-size:15px;display:flex;gap:7px;align-items:center;flex-wrap:wrap}\n";
    $css .= ".meta{color:var(--muted);font-size:12.5px;margin-top:2px}\n";
    $css .= ".desc{font-size:13.5px;margin-top:7px;white-space:pre-wrap}\n";
    $css .= ".tag{font-size:11px;padding:2px 7px;border-radius:5px;background:var(--soft);\n";
    $css .= "     color:var(--muted);font-weight:650}\n";
    $css .= ".tag.tg{background:var(--accent-soft);color:var(--accent)}\n";
    $css .= ".tag.dc{background:var(--discord-soft);color:var(--discord)}\n";
    $css .= ".tag.ok{background:var(--ok-soft);color:var(--ok)}\n";
    $css .= ".tag.no{background:var(--err-soft);color:var(--err)}\n";
    $css .= ".score{font-variant-numeric:tabular-nums;font-size:11.5px;color:var(--muted);\n";
    $css .= "       border:1px solid var(--line);border-radius:5px;padding:1px 6px}\n";
    $css .= ".stream{max-height:430px;overflow:auto;border:1px solid var(--line);border-radius:10px;\n";
    $css .= "        padding:4px 12px;margin-top:11px;background:var(--soft)}\n";
    $css .= ".post{border-left:3px solid var(--accent-soft);padding:6px 0 6px 11px;margin:9px 0;\n";
    $css .= "      background:var(--bg);border-radius:0 6px 6px 0;padding-right:8px}\n";
    $css .= ".post.fresh{border-left-color:var(--ok);background:#f3fbf5}\n";
    $css .= ".when{color:var(--muted);font-size:12px}\n";
    $css .= ".txt{font-size:13.5px;white-space:pre-wrap;margin-top:3px;word-break:break-word}\n";
    $css .= ".reac{font-size:12px;color:var(--muted);margin-top:4px}\n";
    $css .= ".new-badge{background:var(--ok);color:#fff;font-size:10.5px;font-weight:700;\n";
    $css .= "           padding:1px 6px;border-radius:4px;margin-left:6px}\n";
    $css .= ".empty{color:var(--muted);border:1px dashed var(--line);border-radius:10px;\n";
    $css .= "       padding:16px;text-align:center;font-size:13.5px}\n";
    $css .= ".errbox{background:var(--err-soft);border:1px solid #f5c6c2;color:var(--err);\n";
    $css .= "        padding:9px 12px;border-radius:8px;font-size:13px;margin-top:8px}\n";
    $css .= ".note{background:var(--soft);border:1px solid var(--line);border-radius:10px;\n";
    $css .= "      padding:12px 14px;font-size:13.5px;color:var(--muted);margin-top:18px}\n";
    $css .= ".note b{color:var(--text)}\n";
    $css .= "code{background:var(--soft);padding:1px 5px;border-radius:4px;font-size:12.5px;\n";
    $css .= "     font-family:ui-monospace,SFMono-Regular,Menlo,monospace}\n";
    $css .= "a{color:var(--accent);text-decoration:none} a:hover{text-decoration:underline}\n";
    $css .= "details{margin-top:20px;border:1px solid var(--line);border-radius:12px;padding:12px 14px}\n";
    $css .= "summary{cursor:pointer;font-weight:650;font-size:14px}\n";
    
    return $css;
}

sub write_css_file {
    my ($filename) = @_;
    open(my $fh, '>', $filename) or die "Kann Datei '$filename' nicht öffnen: $!";
    print $fh generate_css();
    close($fh);
}

# Hauptprogramm
my $output_file = $ARGV[0] || 'telegram-monitor-uebersicht.css';
write_css_file($output_file);
print "CSS-Datei wurde erfolgreich erstellt: $output_file\n";
