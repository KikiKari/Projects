#!/usr/bin/env python3
# abstraction-provenance: {"artifact_sha256": "77e3d5fb901d819933644925ce72fabf7921a476f153956c033d9964fa1213f9", "source_sha256": "0a80863f7d5305d66ae7c2dfcaa6e16615668b16c0687d7ac00af549bb03e121", "target_language": "python"}
# test_sidepanel_player_guard.cjs — portiert nach python
# Quelle: javascript, Projects@vercel/install-and-configure-vercel-w-98sxlo:plugin-source/scripts/test_sidepanel_player_guard.cjs
# Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

import asyncio
import re
from pathlib import Path

async def main():
    # Read the source file
    script_dir = Path(__file__).parent
    source_path = script_dir.parent / 'browser-extension' / 'sidepanel.js'
    with open(source_path, 'r', encoding='utf-8') as f:
        source = f.read()
    
    # Find the function boundaries
    start = source.find('  async function refreshPlayer()')
    end = source.find('  function setButtonBusy', start)
    
    if start < 0 or end <= start:
        raise AssertionError("Could not find refreshPlayer function boundaries")
    
    # Extract the function code
    func_code = source[start:end]
    
    # Variables to track state
    reply = None
    calls = 0
    rendered = []
    
    # Mock browser APIs
    activeTabId = 1
    activeIsTikTok = True
    playerContextGeneration = 0
    
    # Define mock functions
    def send():
        nonlocal calls, reply
        calls += 1
        future = asyncio.Future()
        reply = future
        return future
    
    def renderPlayer(state):
        rendered.append(state)
    
    # Create a namespace with our mocks
    namespace = {
        'activeTabId': lambda: activeTabId,
        'activeIsTikTok': lambda: activeIsTikTok,
        'playerContextGeneration': lambda: playerContextGeneration,
        'send': send,
        'renderPlayer': renderPlayer
    }
    
    # Execute the function to define it in our namespace
    exec(func_code, namespace)
    
    # Get reference to refreshPlayer function
    refreshPlayer = namespace['refreshPlayer']
    
    # Test 1: Old tab response must be ignored
    pending = asyncio.create_task(refreshPlayer())
    activeTabId = 2
    reply.set_result({'response': {'playerState': {'playing': True}}})
    await pending
    assert len(rendered) == 0, 'Old tab response must be ignored'
    
    # Test 2: Non-TikTok tabs must not be polled
    activeIsTikTok = False
    await refreshPlayer()
    assert calls == 1, 'Non-TikTok tabs must not be polled'
    
    # Test 3: Current tab response must render
    activeIsTikTok = True
    pending = asyncio.create_task(refreshPlayer())
    reply = asyncio.Future()
    reply.set_result({'response': {'playerState': {'playing': True}}})
    await pending
    assert len(rendered) == 1, 'Current tab response must render'
    
    # Test 4: Returning to the same tab must not revive an old response
    pending = asyncio.create_task(refreshPlayer())
    activeTabId = 3
    playerContextGeneration += 1
    activeTabId = 2
    playerContextGeneration += 1
    reply = asyncio.Future()
    reply.set_result({'response': {'playerState': {'playing': False}}})
    await pending
    assert len(rendered) == 1, 'Returning to the same tab must not revive an old response'
    
    # Test 5: Context invalidation must precede asynchronous tab lookup
    pattern = r'async function refresh\(\)\s*\{\s*playerContextGeneration\+\+;'
    assert re.search(pattern, source), 'Context invalidation must precede asynchronous tab lookup'
    
    print('PASS: stale tab response ignored, non-TikTok polling skipped, current response rendered')

if __name__ == '__main__':
    try:
        asyncio.run(main())
    except Exception as error:
        print(f"Error: {error}")
        exit(1)
