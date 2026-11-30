#!/usr/bin/perl
# abstraction-provenance: {"artifact_sha256": "81387efcfc41c7fb7407fef1e02aced82b219e66a295422af4610ffbee9b32ed", "source_sha256": "045f73ed5e6b97292b82332c0842337c98f9373aaa6bbe92cbfef081271c1d86", "target_language": "perl5"}
# 1781743218784.css — portiert nach perl5
# Quelle: css, Projects@abstractions:css/1781743218784.css
# Erzeugt: 2026-11-30 durch ABSTRACTIONS_MANAGER.py

use strict;
use warnings;

# abstraction-provenance: {"artifact_sha256": "0e3c4358de48ef01be55c7ac9f2668a9a05e21aab197a1e4ff11c329288d4b64", "source_sha256": "2a82782dc0bc8e7bc041efbc542fd6f2c6d8be90ca245422d2b709c3e5030641", "target_language": "css"}
# 1781743218784.html — portiert nach css
# Quelle: html, Projects@secret-vault-public:secret-vault-public/versions/1781743218784.html
# Erzeugt: 2026-11-26 durch ABSTRACTIONS_MANAGER.py

sub generate_css {
    my $css = '';

    # Root variables
    $css .= ":root {\n";
    $css .= "  color-scheme: light;\n";
    $css .= "  --ink: #1b1c1f;\n";
    $css .= "  --muted: #6c6e75;\n";
    $css .= "  --faint: #9a9ca3;\n";
    $css .= "  --card: #fff;\n";
    $css .= "  --line: #e9eaee;\n";
    $css .= "  --accent: #5b5bd6;\n";
    $css .= "  --accent2: #7c5cff;\n";
    $css .= "  --ok: #22a06b;\n";
    $css .= "  --err: #e0533d;\n";
    $css .= "  --radius: 16px;\n";
    $css .= "  --shadow: 0 1px 2px rgba(20,20,40,.04),0 6px 20px rgba(20,20,40,.06);\n";
    $css .= "}\n\n";

    # Universal selector
    $css .= "* {\n";
    $css .= "  box-sizing: border-box;\n";
    $css .= "}\n\n";

    # Body styles
    $css .= "body {\n";
    $css .= "  margin: 0;\n";
    $css .= "  font-family: -apple-system,BlinkMacSystemFont,\"Segoe UI\",Roboto,Helvetica,Arial,sans-serif;\n";
    $css .= "  color: var(--ink);\n";
    $css .= "  min-height: 100vh;\n";
    $css .= "  background: radial-gradient(1100px 560px at 100% -10%,#e8ecff 0%,rgba(232,236,255,0) 55%),linear-gradient(180deg,#eef1f6,#f7f7f8 42%);\n";
    $css .= "  background-attachment: fixed;\n";
    $css .= "}\n\n";

    # Wrap class
    $css .= ".wrap {\n";
    $css .= "  max-width: 820px;\n";
    $css .= "  margin: 0 auto;\n";
    $css .= "  padding: 24px 18px 70px;\n";
    $css .= "}\n\n";

    # Brand class
    $css .= ".brand {\n";
    $css .= "  display: flex;\n";
    $css .= "  align-items: center;\n";
    $css .= "  gap: 12px;\n";
    $css .= "  margin-bottom: 4px;\n";
    $css .= "}\n\n";

    # Mark class
    $css .= ".mark {\n";
    $css .= "  width: 32px;\n";
    $css .= "  height: 32px;\n";
    $css .= "  border-radius: 9px;\n";
    $css .= "  background: linear-gradient(135deg,var(--accent),var(--accent2));\n";
    $css .= "  box-shadow: 0 4px 12px rgba(91,91,214,.35);\n";
    $css .= "  position: relative;\n";
    $css .= "  flex: 0 0 auto;\n";
    $css .= "}\n\n";

    # Mark after pseudo-element
    $css .= ".mark:after {\n";
    $css .= "  content: \"\";\n";
    $css .= "  position: absolute;\n";
    $css .= "  inset: 8px;\n";
    $css .= "  border-radius: 4px;\n";
    $css .= "  border: 2px solid rgba(255,255,255,.92);\n";
    $css .= "}\n\n";

    # H1 styles
    $css .= "h1 {\n";
    $css .= "  font-size: 21px;\n";
    $css .= "  margin: 0;\n";
    $css .= "  font-weight: 700;\n";
    $css .= "}\n\n";

    # Sub class
    $css .= ".sub {\n";
    $css .= "  color: var(--muted);\n";
    $css .= "  font-size: 13px;\n";
    $css .= "  margin: 2px 0 16px;\n";
    $css .= "}\n\n";

    # Card class
    $css .= ".card {\n";
    $css .= "  background: var(--card);\n";
    $css .= "  border: 1px solid var(--line);\n";
    $css .= "  border-radius: var(--radius);\n";
    $css .= "  box-shadow: var(--shadow);\n";
    $css .= "  padding: 16px;\n";
    $css .= "  margin-bottom: 14px;\n";
    $css .= "}\n\n";

    # Card h2 styles
    $css .= ".card h2 {\n";
    $css .= "  font-size: 14px;\n";
    $css .= "  margin: 0 0 10px;\n";
    $css .= "}\n\n";

    # Label.lab class
    $css .= "label.lab {\n";
    $css .= "  display: block;\n";
    $css .= "  font-size: 12px;\n";
    $css .= "  font-weight: 600;\n";
    $css .= "  color: var(--muted);\n";
    $css .= "  margin: 8px 0 3px;\n";
    $css .= "}\n\n";

    # Input and textarea styles
    $css .= "input, textarea {\n";
    $css .= "  width: 100%;\n";
    $css .= "  font-size: 13px;\n";
    $css .= "  padding: 8px 10px;\n";
    $css .= "  border: 1px solid var(--line);\n";
    $css .= "  border-radius: 9px;\n";
    $css .= "  font-family: ui-monospace,Menlo,Consolas,monospace;\n";
    $css .= "  background: #fff;\n";
    $css .= "}\n\n";

    # Textarea specific styles
    $css .= "textarea {\n";
    $css .= "  min-height: 90px;\n";
    $css .= "  white-space: pre;\n";
    $css .= "  overflow: auto;\n";
    $css .= "}\n\n";

    # Row class
    $css .= ".row {\n";
    $css .= "  display: flex;\n";
    $css .= "  gap: 8px;\n";
    $css .= "  flex-wrap: wrap;\n";
    $css .= "  align-items: center;\n";
    $css .= "}\n\n";

    # Button styles
    $css .= ".btn {\n";
    $css .= "  font-size: 13px;\n";
    $css .= "  font-weight: 600;\n";
    $css .= "  padding: 8px 14px;\n";
    $css .= "  border: 1px solid var(--line);\n";
    $css .= "  border-radius: 10px;\n";
    $css .= "  background: #fff;\n";
    $css .= "  cursor: pointer;\n";
    $css .= "  box-shadow: var(--shadow);\n";
    $css .= "  transition: transform .1s;\n";
    $css .= "}\n\n";

    # Button hover state
    $css .= ".btn:hover {\n";
    $css .= "  transform: translateY(-1px);\n";
    $css .= "}\n\n";

    # Primary button
    $css .= ".btn.primary {\n";
    $css .= "  background: linear-gradient(135deg,var(--accent),var(--accent2));\n";
    $css .= "  color: #fff;\n";
    $css .= "  border-color: transparent;\n";
    $css .= "}\n\n";

    # Small button
    $css .= ".btn.sm {\n";
    $css .= "  padding: 5px 9px;\n";
    $css .= "  font-size: 12px;\n";
    $css .= "}\n\n";

    # Message styles
    $css .= ".msg {\n";
    $css .= "  font-size: 12px;\n";
    $css .= "  margin-left: 6px;\n";
    $css .= "}\n\n";

    # Ok message
    $css .= ".msg.ok {\n";
    $css .= "  color: var(--ok);\n";
    $css .= "}\n\n";

    # Error message
    $css .= ".msg.err {\n";
    $css .= "  color: var(--err);\n";
    $css .= "}\n\n";

    # Provisioning styles
    $css .= ".prov {\n";
    $css .= "  border: 1px solid var(--line);\n";
    $css .= "  border-radius: 12px;\n";
    $css .= "  padding: 10px 12px;\n";
    $css .= "  margin-bottom: 10px;\n";
    $css .= "}\n\n";

    # Provisioning h3 styles
    $css .= ".prov h3 {\n";
    $css .= "  margin: 0 0 6px;\n";
    $css .= "  font-size: 13.5px;\n";
    $css .= "  display: flex;\n";
    $css .= "  align-items: center;\n";
    $css .= "  gap: 8px;\n";
    $css .= "}\n\n";

    # Key-value styles
    $css .= ".kv {\n";
    $css .= "  display: grid;\n";
    $css .= "  grid-template-columns: 180px 1fr auto;\n";
    $css .= "  gap: 6px;\n";
    $css .= "  margin: 4px 0;\n";
    $css .= "  align-items: center;\n";
    $css .= "}\n\n";

    # Key-value input styles
    $css .= ".kv input {\n";
    $css .= "  font-size: 12px;\n";
    $css .= "  padding: 5px 7px;\n";
    $css .= "}\n\n";

    # Key class
    $css .= ".kv .k {\n";
    $css .= "  color: var(--muted);\n";
    $css .= "  font-weight: 600;\n";
    $css .= "}\n\n";

    # Muted class
    $css .= ".muted {\n";
    $css .= "  color: var(--faint);\n";
    $css .= "  font-size: 13px;\n";
    $css .= "}\n\n";

    # Hide class
    $css .= ".hide {\n";
    $css .= "  display: none;\n";
    $css .= "}\n\n";

    # Footer styles
    $css .= ".foot {\n";
    $css .= "  color: var(--faint);\n";
    $css .= "  font-size: 11.5px;\n";
    $css .= "  text-align: center;\n";
    $css .= "  margin-top: 18px;\n";
    $css .= "  line-height: 1.5;\n";
    $css .= "}\n\n";

    # Anchor styles
    $css .= "a {\n";
    $css .= "  color: var(--accent);\n";
    $css .= "}\n";

    return $css;
}

# Main execution
my $filename = $ARGV[0] || '1781743218784.css';
open my $fh, '>', $filename or die "Cannot open file '$filename': $!";

print $fh generate_css();
close $fh;

print "CSS file generated: $filename\n";
