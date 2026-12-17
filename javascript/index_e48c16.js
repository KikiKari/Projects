#!/usr/bin/env node
// abstraction-provenance: {"artifact_sha256": "89913493852a28a6795918d8c4923aa4a2a7f3c7500924c124b3ae6e717013ff", "source_sha256": "e48c1623d8fdce193daf72caa7d76d4da5acf28c8842186c21c07f8cfddb5613", "target_language": "javascript"}
// index.html — portiert nach javascript
// Quelle: html, OpenClaw@gateway1:skills/scripting-utils/references/eggdrop/index.html
// auch in: OpenClaw@gateway2:skills/scripting-utils/references/eggdrop/index.html
// Erzeugt: 2026-12-17 durch ABSTRACTIONS_MANAGER.py

'use strict';

const fs = require('fs');
const path = require('path');

// ---------------------------------------------------------------------------
// Minimal-DOM: Knoten, Elemente, Text und Serialisierung nach HTML.
// ---------------------------------------------------------------------------

class Node {}

class Text extends Node {
  constructor(data) {
    super();
    this.data = data;
  }
}

// Nicht maskierter Text (z. B. bereits kodierte Entitaeten wie &#8212;).
class Raw extends Node {
  constructor(data) {
    super();
    this.data = data;
  }
}

const VOID_ELEMENTS = new Set([
  'area', 'base', 'br', 'col', 'embed', 'hr', 'img', 'input',
  'link', 'meta', 'param', 'source', 'track', 'wbr',
]);

const INLINE_ELEMENTS = new Set([
  'a', 'abbr', 'b', 'bdi', 'bdo', 'cite', 'code', 'data', 'dfn',
  'em', 'i', 'kbd', 'mark', 'q', 'samp', 'small', 'span', 'strong',
  'sub', 'sup', 'time', 'u', 'var',
]);

class Element extends Node {
  constructor(tag, attrs = {}) {
    super();
    this.tag = tag;
    this.attrs = attrs;
    this.children = [];
  }

  append(...nodes) {
    for (const node of nodes) {
      if (node === null || node === undefined) continue;
      if (typeof node === 'string') {
        this.children.push(new Text(node));
      } else if (Array.isArray(node)) {
        this.append(...node);
      } else {
        this.children.push(node);
      }
    }
    return this;
  }
}

function escapeText(value) {
  return value
    .replace(/&/g, '&amp;')
    .replace(/</g, '&lt;')
    .replace(/>/g, '&gt;');
}

function escapeAttribute(value) {
  return String(value)
    .replace(/&/g, '&amp;')
    .replace(/"/g, '&quot;')
    .replace(/</g, '&lt;')
    .replace(/>/g, '&gt;');
}

function serializeAttributes(attrs) {
  const parts = [];
  for (const [name, value] of Object.entries(attrs)) {
    if (value === true || value === undefined) {
      parts.push(name);
    } else {
      parts.push(`${name}="${escapeAttribute(value)}"`);
    }
  }
  return parts.length ? ' ' + parts.join(' ') : '';
}

function isInlineTree(node) {
  if (node instanceof Text || node instanceof Raw) return true;
  if (!(node instanceof Element)) return false;
  if (!INLINE_ELEMENTS.has(node.tag)) return false;
  return node.children.every(isInlineTree);
}

function serializeNode(node, indent) {
  if (node instanceof Text) return escapeText(node.data);
  if (node instanceof Raw) return node.data;
  if (node instanceof Element) {
    const open = `<${node.tag}${serializeAttributes(node.attrs)}>`;
    if (VOID_ELEMENTS.has(node.tag)) {
      return open.slice(0, -1) + ' />';
    }
    if (node.children.length === 0) {
      return `${open}</${node.tag}>`;
    }
    if (node.children.every(isInlineTree)) {
      return open + node.children.map((c) => serializeNode(c, '')).join('') +
        `</${node.tag}>`;
    }
    const inner = node.children
      .map((c) => serializeNode(c, indent + '  '))
      .join('\n');
    return `${open}\n${inner}\n${indent}</${node.tag}>`;
  }
  throw new Error(`Cannot serialize node: ${node}`);
}

function serializeDocument(rootElement) {
  return '<!DOCTYPE html>\n' + serializeNode(rootElement, '') + '\n';
}

// ---------------------------------------------------------------------------
// Bausteine fuer die vorliegende Sphinx-Seite.
// ---------------------------------------------------------------------------

function el(tag, attrs = {}, ...children) {
  const element = new Element(tag, attrs);
  element.append(...children);
  return element;
}

function text(value) {
  return new Text(value);
}

function raw(value) {
  return new Raw(value);
}

// Anker zu einem Abschnittstitel; Sphinx haengt ihn rechts an die Ueberschrift.
function heading(level, id, label) {
  return el(`h${level}`, { id }, text(label),
    el('a', {
      'class': 'headerlink',
      'href': `#${id}`,
      'title': 'Link to this heading',
    }, text('¶')));
}
