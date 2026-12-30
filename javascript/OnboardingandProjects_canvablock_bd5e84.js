#!/usr/bin/env node
// abstraction-provenance: {"artifact_sha256": "2152878de42815bba06e1f5a2d9d777889f415028344e55f89b5520c4def3c3a", "source_sha256": "bd5e8471aaea5c0363d9dc02d463bb9457ebc4a5966d80d8e676c05884c60936", "target_language": "javascript"}
// OnboardingandProjects_canvablock.css — portiert nach javascript
// Quelle: css, Projects@abstractions:css/OnboardingandProjects_canvablock.css
// Erzeugt: 2026-12-30 durch ABSTRACTIONS_MANAGER.py

/**
 * Generates OnboardingandProjects_canvablock.css programmatically.
 * Usage: node generate-css.js <output-file>
 */

const fs = require('fs');
const path = require('path');

/**
 * Represents a CSS declaration (property: value)
 */
class Declaration {
  constructor(property, value, important = false) {
    this.property = property;
    this.value = value;
    this.important = important;
  }

  toString(indent = '') {
    const imp = this.important ? ' !important' : '';
    return `${indent}${this.property}: ${this.value}${imp};`;
  }
}

/**
 * Represents a CSS rule (selector { declarations })
 */
class Rule {
  constructor(selector, declarations = []) {
    this.selector = selector;
    this.declarations = declarations;
  }

  addDeclaration(decl) {
    this.declarations.push(decl);
    return this;
  }

  toString(indent = '') {
    if (this.declarations.length === 0) return '';
    const inner = this.declarations
      .map(d => d.toString(indent + '  '))
      .join('\n');
    return `${indent}${this.selector} {\n${inner}\n${indent}}`;
  }
}

/**
 * Represents a CSS at-rule (@keyframes, @media, etc.)
 */
class AtRule {
  constructor(name, params, rules = []) {
    this.name = name;
    this.params = params;
    this.rules = rules;
  }

  addRule(rule) {
    this.rules.push(rule);
    return this;
  }

  toString(indent = '') {
    const inner = this.rules
      .map(r => r.toString(indent + '  '))
      .join('\n');
    return `${indent}@${this.name} ${this.params} {\n${inner}\n${indent}}`;
  }
}

/**
 * Represents a keyframe rule (percentage { declarations })
 */
class KeyframeRule {
  constructor(selectors, declarations = []) {
    this.selectors = Array.isArray(selectors) ? selectors : [selectors];
    this.declarations = declarations;
  }

  addDeclaration(decl) {
    this.declarations.push(decl);
    return this;
  }

  toString(indent = '') {
    if (this.declarations.length === 0) return '';
    const selector = this.selectors.join(', ');
    const inner = this.declarations
      .map(d => d.toString(indent + '  '))
      .join('\n');
    return `${indent}${selector} {\n${inner}\n${indent}}`;
  }
}

/**
 * CSS Stylesheet builder
 */
class Stylesheet {
  constructor() {
    this.rules = [];
  }

  addRule(rule) {
    this.rules.push(rule);
    return this;
  }

  toString() {
    return this.rules
      .map(r => r.toString())
      .filter(s => s.length > 0)
      .join('\n\n');
  }
}

/**
 * Build the complete stylesheet
 */
