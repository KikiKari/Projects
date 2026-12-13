#!/usr/bin/env node
// abstraction-provenance: {"artifact_sha256": "14e0b7e919d4b92a93d1f4401108a44d60c211d5d46dafd6c926ee1eec790fc4", "source_sha256": "284ec2c382680f4605fc6954ec4962a60c68e2698a3daa2fc72ac627fbe3a14b", "target_language": "javascript"}
// language.css — portiert nach javascript
// Quelle: css, Projects@abstractions:css/language.css
// Erzeugt: 2026-12-13 durch ABSTRACTIONS_MANAGER.py

'use strict';

const fs = require('node:fs');
const path = require('node:path');

/* ---------- CSS-Bausteine ---------- */

const comment = (text) => ({ type: 'comment', text });
const rule = (selector, declarations) => ({ type: 'rule', selector, declarations });
const atRule = (name, params, children) => ({ type: 'at', name, params, children });

function renderNode(node, level) {
    const indent = '    '.repeat(level);
    switch (node.type) {
        case 'comment':
            return `${indent}/* ${node.text} */`;
        case 'rule': {
            const lines = [`${indent}${node.selector} {`];
            for (const [prop, value] of node.declarations) {
                lines.push(`${indent}    ${prop}: ${value};`);
            }
            lines.push(`${indent}}`);
            return lines.join('\n');
        }
        case 'at': {
            const head = `${indent}@${node.name}${node.params ? ' ' + node.params : ''} {`;
            const body = serialize(node.children, level + 1);
            return `${head}\n${body}\n${indent}}`;
        }
        default:
            throw new Error(`Unbekannter Knoten: ${node.type}`);
    }
}

function serialize(nodes, level = 0) {
    const parts = [];
    let prev = null;
    for (const node of nodes) {
        if (prev !== null) {
            // Aufeinanderfolgende Kommentare bleiben ohne Leerzeile zusammen.
            parts.push(prev === 'comment' && node.type === 'comment' ? '\n' : '\n\n');
        }
        parts.push(renderNode(node, level));
        prev = node.type;
    }
    return parts.join('');
}

/* ---------- Stylesheet-Struktur ---------- */

