#!/usr/bin/env python3
# abstraction-provenance: {"artifact_sha256": "c14fa0882f0b01745c9f48a5260a8905ff681ef9102ed58cb614ccc6e59cfa69", "source_sha256": "47740d82dac30833751ad7e0c569c7c084b01b1468243a6aebaf3f4a526f0a93", "target_language": "python"}
# pplx-refresh.sh — portiert nach python
# Quelle: shell, OpenClaw@main:scripts/pplx-tools/pplx-refresh.sh
# Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

import os
import sys
import json
import time
import subprocess
from pathlib import Path

def main():
    # Setup paths and config
    here = Path(__file__).parent.resolve()
    cfg = Path(os.environ.get('PERPLEXITY_CONFIG_DIR', Path.home() / '.perplexity-mcp'))
    profile = os.environ.get('PERPLEXITY_PROFILE', 'codespace')
    
    # Handle cookie file argument
    cookie_file = Path(sys.argv[1]) if len(sys.argv) > 1 else Path.home() / 'pplx-cookies.txt'
    
    # Check cookie file exists and isn't empty
    if not cookie_file.exists() or cookie_file.stat().st_size == 0:
        print("✗ Cookie file empty/missing:", cookie_file)
        print("  Export __Secure-next-auth.session-token from your local browser")
        print("  (DevTools → Application → Cookies → www.perplexity.ai) into that file.")
        sys.exit(1)
        
    # 1. Ensure extension daemon has a usable browser (idempotent)
    setup_script = here / 'pplx-setup.sh'
    subprocess.run(['bash', str(setup_script)], check=True)
    
    # 2. Get daemon pid + vault passphrase from live daemon
    lock_file = cfg / 'daemon.lock'
    if not lock_file.exists():
        print(f"✗ no daemon.lock at {lock_file} — is the extension running?")
        sys.exit(1)
        
    with open(lock_file) as f:
        lock_data = json.load(f)
        pid = lock_data['pid']
        
    # Verify process is running
    try:
        subprocess.run(['ps', '-p', str(pid)], check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    except subprocess.CalledProcessError:
        print(f"✗ daemon pid {pid} not running")
        sys.exit(1)
        
    # Get passphrase from process environment
    try:
        with open(f'/proc/{pid}/environ', 'rb') as f:
            env_data = f.read().decode('utf-8', errors='replace')
            env_vars = env_data.split('\x00')
            
        passphrase = None
        for var in env_vars:
            if var.startswith('PERPLEXITY_VAULT_PASSPHRASE='):
                passphrase = var.split('=', 1)[1]
                break
                
        if not passphrase:
            print("✗ no PERPLEXITY_VAULT_PASSPHRASE in daemon env")
            sys.exit(1)
            
    except (FileNotFoundError, PermissionError):
        print("✗ cannot access daemon environment")
        sys.exit(1)
        
    # 3. Locate the perplexity-user-mcp dist
    npm_dir = Path.home() / '.npm' / '_npx'
    dist_paths = list(npm_dir.rglob('perplexity-user-mcp/dist'))
    
    if not dist_paths:
        # Try populating npx cache
        try:
            subprocess.run(['npx', '-y', 'perplexity-user-mcp', '--version'], 
                         check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
            dist_paths = list(npm_dir.rglob('perplexity-user-mcp/dist'))
        except subprocess.CalledProcessError:
            pass
            
    dist = str(dist_paths[0]) if dist_paths else ''
    
    # 4. Inject cookies
    env = os.environ.copy()
    env.update({
        'PERPLEXITY_VAULT_PASSPHRASE': passphrase,
        'PERPLEXITY_CONFIG_DIR': str(cfg),
        'PERPLEXITY_PROFILE': profile,
        'PPLX_DIST': dist
    })
    
    inject_script = here / 'pplx-inject.mjs'
    subprocess.run(['node', str(inject_script), str(cookie_file)], env=env, check=True)
    
    # 5. Trigger daemon reinit
    reinit_file = cfg / 'profiles' / profile / '.reinit'
    reinit_file.parent.mkdir(parents=True, exist_ok=True)
    reinit_file.write_text(str(int(time.time())))
    print("→ reinit triggered, waiting for daemon...")
    
    # 6. Verify authentication status
    status_file = cfg / 'profiles' / profile / 'daemon-status.json'
    
    for _ in range(20):
        time.sleep(1.5)
        
        auth_status = ''
        tier_status = ''
        
        try:
            if status_file.exists():
                with open(status_file) as f:
                    status_data = json.load(f)
                    auth_status = str(status_data.get('authenticated', ''))
                    tier_status = str(status_data.get('tier', ''))
                    
            if auth_status == 'True':
                print(f"✅ authenticated — tier: {tier_status}")
                return 0
                
        except (json.JSONDecodeError, IOError):
            pass
            
    print(f"⚠️  not authenticated yet. Check: tail -20 {cfg / 'daemon.log'}")
    sys.exit(1)

if __name__ == '__main__':
    main()
