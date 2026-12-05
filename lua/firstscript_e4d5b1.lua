#!/usr/bin/env lua
-- abstraction-provenance: {"artifact_sha256": "b70d4ab9fdbeeb3fa193a4a2f3210890a8315d02e2318f988f3d30c49bd0ea97", "source_sha256": "e4d5b1fa48d2b5a4217f71d055a55ecd8a55948c9ae0209e4af86e6ed10174f1", "target_language": "lua"}
-- firstscript.css — portiert nach lua
-- Quelle: css, Projects@abstractions:css/firstscript.css
-- Erzeugt: 2026-12-05 durch ABSTRACTIONS_MANAGER.py

-- Erzeugt firstscript.css aus strukturierten Daten.

local comments = {
  'abstraction-provenance: {"artifact_sha256": "96b664068d24498cde08efac2d1c8d644aaa88ad0001ead86722bc09a1e5d1db", "source_sha256": "4f983e18647beafe2b9b2b47b22a387ea65bb995eabb76e5206fc5b0ebb175d2", "target_language": "css"}',
  'firstscript.html — portiert nach css',
  'Quelle: html, OpenClaw@gateway1:skills/scripting-utils/references/eggdrop/firstscript.html',
  'auch in: OpenClaw@gateway2:skills/scripting-utils/references/eggdrop/firstscript.html',
  'Erzeugt: 2026-11-26 durch ABSTRACTIONS_MANAGER.py'
}

local rules = {
  {
    selector = 'body',
    declarations = {
      { 'margin', '0' },
      { 'padding', '0' },
      { 'font-family', 'sans-serif' }
    }
  },
  {
    selector = '.header-wrapper',
    declarations = {
      { 'role', 'banner' }
    }
  },
  {
    selector = '.header',
    declarations = {
      { 'display', 'flex' },
      { 'justify-content', 'space-between' },
      { 'align-items', 'center' },
      { 'padding', '10px' }
    }
  },
  {
    selector = '.headertitle a',
    declarations = {
      { 'text-decoration', 'none' },
      { 'color', 'inherit' }
    }
  },
  {
    selector = '.rel',
    declarations = {
      { 'role', 'navigation' },
      { 'aria-label', 'related navigation' }
    }
  },
  {
    selector = '.content-wrapper',
    declarations = {
      { 'display', 'flex' }
    }
  },
  {
    selector = '.content',
    declarations = {
      { 'display', 'flex' }
    }
  },
  {
    selector = '.sidebar',
    declarations = {
      { 'width', '250px' },
      { 'padding', '20px' }
    }
  },
  {
    selector = '.sidebar h3',
    declarations = {
      { 'margin-top', '1.5em' }
    }
  },
  {
    selector = '.sidebar ul',
    declarations = {
      { 'list-style-type', 'none' },
      { 'padding-left', '0' }
    }
  },
  {
    selector = '.sidebar li',
    declarations = {
      { 'margin-bottom', '5px' }
    }
  },
  {
    selector = '.sidebar .toctree-l1 a',
    declarations = {
      { 'text-decoration', 'none' }
    }
  },
  {
    selector = '.sidebar .toctree-l1.current a',
    declarations = {
      { 'font-weight', 'bold' }
    }
  },
  {
    selector = '.sidebar .caption',
    declarations = {
      { 'role', 'heading' },
      { 'font-weight', 'bold' },
      { 'margin-top', '20px' }
    }
  },
  {
    selector = '.search',
    declarations = {
      { 'margin-top', '10px' }
    }
  },
  {
    selector = '.search input[type="text"]',
    declarations = {
      { 'width', '100%' },
      { 'box-sizing', 'border-box' }
    }
  },
  {
    selector = '.document',
    declarations = {
      { 'flex-grow', '1' },
      { 'padding', '20px' }
    }
  },
  {
    selector = '.documentwrapper',
    declarations = {
      { 'display', 'flex' }
    }
  },
  {
    selector = '.bodywrapper',
    declarations = {
      { 'flex-grow', '1' }
    }
  },
  {
    selector = '.body',
    declarations = {
      { 'role', 'main' }
    }
  },
  {
    selector = '.section',
    declarations = {
      { 'margin-bottom', '30px' }
    }
  },
  {
    selector = '.section h1',
    declarations = {
      { 'border-bottom', '1px solid #ccc' },
      { 'padding-bottom', '10px' }
    }
  },
  {
    selector = '.highlight-default',
    declarations = {
      { 'background-color', '#f5f5f5' },
      { 'padding', '10px' },
      { 'overflow-x', 'auto' }
    }
  },
  {
    selector = '.highlight pre',
    declarations = {
      { 'margin', '0' },
      { 'white-space', 'pre' }
    }
  },
  {
    selector = '.footer-wrapper',
    declarations = {
      { 'clear', 'both' }
    }
  },
  {
    selector = '.footer',
    declarations = {
      { 'display', 'flex' },
      { 'justify-content', 'space-between' },
      { 'align-items', 'center' },
      { 'padding', '10px' },
      { 'border-top', '1px solid #ccc' }
    }
  },
  {
    selector = '.footer .left',
    declarations = {
      { 'flex', '1' }
    }
  },
  {
    selector = '.footer .right',
    declarations = {
      { 'flex', '1' },
      { 'text-align', 'right' }
    }
  },
  {
    selector = '.clearer',
    declarations = {
      { 'clear', 'both' }
    }
  }
}

local function append_comment(out, text)
  out[#out + 1] = '/* ' .. text .. ' */'
end

local function append_rule(out, rule)
  out[#out + 1] = rule.selector .. ' {'
  for _, declaration in ipairs(rule.declarations) do
    out[#out + 1] = '  ' .. declaration[1] .. ': ' .. declaration[2] .. ';'
  end
  out[#out + 1] = '}'
end

local function build_css()
  local out = {}

  for _, comment in ipairs(comments) do
    append_comment(out, comment)
  end

  out[#out + 1] = ''

  for index, rule in ipairs(rules) do
    append_rule(out, rule)
    if index < #rules then
      out[#out + 1] = ''
    end
  end

  return table.concat(out, '\n') .. '\n'
end

local path = arg[1]
if not path then
  io.stderr:write('Usage: lua firstscript.lua <output.css>\n')
  os.exit(1)
end

local file, err = io.open(path, 'w')
if not file then
  io.stderr:write('Cannot open ' .. path .. ': ' .. tostring(err) .. '\n')
  os.exit(1)
end

file:write(build_css())
file:close()
