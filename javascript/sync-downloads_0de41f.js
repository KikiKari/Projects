#!/usr/bin/env node
// abstraction-provenance: {"artifact_sha256": "c9e0eb5a5ee741281bb45c434d5c014936f214f7539d8f86592b07c0dc2d3a5d", "source_sha256": "0de41fb59da23f15310f07878119b066efde625f75df499c4b9f106a89e06976", "target_language": "javascript"}
// sync-downloads.py — portiert nach javascript
// Quelle: python, Projects@TikTok-Live-Companion:site/scripts/sync-downloads.py
// Erzeugt: 2026-12-23 durch ABSTRACTIONS_MANAGER.py

"use strict";

const fs = require("node:fs");
const path = require("node:path");
const zlib = require("node:zlib");

function parseArgs(argv) {
  let fromDir;
  for (let i = 0; i < argv.length; i++) {
    const arg = argv[i];
    if (arg === "--from-dir") {
      if (i + 1 >= argv.length) {
        throw new Error("argument --from-dir: expected one argument");
      }
      fromDir = argv[++i];
    } else if (arg.startsWith("--from-dir=")) {
      fromDir = arg.slice("--from-dir=".length);
    } else {
      throw new Error(`unrecognized arguments: ${arg}`);
    }
  }
  if (fromDir === undefined) {
    throw new Error("the following arguments are required: --from-dir");
  }
  return fromDir;
}

const crcTable = new Uint32Array(256);
for (let n = 0; n < 256; n++) {
  let c = n;
  for (let k = 0; k < 8; k++) {
    c = (c & 1) ? (0xedb88320 ^ (c >>> 1)) : (c >>> 1);
  }
  crcTable[n] = c >>> 0;
}

function crc32(buffer) {
  let crc = 0xffffffff;
  for (const byte of buffer) {
    crc = crcTable[(crc ^ byte) & 0xff] ^ (crc >>> 8);
  }
  return (crc ^ 0xffffffff) >>> 0;
}

function readUInt64LE(buffer, offset) {
  const value = buffer.readBigUInt64LE(offset);
  if (value > BigInt(Number.MAX_SAFE_INTEGER)) {
    throw new Error("ZIP archive is too large to process");
  }
  return Number(value);
}

function findEndOfCentralDirectory(buffer) {
  const minimum = Math.max(0, buffer.length - 22 - 0xffff);
  for (let offset = buffer.length - 22; offset >= minimum; offset--) {
    if (buffer.readUInt32LE(offset) === 0x06054b50) {
      const commentLength = buffer.readUInt16LE(offset + 20);
      if (offset + 22 + commentLength <= buffer.length) {
        return offset;
      }
    }
  }
  throw new Error("Invalid ZIP file: end of central directory not found");
}

function parseZipEntries(buffer) {
  const eocd = findEndOfCentralDirectory(buffer);
  let entryCount = buffer.readUInt16LE(eocd + 10);
  let centralSize = buffer.readUInt32LE(eocd + 12);
  let centralOffset = buffer.readUInt32LE(eocd + 16);

  if (entryCount === 0xffff || centralSize === 0xffffffff || centralOffset === 0xffffffff) {
    const locator = eocd - 20;
    if (locator < 0 || buffer.readUInt32LE(locator) !== 0x07064b50) {
      throw new Error("Invalid ZIP file: ZIP64 locator not found");
    }
    const zip64Offset = readUInt64LE(buffer, locator + 8);
    if (buffer.readUInt32LE(zip64Offset) !== 0x06064b50) {
      throw new Error("Invalid ZIP file: ZIP64 end record not found");
    }
    entryCount = readUInt64LE(buffer, zip64Offset + 32);
    centralSize = readUInt64LE(buffer, zip64Offset + 40);
    centralOffset = readUInt64LE(buffer, zip64Offset + 48);
  }

  if (centralOffset + centralSize > buffer.length) {
    throw new Error("Invalid ZIP file: central directory is out of bounds");
  }

  const entries = [];
  let offset = centralOffset;
  for (let i = 0; i < entryCount; i++) {
    if (offset + 46 > buffer.length || buffer.readUInt32LE(offset) !== 0x02014b50) {
      throw new Error("Invalid ZIP file: malformed central directory");
    }

    const flags = buffer.readUInt16LE(offset + 8);
    const method = buffer.readUInt16LE(offset + 10);
    const expectedCrc = buffer.readUInt32LE(offset + 16);
    let compressedSize = buffer.readUInt32LE(offset + 20);
    let uncompressedSize = buffer.readUInt32LE(offset + 24);
    const nameLength = buffer.readUInt16LE(offset + 28);
    const extraLength = buffer.readUInt16LE(offset + 30);
    const commentLength = buffer.readUInt16LE(offset + 32);
    let localOffset = buffer.readUInt32LE(offset + 42);

    const nameStart = offset + 46;
    const extraStart = nameStart + nameLength;
    const nextOffset = extraStart + extraLength + commentLength;
    if (nextOffset > buffer.length) {
      throw new Error("Invalid ZIP file: truncated central directory");
    }

    const nameBytes = buffer.subarray(nameStart, extraStart);
    const name = nameBytes.toString((flags & 0x0800) ? "utf8" : "latin1");

    if (
      compressedSize === 0xffffffff ||
      uncompressedSize === 0xffffffff ||
      localOffset === 0xffffffff
    ) {
      let extraOffset = extraStart;
      while (extraOffset + 4 <= extraStart + extraLength) {
        const id = buffer.readUInt16LE(extraOffset);
        const size = buffer.readUInt16LE(extraOffset + 2);
        const dataOffset = extraOffset + 4;
        if (dataOffset + size > extraStart + extraLength) break;
        if (id === 0x0001) {
          let fieldOffset = dataOffset;
          if (uncompressedSize === 0xffffffff) {
            uncompressedSize = readUInt64LE(buffer, fieldOffset);
            fieldOffset += 8;
          }
          if (compressedSize === 0xffffffff) {
            compressedSize = readUInt64LE(buffer, fieldOffset);
            fieldOffset += 8;
          }
          if (localOffset === 0xffffffff) {
            localOffset = readUInt64LE(buffer, fieldOffset);
          }
          break;
        }
        extraOffset = dataOffset + size;
      }
    }

    entries.push({
      name,
      flags,
      method,
      expectedCrc,
      compressedSize,
      uncompressedSize,
      localOffset,
    });
    offset = nextOffset;
  }

  return entries;
}