function buildStylesheet() {
  const sheet = new Stylesheet();

  // :root custom properties
  const root = new Rule(':root');

  // Color tokens
  const colors = {
    '--bg': '#FAF8F4',
    '--surface': '#FFFFFF',
    '--surface-2': '#F1EEE7',
    '--ink': '#1B1A17',
    '--ink-2': '#3C3A34',
    '--muted': '#6E6A61',
    '--line': '#E5E1D8',
    '--line-strong': '#D4CFC3',
    '--accent': '#A8542F',
    '--accent-press': '#8E4526',
    '--accent-tint': '#F1E5DD',
    '--on-accent': '#FFFFFF',
    '--accent-2': '#2E7D7B',
    '--accent-2-press': '#225E5B',
    '--accent-3': '#C77D2E',
    '--footer-bg': '#191815',
    '--footer-fg': '#EFEAE0',
    '--footer-muted': '#9A958A',
  };

  // Type tokens
  const fonts = {
    '--font-display': "'Newsreader', Georgia, 'Times New Roman', serif",
    '--font-sans': "'Hanken Grotesk', system-ui, -apple-system, sans-serif",
    '--font-mono': "'JetBrains Mono', ui-monospace, 'SFMono-Regular', monospace",
  };

  // Radius tokens
  const radii = {
    '--radius-sm': '6px',
    '--radius-md': '10px',
    '--radius-lg': '18px',
    '--radius-pill': '999px',
  };

  // Shadow tokens
  const shadows = {
    '--shadow-sm': '0 1px 2px rgba(27, 26, 23, .06)',
    '--shadow-md': '0 10px 30px -16px rgba(27, 26, 23, .22)',
    '--shadow-lg': '0 34px 70px -34px rgba(27, 26, 23, .32)',
  };

  [...Object.entries(colors), ...Object.entries(fonts), ...Object.entries(radii), ...Object.entries(shadows)]
    .forEach(([prop, val]) => root.addDeclaration(new Declaration(prop, val)));

  sheet.addRule(root);

  // * { box-sizing: border-box; }
  sheet.addRule(new Rule('*', [new Declaration('box-sizing', 'border-box')]));

  // html, body { margin: 0; padding: 0; }
  sheet.addRule(new Rule('html, body', [
    new Declaration('margin', '0'),
    new Declaration('padding', '0'),
  ]));

  // body { background: var(--bg); }
  sheet.addRule(new Rule('body', [new Declaration('background', 'var(--bg)')]));

  // a { color: inherit; }
  sheet.addRule(new Rule('a', [new Declaration('color', 'inherit')]));

  // Keyframe animations
  const keyframes = [
    {
      name: 'verbIn',
      frames: [
        { selector: 'from', decls: [['opacity', '0'], ['transform', 'translateY(.55em)']] },
        { selector: 'to', decls: [['opacity', '1'], ['transform', 'none']] },
      ],
    },
    {
      name: 'orbFloat',
      frames: [
        { selector: '0%, 100%', decls: [['transform', 'translateY(0)']] },
        { selector: '50%', decls: [['transform', 'translateY(-9px)']] },
      ],
    },
    {
      name: 'orbShimmer',
      frames: [
        { selector: 'from', decls: [['transform', 'rotate(0deg)']] },
        { selector: 'to', decls: [['transform', 'rotate(360deg)']] },
      ],
    },
    {
      name: 'stripeMove',
      frames: [
        { selector: 'from', decls: [['background-position', '0 0']] },
        { selector: 'to', decls: [['background-position', '12px 0']] },
      ],
    },
    {
      name: 'softGlow',
      frames: [
        { selector: '0%, 100%', decls: [['opacity', '.55']] },
        { selector: '50%', decls: [['opacity', '.9']] },
      ],
    },
    {
      name: 'auroraFlicker',
      frames: [
        { selector: '0%', decls: [['opacity', '.32']] },
        { selector: '12%', decls: [['opacity', '.72']] },
        { selector: '24%', decls: [['opacity', '.4']] },
        { selector: '38%', decls: [['opacity', '.85']] },
        { selector: '52%', decls: [['opacity', '.46']] },
        { selector: '66%', decls: [['opacity', '.78']] },
        { selector: '80%', decls: [['opacity', '.5']] },
        { selector: '100%', decls: [['opacity', '.34']] },
      ],
    },
    {
      name: 'auroraDrift',
      frames: [
        { selector: '0%, 100%', decls: [['transform', 'translateY(0) rotate(0deg) scale(1)']] },
        { selector: '50%', decls: [['transform', 'translateY(-6%) rotate(9deg) scale(1.09)']] },
      ],
    },
    {
      name: 'auroraHue',
      frames: [
        { selector: 'from', decls: [['filter', 'blur(7px) hue-rotate(-22deg)']] },
        { selector: 'to', decls: [['filter', 'blur(10px) hue-rotate(46deg)']] },
      ],
    },
    {
      name: 'heroKenburns',
      frames: [
        { selector: '0%', decls: [['transform', 'scale(1.06) translate(0, 0)']] },
        { selector: '50%', decls: [['transform', 'scale(1.14) translate(-2.5%, -2%)']] },
        { selector: '100%', decls: [['transform', 'scale(1.06) translate(0, 0)']] },
      ],
    },
    {
      name: 'cloudDrift1',
      frames: [
        { selector: '0%, 100%', decls: [['transform', 'translate(0, 0)']] },
        { selector: '50%', decls: [['transform', 'translate(10%, -6%)']] },
      ],
    },
    {
      name: 'cloudDrift2',
      frames: [
        { selector: '0%, 100%', decls: [['transform', 'translate(0, 0)']] },
        { selector: '50%', decls: [['transform', 'translate(-9%, 5%)']] },
      ],
    },
    {
      name: 'cloudDrift3',
      frames: [
        { selector: '0%, 100%', decls: [['transform', 'translate(0, 0)']] },
        { selector: '50%', decls: [['transform', 'translate(6%, 8%)']] },
      ],
    },
    {
      name: 'auroraSpin',
      frames: [
        { selector: 'from', decls: [['transform', 'rotate(0deg)']] },
        { selector: 'to', decls: [['transform', 'rotate(360deg)']] },
      ],
    },
    {
      name: 'cloudOrbit',
      frames: [
        { selector: 'from', decls: [['transform', 'rotate(0deg)']] },
        { selector: 'to', decls: [['transform', 'rotate(360deg)']] },
      ],
    },
  ];

  keyframes.forEach(kf => {
    const atRule = new AtRule('keyframes', kf.name);
    kf.frames.forEach(frame => {
      const keyframeRule = new KeyframeRule(frame.selector);
      frame.decls.forEach(([prop, val]) => {
        keyframeRule.addDeclaration(new Declaration(prop, val));
      });
      atRule.addRule(keyframeRule);
    });
    sheet.addRule(atRule);
  });

  // ::selection
  sheet.addRule(new Rule('::selection', [
    new Declaration('background', 'var(--accent-tint)'),
    new Declaration('color', 'var(--ink)'),
  ]));

  return sheet;
}

/**
 * Main entry point
 */
function main() {
  const args = process.argv.slice(2);
  if (args.length !== 1) {
    console.error('Usage: node generate-css.js <output-file>');
    process.exit(1);
  }

  const outputPath = path.resolve(args[0]);
  const stylesheet = buildStylesheet();
  const css = stylesheet.toString();

  // Ensure directory exists
  const dir = path.dirname(outputPath);
  if (!fs.existsSync(dir)) {
    fs.mkdirSync(dir, { recursive: true });
  }

  fs.writeFileSync(outputPath, css, 'utf8');
  console.log(`Generated ${outputPath} (${css.length} bytes)`);
}

main();
