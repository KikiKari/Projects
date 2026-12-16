#!/usr/bin/env node
// abstraction-provenance: {"artifact_sha256": "e7e6816e8a0e22bb58e14769d95b3e78b75e3ec7c851bf84701ff2c7fcb865f1", "source_sha256": "0fed9a52fe39dad803724e2ee35889a4c7781dcd93492784564d895c974ee47b", "target_language": "javascript"}
// verify-downloads.py — portiert nach javascript
// Quelle: python, Projects@TikTok-Live-Companion:site/scripts/verify-downloads.py
// auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:site/scripts/verify-downloads.py
// Erzeugt: 2026-12-16 durch ABSTRACTIONS_MANAGER.py

'use strict';

const { parseArgs } = require('node:util');
const fs = require('node:fs');
const path = require('node:path');
const crypto = require('node:crypto');
const zlib = require('node:zlib');

const CRC32_TABLE = new Int32Array(256);
for (let n = 0; n < 256; n++) {
  let c = n;
  for (let k = 0; k < 8; k++) {
    c = c & 1 ? 0xedb88320 ^ (c >>> 1) : c >>> 1;
  }
  CRC32_TABLE[n] = c;
}

function crc32(data) {
  let crc = -1;
  for (let i = 0; i < data.length; i++) {
    crc = (crc >>> 8) ^ CRC32_TABLE[(crc ^ data[i]) & 0xff];
  }
  return (crc ^ -1) >>> 0;
}

class ZipArchive {
  constructor(buffer) {
    this.buffer = buffer;
    this.entries = new Map();
    this.#loadCentralDirectory();
  }

  #loadCentralDirectory() {
    const buffer = this.buffer;
    if (buffer.length < 22) {
      throw new Error('Not a zip archive');
    }
    let eocd = -1;
    for (let i = buffer.length - 22; i >= 0; i--) {
      if (buffer.readUInt32LE(i) === 0x06054b50) {
        eocd = i;
        break;
      }
    }
    if (eocd === -1) {
      throw new Error('Not a zip archive');
    }
    const entryCount = buffer.readUInt16LE(eocd + 10);
    let offset = buffer.readUInt32LE(eocd + 16);
    for (let i = 0; i < entryCount; i++) {
      if (offset + 46 > buffer.length || buffer.readUInt32LE(offset) !== 0x02014b50) {
        throw new Error('Corrupt central directory');
      }
      const flags = buffer.readUInt16LE(offset + 8);
      const method = buffer.readUInt16LE(offset + 10);
      const crc = buffer.readUInt32LE(offset + 16);
      const compressedSize = buffer.readUInt32LE(offset + 20);
      const uncompressedSize = buffer.readUInt32LE(offset + 24);
      const nameLength = buffer.readUInt16LE(offset + 28);
      const extraLength = buffer.readUInt16LE(offset + 30);
      const commentLength = buffer.readUInt16LE(offset + 32);
      const localHeaderOffset = buffer.readUInt32LE(offset + 42);
      const name = buffer.toString('utf8', offset + 46, offset + 46 + nameLength);
      this.entries.set(name, {
        flags,
        method,
        crc,
        compressedSize,
        uncompressedSize,
        localHeaderOffset,
      });
      offset += 46 + nameLength + extraLength + commentLength;
    }
  }

  #extract(entry) {
    const buffer = this.buffer;
    if (entry.flags & 0x1) {
      throw new Error('Encrypted zip entries are not supported');
    }
    const local = entry.localHeaderOffset;
    if (local + 30 > buffer.length || buffer.readUInt32LE(local) !== 0x04034b50) {
      throw new Error('Corrupt local file header');
    }
    const nameLength = buffer.readUInt16LE(local + 26);
    const extraLength = buffer.readUInt16LE(local + 28);
    const dataStart = local + 30 + nameLength + extraLength;
    const raw = buffer.subarray(dataStart, dataStart + entry.compressedSize);
    if (entry.method === 0) {
      return Buffer.from(raw);
    }
    if (entry.method === 8) {
      return zlib.inflateRawSync(raw);
    }
    throw new Error(`Unsupported compression method: ${entry.method}`);
  }

  read(name) {
    const entry = this.entries.get(name);
    if (!entry) {
      throw new Error(`File not found in archive: ${name}`);
    }
    return this.#extract(entry);
  }

  testzip() {
    for (const [name, entry] of this.entries) {
      try {
        const data = this.#extract(entry);
        if (data.length !== entry.uncompressedSize || crc32(data) !== entry.crc) {
          return name;
        }
      } catch {
        return name;
      }
    }
    return null;
  }
}

async
