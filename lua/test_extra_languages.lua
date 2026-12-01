#!/usr/bin/env lua
-- abstraction-provenance: {"artifact_sha256": "9772642e4e1b6dfd455ea7504171519f239e0ff6592df67d386ec85541da3bcd", "source_sha256": "01bcae7bc0ad87b8c2b4d7818e2408648e9efcbd29bc6bce87a6857d841c8bb3", "target_language": "lua"}
-- test_extra_languages.py — portiert nach lua
-- Quelle: python, OpenClaw@gateway1:skills/script-abstractions-manager/scripts/test_extra_languages.py
-- Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

--[[
Regression checks for the six added languages in the manager runtime.
]]

local unittest = require "unittest"
local mock = require "mock"
local manager = require "ABSTRACTIONS_MANAGER"

local CASES = {
  java = {"class A {\n int x;\n void f() {\n x = 1;\n }\n}", "class A {\n int x;\n void f( {\n x = 1;\n }\n}"},
  c = {"int main(void) {\n int x = 1;\n x++;\n return x;\n}", "int main(void) {\n int x = ;\n x++;\n return x;\n}"},
  cpp = {"int main() {\n int x = 1;\n x++;\n return x;\n}", "int main() {\n int x = ;\n x++;\n return x;\n}"},
  php = {"<?php\n$x = 1;\n$x++;\necho $x;\n?>", "<?php\n$x = ;\n$x++;\necho $x;\n?>"},
  fsharp = {"let x = 1\nlet y = 2\nlet z = x + y\nprintfn \"%d\" z\nlet t = z + 1", "let x =\nlet y = 2\nlet z = x + y\nprintfn \"%d\" z\nlet t = z + 1"},
  css = {"a {\n color: red;\n background: white;\n margin: 1px;\n padding: 2px;\n}", "a {\n color: red;\n background: white;\n margin: 1px;\n padding: 2px;\n"}
}

local ExtraLanguageTests = unittest.TestCase:extend()

function ExtraLanguageTests:test_valid_and_invalid_parser_results()
  for lang, valid_invalid in pairs(CASES) do
    local valid = valid_invalid[1]
    local invalid = valid_invalid[2]
    self:subTest({language = lang}, function()
      self:assertTrue(manager.erzeugnis_pruefen(valid, lang)[1])
      self:assertFalse(manager.erzeugnis_pruefen(invalid, lang)[1])
    end)
  end
end

function ExtraLanguageTests:test_css_target_requires_html_with_style()
  self:assertIn('css', manager.zielsprachen_fuer('html', '<style>a {color:red}</style>'))
  self:assertNotIn('css', manager.zielsprachen_fuer('html', '<div>without style</div>'))
  self:assertNotIn('css', manager.zielsprachen_fuer('python', 'print(1)'))
end

function ExtraLanguageTests:test_missing_validator_is_not_accepted()
  local original_run = manager.subprocess.run
  manager.subprocess.run = function(...) 
    error("validator unavailable")
  end
  
  local success, result = pcall(function()
    return manager.erzeugnis_pruefen(CASES.java[1], 'java')
  end)
  
  manager.subprocess.run = original_run
  
  if success then
    self:assertFalse(result[1])
  else
    self:fail("Expected function to return false, but got an error")
  end
end

return ExtraLanguageTests
