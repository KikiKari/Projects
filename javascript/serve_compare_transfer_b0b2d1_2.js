#!/usr/bin/env node
// abstraction-provenance: {"artifact_sha256": "c6edf25247207699e1ef41dccc8071e6200cb87df0bf2c153dfef8a76fb925cd", "source_sha256": "b0b2d14634c78d492d814989a9bf887ffef50ac058176565e0d55191bb8ac787", "target_language": "javascript"}
// serve_compare_transfer.sh — portiert nach javascript
// Quelle: shell, OpenClaw@gateway2:scripts/serve_compare_transfer.sh
// Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

const fs = require('fs');
const path = require('path');
const http = require('http');
const os = require('os');

const COMPARE_DIR = "/home/openclaw/.openclaw/workspace/vscode/compare";
const TRANSFER_DIR = "/home/openclaw/.openclaw/workspace/vscode/compare/transfer";
const HOST_IP = "89.58.15.220";
const PORT = "80";
const SELF_PATH = __filename;

// Funktion zum rekursiven Durchsuchen eines Verzeichnisses
function walkDir(dir) {
  let results = [];
  const list = fs.readdirSync(dir);
  
  list.forEach(file => {
    file = path.join(dir, file);
    const stat = fs.statSync(file);
    
    // Überspringe das Skript selbst
    if (file === SELF_PATH) return;
    
    if (stat && stat.isFile()) {
      results.push(file);
    }
  });
  
  // Sortieren wie in der Bash-Version
  return results.sort();
}

try {
  const files = walkDir(COMPAR_DIR);
  
  if (files.length === 0) {
    console.log(`Keine Dateien in ${COMPARE_DIR} gefunden.`);
    process.exit(1);
  }
  
  console.log("");
  console.log(`Bereitgestellte Dateien aus ${COMPARE_DIR}:`);
  files.forEach(src => {
    console.log(`- ${path.basename(src)}`);
  });
  
  console.log("");
  console.log(`Copy/Paste auf anderem Gateway (Download nach ${TRANSFER_DIR}):`);
  files.forEach(src => {
    const file = path.basename(src);
    console.log(`curl -fL --retry 3 --connect-timeout 10 -o ${TRANSFER_DIR}/${file} http://${HOST_IP}:${PORT}/${file}`);
  });
  
  console.log("");
  console.log(`Server auf Port ${PORT} aktiv. Beenden mit STRG+C.`);
  console.log("");
  
  // HTTP-Server erstellen
  const server = http.createServer((req, res) => {
    const filePath = path.join(COMPAR_DIR, req.url);
    
    // Sicherheitscheck: Stelle sicher, dass der Pfad innerhalb von COMPARE_DIR bleibt
    if (!filePath.startsWith(COMPAR_DIR + path.sep)) {
      res.writeHead(403, { 'Content-Type': 'text/plain' });
      res.end('Forbidden');
      return;
    }
    
    fs.access(filePath, fs.constants.F_OK, (err) => {
      if (err) {
        res.writeHead(404, { 'Content-Type': 'text/plain' });
        res.end('File not found');
        return;
      }
      
      const fileStream = fs.createReadStream(filePath);
      res.writeHead(200);
      fileStream.pipe(res);
      
      fileStream.on('error', () => {
        res.writeHead(500, { 'Content-Type': 'text/plain' });
        res.end('Internal Server Error');
      });
    });
  });
  
  server.listen(PORT, '0.0.0.0', () => {
    console.log(`Serving files from ${COMPAR_DIR} on port ${PORT}`);
  });

} catch (error) {
  console.error("Fehler beim Lesen des Verzeichnisses:", error.message);
  process.exit(1);
}
