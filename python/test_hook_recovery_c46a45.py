#!/usr/bin/env python3
# abstraction-provenance: {"artifact_sha256": "f559cc902abb5a50fef2288773bcf1c1220ada1e78c10fa47af3bf543fe33126", "source_sha256": "c46a458cc9e1022b130a67b867b90b80af403cadde65b4fe937e465291d13218", "target_language": "python"}
# test_hook_recovery.cjs — portiert nach python
# Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_hook_recovery.cjs
# auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:plugin-source/scripts/test_hook_recovery.cjs
# Erzeugt: 2026-12-23 durch ABSTRACTIONS_MANAGER.py

import subprocess
import unittest
from pathlib import Path


class HookRecoveryTests(unittest.TestCase):
    def test_hook_recovery(self):
        source = Path(__file__).with_suffix(".cjs")
        self.assertTrue(source.is_file(), f"JavaScript test file not found: {source}")

        result = subprocess.run(
            ["node", "--test", str(source)],
            cwd=source.parent,
            capture_output=True,
            text=True,
            check=False,
        )
        self.assertEqual(
            result.returncode,
            0,
            (result.stdout + result.stderr).strip(),
        )


if __name__ == "__main__":
    unittest.main()
