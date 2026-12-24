#!/usr/bin/env node
// abstraction-provenance: {"artifact_sha256": "cd2a92caee3399c4a84f1a833608e82064b8cfa8f4de012e9d79f85b53fde937", "source_sha256": "63aefcaed5736baa675c1711ca9e943a6a6ab62c564c553403bbd1cca8a84a8a", "target_language": "javascript"}
// eval-review.css — portiert nach javascript
// Quelle: css, Projects@abstractions:css/eval-review.css
// Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py

'use strict';

const fs = require('node:fs');

const document = [
  { comment: 'abstraction-provenance: {"artifact_sha256": "d20cc8b68fe5b1b7d37694b7d7255c60a870b7de1e05b672f4f91c9dec72f7a1", "source_sha256": "32c553ff84db01353f38346d4062c20eca53266e73641dd91fab7299527d9d37", "target_language": "css"}' },
  { comment: 'eval-review.html — portiert nach css' },
  { comment: 'Quelle: html, Projects@python-hardener:python-hardener/eval-review.html' },
  { comment: 'Erzeugt: 2026-11-26 durch ABSTRACTIONS_MANAGER.py' },

  { selector: ':root', declarations: [
    ['--bg', '#faf9f5'],
    ['--surface', '#ffffff'],
    ['--border', '#e8e6dc'],
    ['--text', '#141413'],
    ['--text-muted', '#b0aea5'],
    ['--accent', '#d97757'],
    ['--accent-hover', '#c4613f'],
    ['--green', '#788c5d'],
    ['--green-bg', '#eef2e8'],
    ['--red', '#c44'],
    ['--red-bg', '#fceaea'],
    ['--header-bg', '#141413'],
    ['--header-text', '#faf9f5'],
    ['--radius', '6px'],
  ] },
  { selector: '*', declarations: [
    ['box-sizing', 'border-box'],
    ['margin', '0'],
    ['padding', '0'],
  ] },
  { selector: 'body', declarations: [
    ['font-family', "'Lora', Georgia, serif"],
    ['background', 'var(--bg)'],
    ['color', 'var(--text)'],
    ['height', '100vh'],
    ['display', 'flex'],
    ['flex-direction', 'column'],
  ] },

  { comment: '---- Header ----' },
  { selector: '.header', declarations: [
    ['background', 'var(--header-bg)'],
    ['color', 'var(--header-text)'],
    ['padding', '1rem 2rem'],
    ['display', 'flex'],
    ['justify-content', 'space-between'],
    ['align-items', 'center'],
    ['flex-shrink', '0'],
  ] },
  { selector: '.header h1', declarations: [
    ['font-family', "'Poppins', sans-serif"],
    ['font-size', '1.25rem'],
    ['font-weight', '600'],
  ] },
  { selector: '.header .instructions', declarations: [
    ['font-size', '0.8rem'],
    ['opacity', '0.7'],
    ['margin-top', '0.25rem'],
  ] },
  { selector: '.header .progress', declarations: [
    ['font-size', '0.875rem'],
    ['opacity', '0.8'],
    ['text-align', 'right'],
  ] },

  { comment: '---- Main content ----' },
  { selector: '.main', declarations: [
    ['flex', '1'],
    ['overflow-y', 'auto'],
    ['padding', '1.5rem 2rem'],
    ['display', 'flex'],
    ['flex-direction', 'column'],
    ['gap', '1.25rem'],
  ] },

  { comment: '---- Sections ----' },
  { selector: '.section', declarations: [
    ['background', 'var(--surface)'],
    ['border', '1px solid var(--border)'],
    ['border-radius', 'var(--radius)'],
    ['flex-shrink', '0'],
  ] },
  { selector: '.section-header', declarations: [
    ['font-family', "'Poppins', sans-serif"],
    ['padding', '0.75rem 1rem'],
    ['font-size', '0.75rem'],
    ['font-weight', '500'],
    ['text-transform', 'uppercase'],
    ['letter-spacing', '0.05em'],
    ['color', 'var(--text-muted)'],
    ['border-bottom', '1px solid var(--border)'],
    ['background', 'var(--bg)'],
  ] },
  { selector: '.section-body', declarations: [
    ['padding', '1rem'],
  ] },

  { comment: '---- Config badge ----' },
  { selector: '.config-badge', declarations: [
    ['display', 'inline-block'],
    ['padding', '0.2rem 0.625rem'],
    ['border-radius', '9999px'],
    ['font-family', "'Poppins', sans-serif"],
    ['font-size', '0.6875rem'],
    ['font-weight', '600'],
    ['text-transform', 'uppercase'],
    ['letter-spacing', '0.03em'],
    ['margin-left', '0.75rem'],
    ['vertical-align', 'middle'],
  ] },
  { selector: '.config-badge.config-primary', declarations: [
    ['background', 'rgba(33, 150, 243, 0.12)'],
    ['color', '#1976d2'],
  ] },
  { selector: '.config-badge.config-baseline', declarations: [
    ['background', 'rgba(255, 193, 7, 0.15)'],
    ['color', '#f57f17'],
  ] },

  { comment: '---- Prompt ----' },
  { selector: '.prompt-text', declarations: [
    ['white-space', 'pre-wrap'],
    ['font-size', '0.9375rem'],
    ['line-height', '1.6'],
  ] },

  { comment: '---- Outputs ----' },
  { selector: '.output-file', declarations: [
    ['border', '1px solid var(--border)'],
    ['border-radius', 'var(--radius)'],
    ['overflow', 'hidden'],
  ] },
  { selector: '.output-file + .output-file', declarations: [
    ['margin-top', '1rem'],
  ] },
  { selector: '.output-file-header', declarations: [
    ['padding', '0.5rem 0.75rem'],
    ['font-size', '0.8rem'],
    ['font-weight', '600'],
    ['color', 'var(--text-muted)'],
    ['background', 'var(--bg)'],
    ['border-bottom', '1px solid var(--border)'],
    ['font-family', "'SF Mono', SFMono-Regular, Consolas, 'Liberation Mono', Menlo, monospace"],
    ['display', 'flex'],
    ['justify-content', 'space-between'],
    ['align-items', 'center'],
  ] },
  { selector: '.output-file-header .dl-btn', declarations: [
    ['font-size', '0.7rem'],
    ['color', 'var(--accent)'],
    ['text-decoration', 'none'],
    ['cursor', 'pointer'],
    ['font-family', "-apple-system, BlinkMacSystemFont, 'Segoe UI', sans-serif"],
    ['font-weight', '500'],
    ['opacity', '0.8'],
  ] },
  { selector: '.output-file-header .dl-btn:hover', declarations: [
    ['opacity', '1'],
    ['text-decoration', 'underline'],
  ] },
  { selector: '.output-file-content', declarations: [
    ['padding', '0.75rem'],
    ['overflow-x', 'auto'],
  ] },
  { selector: '.output-file-content pre', declarations: [
    ['font-size', '0.8125rem'],
    ['line-height', '1.5'],
    ['white-space', 'pre-wrap'],
    ['word-break', 'break-word'],
    ['font-family', "'SF Mono', SFMono-Regular, Consolas, 'Liberation Mono', Menlo, monospace"],
  ] },
  { selector: '.output-file-content img', declarations: [
    ['max-width', '100%'],
    ['height', 'auto'],
    ['border-radius', '4px'],
  ] },
  { selector: '.output-file-content iframe', declarations: [
    ['width', '100%'],
    ['height', '600px'],
    ['border', 'none'],
  ] },
  { selector: '.output-file-content table', declarations: [
    ['border-collapse', 'collapse'],
    ['font-size', '0.8125rem'],
    ['width', '100%'],
  ] },
  { selector: '.output-file-content table td,\n.output-file-content table th', declarations: [
    ['border', '1px solid var(--border)'],
    ['padding', '0.375rem 0.5rem'],
    ['text-align', 'left'],
  ] },
  { selector: '.output-file-content table th', declarations: [
    ['background', 'var(--bg)'],
    ['font-weight', '600'],
  ] },
  { selector: '.output-file-content .download-link', declarations: [
    ['display', 'inline-flex'],
    ['align-items', 'center'],
    ['gap', '0.5rem'],
    ['padding', '0.5rem 1rem'],
    ['background', 'var(--bg)'],
    ['border', '1px solid var(--border)'],
    ['border-radius', '4px'],
    ['color', 'var(--accent)'],
    ['text-decoration', 'none'],
    ['font-size', '0.875rem'],
    ['cursor', 'pointer'],
  ] },
  { selector: '.output-file-content .download-link:hover', declarations: [
    ['background', 'var(--border)'],
  ] },
  { selector: '.empty-state', declarations: [
    ['color', 'var(--text-muted)'],
    ['font-style', 'italic'],
    ['padding', '2rem'],
    ['text-align', 'center'],
  ] },

  { comment: '---- Feedback ----' },
  { selector: '.prev-feedback', declarations: [
    ['background', 'var(--bg)'],
    ['border', '1px solid var(--border)'],
    ['border-radius', '4px'],
    ['padding', '0.625rem 0.75rem'],
    ['margin-top', '0.75rem'],
    ['font-size', '0.8125rem'],
    ['color', 'var(--text-muted)'],
    ['line-height', '1.5'],
  ] },
  { selector: '.prev-feedback-label', declarations: [
    ['font-size', '0.7rem'],
    ['font-weight', '600'],
    ['text-transform', 'uppercase'],
    ['letter-spacing', '0.04em'],
    ['margin-bottom', '0.25rem'],
    ['color', 'var(--text-muted)'],
  ] },
  { selector: '.feedback-textarea', declarations: [
    ['width', '100%'],
    ['min-height', '100px'],
    ['padding', '0.75rem'],
    ['border', '1px solid var(--border)'],
    ['border-radius', '4px'],
    ['font-family', 'inherit'],
    ['font-size', '0.9375rem'],
    ['line-height', '1.5'],
    ['resize', 'vertical'],
    ['color', 'var(--text)'],
  ] },
  { selector: '.feedback-textarea:focus', declarations: [
    ['outline', 'none'],
    ['border-color', 'var(--accent)'],
    ['box-shadow', '0 0 0 3px rgba(37, 99, 235, 0.1)'],
  ] },
  { selector: '.feedback-status', declarations: [
    ['font-size', '0.75rem'],
    ['color', 'var(--text-muted)'],
    ['margin-top', '0.5rem'],
    ['min-height', '1.1em'],
  ] },

  { comment: '---- Grades (collapsible) ----' },
  { selector: '.grades-toggle', declarations: [
    ['display', 'flex'],
    ['align-items', 'center'],
    ['cursor', 'pointer'],
    ['user-select', 'none'],
  ] },
  { selector: '.grades-toggle:hover', declarations: [
    ['color', 'var(--accent)'],
  ] },
  { selector: '.grades-toggle .arrow', declarations: [
    ['margin-right', '0.5rem'],
    ['transition', 'transform 0.15s'],
    ['font-size', '0.75rem'],
  ] },
  { selector: '.grades-toggle .arrow.open', declarations: [
    ['transform', 'rotate(90deg)'],
  ] },
  { selector: '.grades-content', declarations: [
    ['display', 'none'],
    ['margin-top', '0.75rem'],
  ] },
  { selector: '.grades-content.open', declarations: [
    ['display', 'block'],
  ] },
  { selector: '.grades-summary', declarations: [
    ['font-size', '0.875rem'],
    ['margin-bottom', '0.75rem'],
    ['display', 'flex'],
    ['align-items', 'center'],
    ['gap', '0.5rem'],
  ] },
  { selector: '.grade-badge', declarations: [
    ['display', 'inline-block'],
    ['padding', '0.125rem 0.5rem'],
    ['border-radius', '9999px'],
    ['font-size', '0.75rem'],
    ['font-weight', '600'],
  ] },
  { selector: '.grade-pass', declarations: [
    ['background', 'var(--green-bg)'],
    ['color', 'var(--green)'],
  ] },
  { selector: '.grade-fail', declarations: [
    ['background', 'var(--red-bg)'],
    ['color', 'var(--red)'],
  ] },
  { selector: '.assertion-list', declarations: [
    ['list-style', 'none'],
  ] },
  { selector: '.assertion-item', declarations: [
    ['padding', '0.625rem 0'],
    ['border-bottom', '1px solid var(--border)'],
    ['font-size', '0.8125rem'],
  ] },
  { selector: '.assertion-item:last-child', declarations: [
    ['border-bottom', 'none'],
  ] },
  { selector: '.assertion-status', declarations: [
    ['font-weight', '600'],
    ['margin-right', '0.5rem'],
  ] },
  { selector: '.assertion-status.pass', declarations: [
    ['color', 'var(--green)'],
  ] },
  { selector: '.assertion-status.fail', declarations: [
    ['color', 'var(--red)'],
  ] },
  { selector: '.assertion-evidence', declarations: [
    ['color', 'var(--text-muted)'],
    ['font-size', '0.75rem'],
    ['margin-top', '0.25rem'],
    ['padding-left', '1.5rem'],
  ] },

  { comment: '---- View tabs ----' },
  { selector: '.view-tabs', declarations: [
    ['display', 'flex'],
    ['gap', '0'],
    ['padding', '0 2rem'],
    ['background', 'var(--bg)'],
    ['border-bottom', '1px solid var(--border)'],
    ['flex-shrink', '0'],
  ] },
  { selector: '.view-tab', declarations: [
    ['font-family', "'Poppins', sans-serif"],
    ['padding', '0.625rem 1.25rem'],
    ['font-size', '0.8125rem'],
    ['font-weight', '500'],
    ['cursor', 'pointer'],
    ['border', 'none'],
    ['background', 'none'],
    ['color', 'var(--text-muted)'],
    ['border-bottom', '2px solid transparent'],
    ['transition', 'all 0.15s'],
  ] },
  { selector: '.view-tab:hover', declarations: [
    ['color', 'var(--text)'],
  ] },
  { selector: '.view-tab.active', declarations: [
    ['color', 'var(--accent)'],
    ['border-bottom-color', 'var(--accent)'],
  ] },
  { selector: '.view-panel', declarations: [
    ['display', 'none'],
  ] },
  { selector: '.view-panel.active', declarations: [
    ['display', 'flex'],
    ['flex-direction', 'column'],
    ['flex', '1'],
    ['overflow', 'hidden'],
  ] },

  { comment: '---- Benchmark view ----' },
  { selector: '.benchmark-view', declarations: [
    ['padding', '1.5rem 2rem'],
    ['overflow-y', 'auto'],
    ['flex', '1'],
  ] },
  { selector: '.benchmark-table', declarations: [
    ['border-collapse', 'collapse'],
    ['background', 'var(--surface)'],
    ['border', '1px solid var(--border)'],
    ['border-radius', 'var(--radius)'],
    ['font-size', '0.8125rem'],
    ['width', '100%'],
    ['margin-bottom', '1.5rem'],
  ] },
  { selector: '.benchmark-table th,\n.benchmark-table td', declarations: [
    ['padding', '0.625rem 0.75rem'],
    ['text-align', 'left'],
    ['border', '1px solid var(--border)'],
  ] },
  { selector: '.benchmark-table th', declarations: [
    ['font-family', "'Poppins', sans-serif"],
    ['background', 'var(--header-bg)'],
    ['color', 'var(--header-text)'],
    ['font-weight', '500'],
    ['font-size', '0.75rem'],
    ['text-transform', 'uppercase'],
    ['letter-spacing', '0.04em'],
  ] },
  { selector: '.benchmark-table tr:hover', declarations: [
    ['background', 'var(--bg)'],
  ] },
  { selector: '.benchmark-table tr.benchmark-row-with', declarations: [
    ['background', 'rgba(33, 150, 243, 0.06)'],
  ] },
  { selector: '.benchmark-table tr.benchmark-row-without', declarations: [
    ['background', 'rgba(255, 193, 7, 0.06)'],
  ] },
  { selector: '.benchmark-table tr.benchmark-row-with:hover', declarations: [
    ['background', 'rgba(33, 150, 243, 0.12)'],
  ] },
  { selector: '.benchmark-table tr.benchmark-row-without:hover', declarations: [
    ['background', 'rgba(255, 193, 7, 0.12)'],
  ] },
  { selector: '.benchmark-table tr.benchmark-row-avg', declarations: [
    ['font-weight', '600'],
    ['border-top', '2px solid var(--border)'],
  ] },
  { selector: '.benchmark-table tr.benchmark-row-avg.benchmark-row-with', declarations: [
    ['background', 'rgba(33, 150, 243, 0.12)'],
  ] },
  { selector: '.benchmark-table tr.benchmark-row-avg.benchmark-row-without', declarations: [
    ['background', 'rgba(255, 193, 7, 0.12)'],
  ] },
  { selector: '.benchmark-delta-positive', declarations: [
    ['color', 'var(--green)'],
    ['font-weight', '600'],
  ] },
  { selector: '.benchmark-delta-negative', declarations: [
    ['color', 'var(--red)'],
    ['font-weight', '600'],
  ] },
  { selector: '.benchmark-notes', declarations: [
    ['background', 'var(--surface)'],
    ['border', '1px solid var(--border)'],
    ['border-radius', 'var(--radius)'],
    ['padding', '1rem'],
  ] },
  { selector: '.benchmark-notes h3', declarations: [
    ['font-family', "'Poppins', sans-serif"],
    ['font-size', '0.875rem'],
    ['margin-bottom', '0.75rem'],
  ] },
  { selector: '.benchmark-notes ul', declarations: [
    ['list-style', 'disc'],
    ['padding-left', '1.25rem'],
  ] },
  { selector: '.benchmark-notes li', declarations: [
    ['font-size', '0.8125rem'],
    ['line-height', '1.6'],
    ['margin-bottom', '0.375rem'],
  ] },
  { selector: '.benchmark-empty', declarations: [
    ['color', 'var(--text-muted)'],
    ['font-style', 'italic'],
    ['text-align', 'center'],
    ['padding', '3rem'],
  ] },

  { comment: '---- Navigation ----' },
  { selector: '.nav', declarations: [
    ['display', 'flex'],
    ['justify-content', 'space-between'],
    ['align-items', 'center'],
    ['padding', '1rem 2rem'],
    ['border-top', '1px solid var(--border)'],
    ['background', 'var(--surface)'],
    ['flex-shrink', '0'],
  ] },
  { selector: '.nav-btn', declarations: [
    ['font-family', "'Poppins', sans-serif"],
    ['padding', '0.5rem 1.25rem'],
    ['border', '1px solid var(--border)'],
    ['border-radius', 'var(--radius)'],
    ['background', 'var(--surface)'],
    ['cursor', 'pointer'],
    ['font-size', '0.875rem'],
    ['font-weight', '500'],
    ['color', 'var(--text)'],
    ['transition', 'all 0.15s'],
  ] },
  { selector: '.nav-btn:hover:not(:disabled)', declarations: [
    ['background', 'var(--bg)'],
    ['border-color', 'var(--text-muted)'],
  ] },
  { selector: '.nav-btn:disabled', declarations: [
    ['opacity', '0.4'],
    ['cursor', 'not-allowed'],
  ] },
  { selector: '.done-btn', declarations: [
    ['font-family', "'Poppins', sans-serif"],
    ['padding', '0.5rem 1.5rem'],
    ['border', '1px solid var(--border)'],
    ['border-radius', 'var(--radius)'],
    ['background', 'var(--surface)'],
    ['color', 'var(--text)'],
    ['cursor', 'pointer'],
    ['font-size', '0.875rem'],
    ['font-weight', '500'],
    ['transition', 'all 0.15s'],
  ] },
  { selector: '.done-btn:hover', declarations: [
    ['background', 'var(--bg)'],
    ['border-color', 'var(--text-muted)'],
  ] },
  { selector: '.done-btn.ready', declarations: [
    ['border', 'none'],
    ['background', 'var(--accent)'],
    ['color', 'white'],
    ['font-weight', '600'],
  ] },
  { selector: '.done-btn.ready:hover', declarations: [
    ['background', 'var(--accent-hover)'],
  ] },

  { comment: '---- Done overlay ----' },
  { selector: '.done-overlay', declarations: [
    ['display', 'none'],
    ['position', 'fixed'],
    ['inset', '0'],
    ['background', 'rgba(0, 0, 0, 0.5)'],
    ['z-index', '100'],
    ['justify-content', 'center'],
    ['align-items', 'center'],
  ] },
  { selector: '.done-overlay.visible', declarations: [
    ['display', 'flex'],
  ] },
  { selector: '.done-card', declarations: [
    ['background', 'var(--surface)'],
    ['border-radius', '12px'],
    ['padding', '2rem 3rem'],
    ['text-align', 'center'],
    ['box-shadow', '0 20px 60px rgba(0, 0, 0, 0.3)'],
    ['max-width', '500px'],
  ] },
  { selector: '.done-card h2', declarations: [
    ['font-size', '1.5rem'],
    ['margin-bottom', '0.5rem'],
  ] },
  { selector: '.done-card p', declarations: [
    ['color', 'var(--text-muted)'],
    ['margin-bottom', '1.5rem'],
    ['line-height', '1.5'],
  ] },
  { selector: '.done-card .btn-row', declarations: [
    ['display', 'flex'],
    ['gap', '0.5rem'],
    ['justify-content', 'center'],
  ] },
  { selector: '.done-card button', declarations: [
    ['padding', '0.5rem 1.25rem'],
    ['border', '1px solid var(--border)'],
    ['border-radius', 'var(--radius)'],
    ['background', 'var(--surface)'],
    ['cursor', 'pointer'],
    ['font-size', '0.875rem'],
  ] },
  { selector: '.done-card button:hover', declarations: [
    ['background', 'var(--bg)'],
  ] },

  { comment: '---- Toast ----' },
  { selector: '.toast', declarations: [
    ['position', 'fixed'],
    ['bottom', '5rem'],
    ['left', '50%'],
    ['transform', 'translateX(-50%)'],
    ['background', 'var(--header-bg)'],
    ['color', 'var(--header-text)'],
    ['padding', '0.625rem 1.25rem'],
    ['border-radius', 'var(--radius)'],
    ['font-size', '0.875rem'],
    ['opacity', '0'],
    ['transition', 'opacity 0.3s'],
    ['pointer-events', 'none'],
    ['z-index', '200'],
  ] },
  { selector: '.toast.visible', declarations: [
    ['opacity', '1'],
  ] },
];

function renderRule(entry) {
  if (Object.hasOwn(entry, 'comment')) {
    return `/* ${entry.comment} */`;
  }

  const declarations = entry.declarations
    .map(([property, value]) => `  ${property}: ${value};`)
    .join('\n');

  return `${entry.selector} {\n${declarations}\n}`;
}

const output = `${document.map(renderRule).join('\n\n')}\n`;
const outputPath = process.argv[2];

if (!outputPath) {
  console.error('Verwendung: node eval-review.js <Ausgabedatei>');
  process.exitCode = 1;
} else {
  fs.writeFileSync(outputPath, output, 'utf8');
}