function readZipEntry(buffer, entry) {
  if (entry.flags & 1) {
    throw new Error("Encrypted ZIP entries are not supported");
  }

  const offset = entry.localOffset;
  if (offset + 30 > buffer.length || buffer.readUInt32LE(offset) !== 0x04034b50) {
    throw new Error("Invalid ZIP file: malformed local file header");
  }

  const localFlags = buffer.readUInt16LE(offset + 6);
  const localMethod = buffer.readUInt16LE(offset + 8);
  const nameLength = buffer.readUInt16LE(offset + 26);
  const extraLength = buffer.readUInt16LE(offset + 28);
  const nameStart = offset + 30;
  const dataStart = nameStart + nameLength + extraLength;

  if (dataStart + entry.compressedSize > buffer.length) {
    throw new Error("Invalid ZIP file: truncated entry data");
  }

  const localName = buffer
    .subarray(nameStart, nameStart + nameLength)
    .toString((localFlags & 0x0800) ? "utf8" : "latin1");

  if (localName !== entry.name || localMethod !== entry.method) {
    throw new Error("Invalid ZIP file: local and central headers do not match");
  }
  if (localFlags & 1) {
    throw new Error("Encrypted ZIP entries are not supported");
  }

  const compressed = buffer.subarray(dataStart, dataStart + entry.compressedSize);
  let data;
  if (entry.method === 0) {
    data = compressed;
  } else if (entry.method === 8) {
    data = zlib.inflateRawSync(compressed);
  } else {
    throw new Error(`Unsupported ZIP compression method: ${entry.method}`);
  }

  if (data.length !== entry.uncompressedSize || crc32(data) !== entry.expectedCrc) {
    throw new Error("Corrupt ZIP entry");
  }
  return data;
}

function testZip(buffer, entries) {
  for (const entry of entries) {
    try {
      readZipEntry(buffer, entry);
    } catch {
      return entry.name;
    }
  }
  return null;
}

function main() {
  const fromDir = parseArgs(process.argv.slice(2));
  const site = path.resolve(__dirname, "..");
  const manifestPath = path.join(
    path.dirname(site),
    "plugin-source",
    "browser-extension",
    "manifest.json",
  );
  const version = JSON.parse(fs.readFileSync(manifestPath, "utf8")).version;

  const names = [
    `tiktok-live-companion-extension-${version}.zip`,
    `tiktok-live-companion-plugin-${version}.zip`,
    `tiktok-live-companion-service-${version}.zip`,
    `tiktok-live-companion-android-${version}-source.zip`,
    `tiktok-live-companion-ios-${version}-source.zip`,
  ];
  const apkName = `tiktok-live-companion-android-${version}.apk`;
  if (fs.existsSync(path.join(fromDir, apkName)) && fs.statSync(path.join(fromDir, apkName)).isFile()) {
    names.push(apkName);
  }

  for (const name of names) {
    const archive = fs.readFileSync(path.join(fromDir, name));
    const entries = parseZipEntries(archive);
    if (testZip(archive, entries) !== null) {
      throw new Error(`Corrupt ZIP: ${name}`);
    }

    if (name.includes("extension")) {
      const manifestEntry = entries.find((entry) => entry.name === "manifest.json");
      if (!manifestEntry) {
        throw new Error("There is no item named 'manifest.json' in the archive");
      }
      const zipVersion = JSON.parse(readZipEntry(archive, manifestEntry).toString("utf8")).version;
      if (zipVersion !== version) {
        throw new Error("Manifest version mismatch");
      }
    }
  }

  const downloadsDir = path.join(site, "public", "downloads");
  for (const name of names) {
    const source = path.join(fromDir, name);
    const destination = path.join(downloadsDir, name);
    fs.copyFileSync(source, destination);
    const stat = fs.statSync(source);
    fs.chmodSync(destination, stat.mode);
    fs.utimesSync(destination, stat.atime, stat.mtime);
  }

  let hashes = "";
  for (const name of names) {
    const digest = require("node:crypto")
      .createHash("sha256")
      .update(fs.readFileSync(path.join(downloadsDir, name)))
      .digest("hex");
    hashes += `${digest}  ${name}\n`;
  }

  fs.writeFileSync(
    path.join(downloadsDir, `tiktok-live-companion-${version}-SHA256.txt`),
    hashes,
    "utf8",
  );
  fs.writeFileSync(
    path.join(site, "src", "download-checksums.ts"),
    `// Generated by site/scripts/sync-downloads.py; do not edit by hand.\nexport const downloadChecksums = ${JSON.stringify(hashes)};\n`,
    "utf8",
  );
  process.stdout.write(hashes);
}

main();
