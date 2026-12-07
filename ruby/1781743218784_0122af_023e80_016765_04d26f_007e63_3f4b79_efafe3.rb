#!/usr/bin/env ruby
# abstraction-provenance: {"artifact_sha256": "7e31a04789c285ec6887cd1d07d3690f43a66aea69e3f1b3e6a2215d8bd130f9", "source_sha256": "6611e5724c39196649570127610f1e49225d2b2d810dd1cc9710d5889250eb2e", "target_language": "ruby"}
# 1781743218784_0122af_023e80_016765_04d26f_007e63_3f4b79_efafe3.tcl — portiert nach ruby
# Quelle: tcl, Projects@abstractions:tcl/1781743218784_0122af_023e80_016765_04d26f_007e63_3f4b79_efafe3.tcl
# Erzeugt: 2026-12-07 durch ABSTRACTIONS_MANAGER.py

# abstraction-provenance: {"artifact_sha256": "71a934b160fd3a3023c1cb9b271340708fa896a53b2b0968be4ac250c03cc3cb", "source_sha256": "efafe343a9070d8b6d560c31c8562f3bda182f4465edc0e6ccba3972193c3b0a", "target_language": "tcl"}
# 1781743218784_0122af_023e80_016765_04d26f_007e63_3f4b79.js — portiert nach tcl
# Quelle: javascript, Projects@abstractions:javascript/1781743218784_0122af_023e80_016765_04d26f_007e63_3f4b79.js
# Erzeugt: 2026-12-05 durch ABSTRACTIONS_MANAGER.py

require 'base64'
require 'json'
require 'openssl'

# AES-GCM decryption helper
def decrypt_b64(raw_b64, pw)
  raw = Base64.decode64(raw_b64)
  raise "magic" unless raw.start_with?("SVPB1")
  
  salt = raw[5..20]
  iv = raw[21..32]
  ciphertext = raw[33..-1]
  
  # Derive key using PBKDF2 with SHA-256, 10000 iterations, 32-byte key
  key = OpenSSL::PKCS5.pbkdf2_hmac(pw, salt, 10000, 32, "sha256")
  
  cipher = OpenSSL::Cipher.new('aes-256-gcm')
  cipher.decrypt
  cipher.key = key
  cipher.iv = iv
  cipher.auth_tag = ciphertext[-16..-1]
  plaintext = cipher.update(ciphertext[0...-16]) + cipher.final
  
  JSON.parse(plaintext)
end

# HTML escaping function
def esc(s)
  return "" if s.nil?
  s = s.to_s
  s.gsub(/[&<>"]/) do |c|
    case c
    when '&' then '&amp;'
    when '<' then '&lt;'
    when '>' then '&gt;'
    when '"' then '&quot;'
    end
  end
end

# Simulated VAULT object
class Vault
  attr_accessor :providers, :meta
  
  def initialize
    @providers = {}
    @meta = {}
  end
end

# Simulated translation function
def tr(key)
  translations = {
    "needPass" => "Password required",
    "opened" => "Vault opened successfully",
    "bad" => "Invalid vault or password",
    "del" => "Delete",
    "newField" => "New Field"
  }
  translations[key] || key
end

# Simulated renderEditor function
def render_editor(vault, root_element_id = "provs")
  editor = document_get_element_by_id("editor")
  out = document_get_element_by_id("out")
  editor.class_list.remove("hide") if editor
  out.class_list.remove("hide") if out
  
  root = document_get_element_by_id(root_element_id)
  root.inner_html = "" if root
  
  vault.providers.each do |name, fields|
    d = document_create_element("div")
    d.class_name = "prov"
    
    rows = ""
    fields.each do |k, v|
      rows += "<div class=\"kv\">#{esc(k)}: #{esc(v)}</div>"
    end
    
    d.inner_html = "<h3>#{esc(name)}</h3>#{rows}<div class=\"row\"><button data-addf=\"#{esc(name)}\">#{tr("newField")}</button></div>"
    root.appendChild(d) if root
  end
end

# Simulated DOM functions
def document_get_element_by_id(id)
  # In a real implementation, this would interact with the DOM
  # For now, return a mock object
  MockElement.new(id)
end

def document_create_element(tag)
  MockElement.new(tag)
end

class MockElement
  attr_accessor :inner_html, :class_name, :dataset
  
  def initialize(id)
    @id = id
    @inner_html = ""
    @class_name = ""
    @dataset = {}
    @children = []
  end
  
  def class_list
    self
  end
  
  def remove(class_name)
    @class_name = @class_name.gsub(class_name, '').strip
  end
  
  def appendChild(child)
    @children << child
  end
  
  def querySelectorAll(selector)
    # Simplified implementation
    []
  end
end

# Event handlers simulation
def setup_event_handlers(vault)
  # File input handler
  file_input = document_get_element_by_id("file")
  file_input.onchange = lambda do |e|
    f = e.target.files[0]
    return unless f
    r = FileReader.new
    r.onload = lambda do
      blob = document_get_element_by_id("blob")
      blob.value = r.result.strip
    end
    r.readAsText(f)
  end
  
  # Open button handler
  open_btn = document_get_element_by_id("openBtn")
  open_btn.onclick = lambda do
    m = document_get_element_by_id("openMsg")
    m.class_name = "msg"
    m.text_content = ""
    
    pass = document_get_element_by_id("pass")
    blob = document_get_element_by_id("blob")
    
    unless pass.value
      m.class_name = "msg err"
      m.text_content = tr("needPass")
      return
    end
    
    unless blob.value.strip
      m.class_name = "msg err"
      m.text_content = "No vault data"
      return
    end
    
    begin
      vault.providers = {}
      vault.meta = {}
      vault = decrypt_b64(blob.value, pass.value)
      vault.providers = {} unless vault.providers
      render_editor(vault)
      m.class_name = "msg ok"
      m.text_content = tr("opened")
    rescue => err
      m.class_name = "msg err"
      m.text_content = tr("bad")
    end
  end
  
  # New button handler
  new_btn = document_get_element_by_id("newBtn")
  new_btn.onclick = lambda do
    vault = Vault.new
    vault.meta = {
      "created" => Time.now.utc.strftime("%Y-%m-%d"),
      "format" => "SVPB1"
    }
    vault.providers = {}
    render_editor(vault)
  end
  
  # Add provider button handler
  add_prov_btn = document_get_element_by_id("addProvBtn")
  new_prov = document_get_element_by_id("newProv")
  add_prov_btn.onclick = lambda do
    return unless vault
    n = new_prov.value.strip
    unless n.empty?
      vault.providers[n] = {} unless vault.providers[n]
      new_prov.value = ""
      render_editor(vault)
    end
  end
  
  # Encryption button handler
  enc_btn = document_get_element_by_id("encBtn")
  enc_btn.onclick = lambda do
    # Encryption logic would go here
  end
  
  # Download button handler
  dl_btn = document_get_element_by_id("dlBtn")
  result = document_get_element_by_id("result")
  dl_btn.onclick = lambda do
    return unless result.value
    begin
      # Download logic would go here
    rescue => e
    end
  end
  
  # Export button handler
  exp_btn = document_get_element_by_id("expBtn")
  exp_btn.onclick = lambda do
    return unless vault
    result.value = JSON.pretty_generate(vault)
  end
end

# Main execution
vault = Vault.new
setup_event_handlers(vault)
