#!/usr/bin/env python3
# abstraction-provenance: {"artifact_sha256": "2747fc67df37d5528cce393c6faa3726cc2227d4ea1f68b51b0f0f80da63f199", "source_sha256": "994fedde2bf4a37dd0a1c17fabe831ffea24f9660e322a06d93e42b0e44a96a7", "target_language": "python"}
# test_scanner_limits.cjs — portiert nach python
# Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_scanner_limits.cjs
# auch in: Projects@TikTok-Live-Companion-Android:plugin-source/scripts/test_scanner_limits.cjs
# auch in: Projects@TikTok-Live-Companion-iOS:plugin-source/scripts/test_scanner_limits.cjs
# auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:plugin-source/scripts/test_scanner_limits.cjs
# Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

import os
import sys
import json
import asyncio
import importlib.util
from types import SimpleNamespace
from collections import deque

# Mock DOM-like classes and functions
class MouseEvent:
    pass

def setTimeout(fn, delay):
    fn()
    return 1

# Mock structuredClone using json (limited but sufficient for this test)
def structuredClone(obj):
    return json.loads(json.dumps(obj))

# Load content-core.js as a module
def load_content_core(root_path):
    core_path = os.path.join(root_path, "browser-extension/content-core.js")
    spec = importlib.util.spec_from_file_location("content_core", core_path)
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module

# Simulate recommendationItem function
def recommendationItem(handle_obj, position):
    return {
        'handle': handle_obj['handle'],
        'position': position,
        'title': 'x' * 300
    }

# Main async test function
async def main():
    root = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
    
    sources = [
        ["browser-extension/content.js", "  function explicitCardSummary", True],
        ["mobile-shared/webview-bridge.js", "  function primaryVideo", False]
    ]
    
    content_core_module = load_content_core(root)
    
    for file, end_marker, is_browser in sources:
        file_path = os.path.join(root, file)
        with open(file_path, 'r', encoding='utf-8') as f:
            source = f.read()
        
        start_index = source.find("  async function scanRecommendations(run)")
        if start_index == -1:
            raise ValueError("Start marker not found in " + file)
            
        end_index = source.find(end_marker, start_index)
        if end_index == -1:
            raise ValueError("End marker not found in " + file)
            
        code = source[start_index:end_index]
        assert len(code) > 100, "Code segment too short"
        
        # Create a mock global environment
        mock_globals = {
            'root': {},
            'scrollX': 0,
            'scrollY': 0,
            'innerHeight': 800,
            'location': SimpleNamespace(href="https://www.tiktok.com/@creator/live"),
            'Date': __import__('datetime').datetime,
            'MouseEvent': MouseEvent,
            'setTimeout': setTimeout,
            'window': {
                'scrollX': 0,
                'scrollY': 0,
                'innerHeight': 800,
                'scrollTo': lambda x=0, y=0: None,
                'scrollBy': lambda dx=0, dy=0: None
            },
            'scrollTo': lambda x=0, y=0: None,
            'scrollBy': lambda dx=0, dy=0: None,
            'activeRecommendationScan': None,
            'RECOMMENDATION_SCAN_MAX_ROUNDS': 12,
            'RECOMMENDATION_SCAN_MAX_MS': 45000,
            'core': content_core_module,
            'recommendationCards': None,
            'recommendationItem': recommendationItem,
            'text': str,
            'emit': None,
            'emitRecommendationProgress': None
        }
        
        # Execute the code to define scanRecommendations
        exec(code, mock_globals)
        scanRecommendations = mock_globals['scanRecommendations']
        
        for n in [1, 50, 51, 299, 300, 301]:
            updates = []
            cards = [{'handle': f"creator{i}", 'card': SimpleNamespace(
                scrollIntoView=lambda: None,
                dispatchEvent=lambda: None
            )} for i in range(301)]
            
            run = SimpleNamespace(
                limit=min(n, 300),
                sourceUrl="https://www.tiktok.com/@creator/live",
                runId="test",
                cancelled=False
            )
            
            # Update context with current run-specific values
            context_vars = {
                **mock_globals,
                'activeRecommendationScan': run,
                'recommendationCards': lambda: cards,
                'emit': lambda type, p: updates.append(structuredClone(p)),
                'emitRecommendationProgress': lambda r, status, items: updates.append(structuredClone({'status': status, 'items': items}))
            }
            
            # Create a local namespace for execution
            local_ns = {}
            exec(code, context_vars, local_ns)
            
            # Run the scanRecommendations function
            await local_ns['scanRecommendations'](run)
            
            # Assertions
            assert updates[-1]['status'] == 'complete', f"Failed for n={n}"
            assert len(updates[-1]['items']) == min(n, 300), f"Item count mismatch for n={n}"
            assert updates[-1]['items'][-1]['position'] == min(n, 300), f"Position mismatch for n={n}"
        
        print(f"PASS synthetic production scan loop: {file}; 1,50,51,299,300,301")

if __name__ == "__main__":
    asyncio.run(main())
