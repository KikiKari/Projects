#!/usr/bin/env ruby
# abstraction-provenance: {"artifact_sha256": "70c2cd1bc1e06c175ba631c6c51cc1e40015c00c1ec438b9f5d42422f054a1f1", "source_sha256": "045f73ed5e6b97292b82332c0842337c98f9373aaa6bbe92cbfef081271c1d86", "target_language": "ruby"}
# 1781743218784.css — portiert nach ruby
# Quelle: css, Projects@abstractions:css/1781743218784.css
# Erzeugt: 2026-11-30 durch ABSTRACTIONS_MANAGER.py

# abstraction-provenance: {"artifact_sha256": "0e3c4358de48ef01be55c7ac9f2668a9a05e21aab197a1e4ff11c329288d4b64", "source_sha256": "2a82782dc0bc8e7bc041efbc542fd6f2c6d8be90ca245422d2b709c3e5030641", "target_language": "ruby"}
# 1781743218784.html — portiert nach css
# Quelle: html, Projects@secret-vault-public:secret-vault-public/versions/1781743218784.html
# Erzeugt: 2026-11-26 durch ABSTRACTIONS_MANAGER.py

class CSSGenerator
  def initialize
    @variables = {
      'ink' => '#1b1c1f',
      'muted' => '#6c6e75',
      'faint' => '#9a9ca3',
      'card' => '#fff',
      'line' => '#e9eaee',
      'accent' => '#5b5bd6',
      'accent2' => '#7c5cff',
      'ok' => '#22a06b',
      'err' => '#e0533d',
      'radius' => '16px',
      'shadow' => '0 1px 2px rgba(20,20,40,.04),0 6px 20px rgba(20,20,40,.06)'
    }
  end

  def generate_css
    css = []
    
    # Root variables
    css << ":root {"
    css << "  color-scheme: light;"
    @variables.each do |key, value|
      css << "  --#{key}: #{value};"
    end
    css << "}"
    css << ""
    
    # Universal selector
    css << "* {"
    css << "  box-sizing: border-box;"
    css << "}"
    css << ""
    
    # Body styles
    css << "body {"
    css << "  margin: 0;"
    css << "  font-family: -apple-system,BlinkMacSystemFont,\"Segoe UI\",Roboto,Helvetica,Arial,sans-serif;"
    css << "  color: var(--ink);"
    css << "  min-height: 100vh;"
    css << "  background: radial-gradient(1100px 560px at 100% -10%,#e8ecff 0%,rgba(232,236,255,0) 55%),linear-gradient(180deg,#eef1f6,#f7f7f8 42%);"
    css << "  background-attachment: fixed;"
    css << "}"
    css << ""
    
    # Wrap class
    css << ".wrap {"
    css << "  max-width: 820px;"
    css << "  margin: 0 auto;"
    css << "  padding: 24px 18px 70px;"
    css << "}"
    css << ""
    
    # Brand styles
    css << ".brand {"
    css << "  display: flex;"
    css << "  align-items: center;"
    css << "  gap: 12px;"
    css << "  margin-bottom: 4px;"
    css << "}"
    css << ""
    
    # Mark styles
    css << ".mark {"
    css << "  width: 32px;"
    css << "  height: 32px;"
    css << "  border-radius: 9px;"
    css << "  background: linear-gradient(135deg,var(--accent),var(--accent2));"
    css << "  box-shadow: 0 4px 12px rgba(91,91,214,.35);"
    css << "  position: relative;"
    css << "  flex: 0 0 auto;"
    css << "}"
    css << ""
    
    css << ".mark:after {"
    css << "  content: \"\";"
    css << "  position: absolute;"
    css << "  inset: 8px;"
    css << "  border-radius: 4px;"
    css << "  border: 2px solid rgba(255,255,255,.92);"
    css << "}"
    css << ""
    
    # Heading styles
    css << "h1 {"
    css << "  font-size: 21px;"
    css << "  margin: 0;"
    css << "  font-weight: 700;"
    css << "}"
    css << ""
    
    # Sub heading
    css << ".sub {"
    css << "  color: var(--muted);"
    css << "  font-size: 13px;"
    css << "  margin: 2px 0 16px;"
    css << "}"
    css << ""
    
    # Card styles
    css << ".card {"
    css << "  background: var(--card);"
    css << "  border: 1px solid var(--line);"
    css << "  border-radius: var(--radius);"
    css << "  box-shadow: var(--shadow);"
    css << "  padding: 16px;"
    css << "  margin-bottom: 14px;"
    css << "}"
    css << ""
    
    css << ".card h2 {"
    css << "  font-size: 14px;"
    css << "  margin: 0 0 10px;"
    css << "}"
    css << ""
    
    # Label styles
    css << "label.lab {"
    css << "  display: block;"
    css << "  font-size: 12px;"
    css << "  font-weight: 600;"
    css << "  color: var(--muted);"
    css << "  margin: 8px 0 3px;"
    css << "}"
    css << ""
    
    # Input and textarea styles
    css << "input, textarea {"
    css << "  width: 100%;"
    css << "  font-size: 13px;"
    css << "  padding: 8px 10px;"
    css << "  border: 1px solid var(--line);"
    css << "  border-radius: 9px;"
    css << "  font-family: ui-monospace,Menlo,Consolas,monospace;"
    css << "  background: #fff;"
    css << "}"
    css << ""
    
    css << "textarea {"
    css << "  min-height: 90px;"
    css << "  white-space: pre;"
    css << "  overflow: auto;"
    css << "}"
    css << ""
    
    # Row styles
    css << ".row {"
    css << "  display: flex;"
    css << "  gap: 8px;"
    css << "  flex-wrap: wrap;"
    css << "  align-items: center;"
    css << "}"
    css << ""
    
    # Button styles
    css << ".btn {"
    css << "  font-size: 13px;"
    css << "  font-weight: 600;"
    css << "  padding: 8px 14px;"
    css << "  border: 1px solid var(--line);"
    css << "  border-radius: 10px;"
    css << "  background: #fff;"
    css << "  cursor: pointer;"
    css << "  box-shadow: var(--shadow);"
    css << "  transition: transform .1s;"
    css << "}"
    css << ""
    
    css << ".btn:hover {"
    css << "  transform: translateY(-1px);"
    css << "}"
    css << ""
    
    css << ".btn.primary {"
    css << "  background: linear-gradient(135deg,var(--accent),var(--accent2));"
    css << "  color: #fff;"
    css << "  border-color: transparent;"
    css << "}"
    css << ""
    
    css << ".btn.sm {"
    css << "  padding: 5px 9px;"
    css << "  font-size: 12px;"
    css << "}"
    css << ""
    
    # Message styles
    css << ".msg {"
    css << "  font-size: 12px;"
    css << "  margin-left: 6px;"
    css << "}"
    css << ""
    
    css << ".msg.ok {"
    css << "  color: var(--ok);"
    css << "}"
    css << ""
    
    css << ".msg.err {"
    css << "  color: var(--err);"
    css << "}"
    css << ""
    
    # Provision styles
    css << ".prov {"
    css << "  border: 1px solid var(--line);"
    css << "  border-radius: 12px;"
    css << "  padding: 10px 12px;"
    css << "  margin-bottom: 10px;"
    css << "}"
    css << ""
    
    css << ".prov h3 {"
    css << "  margin: 0 0 6px;"
    css << "  font-size: 13.5px;"
    css << "  display: flex;"
    css << "  align-items: center;"
    css << "  gap: 8px;"
    css << "}"
    css << ""
    
    # Key-value styles
    css << ".kv {"
    css << "  display: grid;"
    css << "  grid-template-columns: 180px 1fr auto;"
    css << "  gap: 6px;"
    css << "  margin: 4px 0;"
    css << "  align-items: center;"
    css << "}"
    css << ""
    
    css << ".kv input {"
    css << "  font-size: 12px;"
    css << "  padding: 5px 7px;"
    css << "}"
    css << ""
    
    css << ".kv .k {"
    css << "  color: var(--muted);"
    css << "  font-weight: 600;"
    css << "}"
    css << ""
    
    # Muted text
    css << ".muted {"
    css << "  color: var(--faint);"
    css << "  font-size: 13px;"
    css << "}"
    css << ""
    
    # Hide class
    css << ".hide {"
    css << "  display: none;"
    css << "}"
    css << ""
    
    # Footer styles
    css << ".foot {"
    css << "  color: var(--faint);"
    css << "  font-size: 11.5px;"
    css << "  text-align: center;"
    css << "  margin-top: 18px;"
    css << "  line-height: 1.5;"
    css << "}"
    css << ""
    
    # Link styles
    css << "a {"
    css << "  color: var(--accent);"
    css << "}"
    
    css.join("\n")
  end
  
  def write_to_file(filename)
    File.open(filename, 'w') do |file|
      file.write(generate_css)
    end
  end
end

if __FILE__ == $0
  if ARGV.length != 1
    puts "Verwendung: #{$0} <ausgabedatei>"
    exit 1
  end
  
  generator = CSSGenerator.new
  generator.write_to_file(ARGV[0])
end
