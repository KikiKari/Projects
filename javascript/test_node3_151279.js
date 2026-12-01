#!/usr/bin/env node
// abstraction-provenance: {"artifact_sha256": "583d3b1bea3818c2ca2e2ab62418aebcafe1ed25f775f168dbb7fb233ab6c89c", "source_sha256": "151279ec3dae16c8f81904c36418b5f9c6040036a0a98adef5ec52bfea0b57ab", "target_language": "javascript"}
// test_node3.sh — portiert nach javascript
// Quelle: shell, OpenClaw@gateway1:scripts/test_node3.sh
// auch in: OpenClaw@gateway2:scripts/test_node3.sh
// Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

// Test Node 3 Connection
process.env.OPENCLAW_ALLOW_INSECURE_PRIVATE_WS = '1';
console.log('Starting node connection test...');

const { spawn } = require('child_process');

// Spawn the openclaw process with timeout
const child = spawn('/usr/local/bin/openclaw', ['node', 'run', '--host', '152.53.145.65', '--port', '18789'], {
  stdio: 'inherit'
});

// Set timeout to 15 seconds
const timeout = setTimeout(() => {
  console.log('Timeout reached (15 seconds)');
  child.kill('SIGTERM');
}, 15000);

// Handle process completion
child.on('close', (code) => {
  clearTimeout(timeout);
  console.log(`Exit code: ${code}`);
  process.exit(code || 0);
});

// Handle process errors
child.on('error', (err) => {
  clearTimeout(timeout);
  console.error('Failed to start openclaw:', err.message);
  process.exit(1);
});
