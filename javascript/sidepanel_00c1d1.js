#!/usr/bin/env node
// abstraction-provenance: {"artifact_sha256": "05f3a7f4efd30c469642a605ea54c8c900d9866d2fe417c47dab4d14cf60499d", "source_sha256": "00c1d1d7de62d2b85d6100daf14f4f2bbdd51845b428503d510d79fb6ee5bc72", "target_language": "javascript"}
// sidepanel.html — portiert nach javascript
// Quelle: html, Projects@TikTok-Live-Companion:plugin-source/browser-extension/sidepanel.html
// Erzeugt: 2026-12-06 durch ABSTRACTIONS_MANAGER.py

'use strict';

/*
 * Erzeugt sidepanel.html als strukturiertes Dokument und schreibt es
 * über den Aufrufparameter in eine Datei.
 *
 * Aufruf:  node sidepanel.js <ausgabe-datei>
 * Ohne Parameter wird "sidepanel.html" im aktuellen Verzeichnis genutzt.
 */

const fs = require('node:fs');
const path = require('node:path');

/* ---------- Dokument-Modell ---------- */

// HTML-Leerelemente ohne schließendes Tag
const VOID_ELEMENTS = new Set([
  'area', 'base', 'br', 'col', 'embed', 'hr', 'img', 'input',
  'link', 'meta', 'param', 'source', 'track', 'wbr',
]);

// Kinder glätten: Arrays auflösen, primitve Werte als Textknoten
function flatten(children) {
  const out = [];
  for (const child of children) {
    if (child === null || child === undefined || child === false) continue;
    if (Array.isArray(child)) {
      out.push(...flatten(child));
    } else if (typeof child === 'string' || typeof child === 'number') {
      out.push({ kind: 'text', text: String(child) });
    } else {
      out.push(child);
    }
  }
  return out;
}

// Elementknoten anlegen; Attribute als Objekt, Kinder beliebig
function el(tag, attrs = {}, ...children) {
  return { kind: 'element', tag, attrs: attrs || {}, children: flatten(children) };
}

/* ---------- Serialisierung ---------- */

const INDENT = '  '; // zwei Leerzeichen, wie im Original

function escapeText(value) {
  return String(value)
    .replace(/&/g, '&amp;')
    .replace(/</g, '&lt;')
    .replace(/>/g, '&gt;');
}

function escapeAttribute(value) {
  return String(value)
    .replace(/&/g, '&amp;')
    .replace(/"/g, '&quot;');
}

function renderAttributes(node) {
  let out = '';
  for (const [name, value] of Object.entries(node.attrs)) {
    if (value === true) {
      // Boolesches Attribut ohne Wert
      out += ` ${name}`;
    } else if (value === false || value === null || value === undefined) {
      // wird nicht gesetzt
    } else if (Array.isArray(value)) {
      // Klassenliste
      out += ` ${name}="${escapeAttribute(value.filter(Boolean).join(' '))}"`;
    } else {
      out += ` ${name}="${escapeAttribute(value)}"`;
    }
  }
  return out;
}

// true, wenn die Kinder des Elements in einer Zeile bleiben
function rendersInline(node) {
  if (node.children.length === 0) return true;
  const hasText = node.children.some((child) => child.kind === 'text' && child.text.trim() !== '');
  const hasElement = node.children.some((child) => child.kind === 'element');
  return !hasElement || hasText;
}

function serializeInline(node) {
  if (node.kind === 'text') return escapeText(node.text);
  const attrs = renderAttributes(node);
  if (node.children.length === 0 && VOID_ELEMENTS.has(node.tag)) {
    return `<${node.tag}${attrs}>`;
  }
  return `<${node.tag}${attrs}>${node.children.map(serializeInline).join('')}</${node.tag}>`;
}

function serializeNode(node, level = 0) {
  if (node.kind === 'text') {
    return `${INDENT.repeat(level)}${escapeText(node.text)}\n`;
  }
  const pad = INDENT.repeat(level);
  const attrs = renderAttributes(node);
  if (node.children.length === 0) {
    if (VOID_ELEMENTS.has(node.tag)) {
      return `${pad}<${node.tag}${attrs}>\n`;
    }
    return `${pad}<${node.tag}${attrs}></${node.tag}>\n`;
  }
  if (VOID_ELEMENTS.has(node.tag)) {
    throw new Error(`<${node.tag}> darf keine Kindknoten besitzen`);
  }
  if (rendersInline(node)) {
    return `${pad}<${node.tag}${attrs}>${node.children.map(serializeInline).join('')}</${node.tag}>\n`;
  }
  return `${pad}<${node.tag}${attrs}>\n`
    + node.children.map((child) => serializeNode(child, level + 1)).join('')
    + `${pad}</${node.tag}>\n`;
}

/* ---------- Aufbau des Dokuments ---------- */

// Auswahl für