const stylesheet = [
    comment('abstraction-provenance: {"artifact_sha256": "b0a58ce2ef77f0cb611635f6e0b3487157c5206699dab86314850b15197ec634", "source_sha256": "0f3530ed5a95fa71241e65119ede0362d09d6dbde8fbabfc84d844298613edb6", "target_language": "css"}'),
    comment('language.html — portiert nach css'),
    comment('Quelle: html, OpenClaw@gateway1:skills/scripting-utils/references/raku/language.html'),
    comment('auch in: OpenClaw@gateway2:skills/scripting-utils/references/raku/language.html'),
    comment('Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py'),

    /* Basis-Stile aus dem HTML-Dokument */
    comment('Base styles from HTML document'),
    rule('html', [
        ['scroll-padding-top', '60px'],
    ]),
    rule('body', [
        ['font-family', 'Arial, sans-serif'],
        ['margin', '0'],
        ['padding', '0'],
        ['background-color', '#fff'],
        ['color', '#333'],
    ]),

    /* Navigations-Stile */
    comment('Navigation styles'),
    rule('.navbar', [
        ['position', 'fixed'],
        ['top', '0'],
        ['width', '100%'],
        ['background-color', '#333'],
        ['z-index', '1000'],
        ['display', 'flex'],
        ['flex-wrap', 'wrap'],
        ['align-items', 'center'],
        ['justify-content', 'space-between'],
    ]),
    rule('.navbar-item', [
        ['padding', '0.5rem 1rem'],
    ]),
    rule('.navbar-logo', [
        ['display', 'flex'],
        ['align-items', 'center'],
    ]),
    rule('.navbar-logo img', [
        ['height', '38px'],
        ['width', '52.83px'],
    ]),
    rule('.navbar-logo-tm', [
        ['font-size', '0.8rem'],
        ['margin-left', '0.5rem'],
        ['color', '#fff'],
    ]),
    rule('.navbar-menu', [
        ['display', 'flex'],
        ['flex-grow', '1'],
        ['justify-content', 'space-between'],
    ]),
    rule('.navbar-start, .navbar-end', [
        ['display', 'flex'],
        ['align-items', 'center'],
    ]),
    rule('.navbar-dropdown', [
        ['background-color', '#333'],
        ['border-radius', '4px'],
        ['display', 'none'],
        ['min-width', '160px'],
        ['position', 'absolute'],
        ['z-index', '1'],
    ]),
    rule('.navbar-dropdown.is-right', [
        ['right', '0'],
    ]),
    rule('.navbar-dropdown.is-rounded', [
        ['border-radius', '4px'],
    ]),
    rule('.navbar-link:hover + .navbar-dropdown,\n.navbar-dropdown:hover', [
        ['display', 'block'],
    ]),
    rule('.navbar-divider', [
        ['background-color', '#666'],
        ['border', 'none'],
        ['height', '1px'],
        ['margin', '0.5rem 0'],
    ]),
    rule('.navbar-item.has-dropdown', [
        ['position', 'relative'],
    ]),
    rule('.navbar-item.has-dropdown:hover .navbar-dropdown', [
        ['display', 'block'],
    ]),
    rule('.field.has-addons', [
        ['display', 'flex'],
    ]),
    rule('.control', [
        ['position', 'relative'],
    ]),
    rule('.input', [
        ['padding', '0.5rem'],
        ['border', '1px solid #ccc'],
        ['border-radius', '4px'],
    ]),
    rule('.button', [
        ['padding', '0.5rem 1rem'],
        ['background-color', '#007bff'],
        ['color', 'white'],
        ['border', 'none'],
        ['border-radius', '4px'],
        ['cursor', 'pointer'],
    ]),
    rule('.button:hover', [
        ['background-color', '#0056b3'],
    ]),

    /* Modal-Stile */
    comment('Modal styles'),
    rule('.modal', [
        ['display', 'none'],
        ['position', 'fixed'],
        ['z-index', '1001'],
        ['left', '0'],
        ['top', '0'],
        ['width', '100%'],
        ['height', '100%'],
        ['overflow', 'auto'],
        ['background-color', 'rgba(0,0,0,0.4)'],
    ]),
    rule('.modal-background', [
        ['position', 'fixed'],
        ['top', '0'],
        ['left', '0'],
        ['width', '100%'],
        ['height', '100%'],
        ['background-color', 'rgba(0,0,0,0.4)'],
    ]),
    rule('.modal-content', [
        ['background-color', '#fefefe'],
        ['margin', '15% auto'],
        ['padding', '20px'],
        ['border', '1px solid #888'],
        ['width', '80%'],
        ['max-width', '600px'],
        ['border-radius', '4px'],
    ]),
    rule('.modal-close', [
        ['color', '#aaa'],
        ['float', 'right'],
        ['font-size', '28px'],
        ['font-weight', 'bold'],
        ['cursor', 'pointer'],
    ]),
    rule('.modal-close:hover,\n.modal-close:focus', [
        ['color', 'black'],
    ]),

    /* Layout-Stile */
    comment('Layout styles'),
    rule('.tile', [
        ['display', 'flex'],
        ['flex-wrap', 'wrap'],
    ]),
    rule('.tile.is-ancestor', [
        ['margin', '0 -0.75rem'],
    ]),
    rule('.tile.is-parent', [
        ['padding', '0.75rem'],
    ]),
    rule('.tile.is-2', [
        ['flex', 'none'],
        ['width', '16.66667%'],
    ]),
    rule('.tile.is-hidden', [
        ['display', 'none'],
    ]),
    rule('.section', [
        ['padding', '3rem 0'],
    ]),
    rule('.container', [
        ['max-width', '1200px'],
        ['margin', '0 auto'],
        ['padding', '0 1rem'],
    ]),
    rule('.columns', [
        ['display', 'flex'],
        ['flex-wrap', 'wrap'],
    ]),
    rule('.one-col', [
        ['width', '100%'],
    ]),

    /* Inhalts-Stile */
    comment('Content styles'),
    rule('.page-header', [
        ['text-align', 'center'],
        ['padding', '2rem 0'],
    ]),
    rule('.page-title', [
        ['font-size', '2.5rem'],
        ['font-weight', 'bold'],
        ['margin-bottom', '1rem'],
    ]),
    rule('.page-subtitle', [
        ['font-size', '1.2rem'],
        ['color', '#666'],
    ]),
    rule('.camelia', [
        ['display', 'block'],
        ['margin', '2rem auto'],
        ['max-width', '300px'],
        ['height', 'auto'],
    ]),
    rule('.raku-h2', [
        ['font-size', '2rem'],
        ['margin', '2rem 0 1rem 0'],
        ['color', '#333'],
    ]),
    rule('.raku-anchor', [
        ['text-decoration', 'none'],
        ['color', '#007bff'],
        ['margin-left', '0.5rem'],
    ]),
    rule('.raku-anchor:hover', [
        ['text-decoration', 'underline'],
    ]),

    /* Fusszeilen-Stile */
    comment('Footer styles'),
    rule('.footer', [
        ['background-color', '#f8f9fa'],
        ['padding', '2rem 0'],
        ['border-top', '1px solid #dee2e6'],
    ]),
    rule('.level', [
        ['display', 'flex'],
        ['justify-content', 'space-between'],
        ['align-items', 'center'],
    ]),
    rule('.level-left, .level-right', [
        ['display', 'flex'],
        ['align-items', 'center'],
    ]),
    rule('.level-item', [
        ['margin', '0 1rem'],
    ]),

    /* Umschalter */
    comment('Toggle switches'),
    rule('.chyronToggle, .centreToggle', [
        ['display', 'inline-block'],
        ['position', 'relative'],
        ['width', 'var(--switch-width, 8em)'],
        ['height', '2em'],
        ['background-color', '#ddd'],
        ['border-radius', '1em'],
        ['cursor', 'pointer'],
    ]),
    rule('.chyronToggle input, .centreToggle input', [
        ['opacity', '0'],
        ['width', '0'],
        ['height', '0'],
    ]),
    rule('.chyronToggle .text, .centreToggle .text', [
        ['position', 'absolute'],
        ['top', '50%'],
        ['left', '50%'],
        ['transform', 'translate(-50%, -50%)'],
        ['font-size', '0.8rem'],
        ['font-weight', 'bold'],
        ['color', '#333'],
    ]),
    rule('.chyronToggle .on, .chyronToggle .off,\n.centreToggle .on, .centreToggle .off', [
        ['position', 'absolute'],
        ['top', '50%'],
        ['transform', 'translateY(-50%)'],
        ['font-size', '0.7rem'],
        ['color', '#666'],
    ]),
    rule('.chyronToggle .on, .centreToggle .on', [
        ['left', '0.5em'],
    ]),
    rule('.chyronToggle .off, .centreToggle .off', [
        ['right', '0.5em'],
    ]),

    /* Such-Stile */
    comment('Search styles'),
    rule('.autoComplete_options', [
        ['position', 'relative'],
    ]),
    rule('.ss-selected', [
        ['font-weight', 'bold'],
        ['color', '#007bff'],
    ]),
    rule('.options-search-controls', [
        ['display', 'flex'],
        ['flex-direction', 'column'],
        ['gap', '1rem'],
    ]),

    /* Bearbeiten-Schaltflaeche */
    comment('Edit button'),
    rule('.page-edit', [
        ['position', 'absolute'],
        ['top', '1rem'],
        ['right', '1rem'],
        ['z-index', '100'],
    ]),
    rule('.page-edit-button', [
        ['background-color', '#007bff'],
        ['color', 'white'],
        ['border', 'none'],
        ['border-radius', '4px'],
        ['padding', '0.5rem'],
        ['cursor', 'pointer'],
        ['text-decoration', 'none'],
        ['display', 'inline-block'],
    ]),
    rule('.page-edit-button:hover', [
        ['background-color', '#0056b3'],
    ]),
    rule('.icon', [
        ['display', 'inline-block'],
    ]),

    /* Responsive Anpassungen */
    comment('Responsive adjustments'),
    atRule('media', 'screen and (max-width: 768px)', [
        rule('.navbar-menu', [
            ['flex-direction', 'column'],
        ]),
        rule('.navbar-start, .navbar-end', [
            ['flex-direction', 'column'],
            ['align-items', 'flex-start'],
        ]),
        rule('.tile.is-2', [
            ['width', '100%'],
        ]),
    ]),
];

/* ---------- Ausgabe ---------- */

function main() {
    const outPath = process.argv[2] || 'language.css';
    const css = serialize(stylesheet) + '\n';
    try {
        fs.mkdirSync(path.dirname(path.resolve(outPath)), { recursive: true });
        fs.writeFileSync(outPath, css, 'utf8');
    } catch (err) {
        process.stderr.write(`Fehler beim Schreiben von ${outPath}: ${err.message}\n`);
        process.exitCode = 1;
    }
}

main();
