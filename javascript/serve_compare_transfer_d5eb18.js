#!/usr/bin/env node
// abstraction-provenance: {"artifact_sha256": "87ade68720f7b8a50558913fc07b9edbfbd75abd545472b55086c2944157d4ad", "source_sha256": "d5eb18db536b690023fd61c3dfa4d99f899ec602247f48fb044c53baebb78556", "target_language": "javascript"}
// serve_compare_transfer.sh — portiert nach javascript
// Quelle: shell, OpenClaw@gateway1:scripts/serve_compare_transfer.sh
// Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

const fs = require('fs');
const path = require('path');
const http = require('http');

const COMPARE_DIR = "/home/openclaw/.openclaw/workspace/vscode/compare";
const TRANSFER_DIR = "/home/openclaw/.openclaw/workspace/vscode/compare/transfer";
const HOST_IP = "152.53.145.65";
const PORT = 80;
const SELF_PATH = __filename;

// Funktion zum rekursiven Lesen von Dateien (ähnlich find)
function getFiles(dir) {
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
  
  // Sortieren wie mit sort -z
  return results.sort();
}

try {
  const files = getFiles(COMPARE_DIR);
  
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
  
  // HTTP Server erstellen
  const server = http.createServer((req, res) => {
    const filePath = path.join(COMPARE_DIR, req.url === '/' ? 'index.html' : req.url);
    
    // Sicherheitscheck: Stelle sicher, dass nur Dateien aus COMPARE_DIR angefordert werden können
    const resolvedPath = path.resolve(filePath);
    if (!resolvedPath.startsWith(path.resolve(COMPARE_DIR))) {
      res.writeHead(403, { 'Content-Type': 'text/plain' });
      res.end('Forbidden');
      return;
    }
    
    fs.access(resolvedPath, fs.constants.F_OK, (err) => {
      if (err) {
        res.writeHead(404, { 'Content-Type': 'text/plain' });
        res.end('File not found');
        return;
      }
      
      const stream = fs.createReadStream(resolvedPath);
      res.writeHead(200);
      stream.pipe(res);
    });
  });
  
  server.listen(PORT, '0.0.0.0', () => {
    console.log(`Server läuft auf http://0.0.0.0:${PORT}`);
  });

} catch (error) {
  console.error("Fehler:", error.message);
  process.exit(1);
}
