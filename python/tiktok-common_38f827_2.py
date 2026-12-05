#!/usr/bin/env python3
# abstraction-provenance: {"artifact_sha256": "2bfc4f08bd2e3cea8d15b7d71a96c332f0d41db653e67f8a68b82c0e85a97890", "source_sha256": "38f82799f0ca285828fb717a736b87169329e2393ab0778a9019dae9e817c6ec", "target_language": "python"}
# tiktok-common.js — portiert nach python
# Quelle: javascript, OpenClaw@gateway2:skills/tiktok-live-mon/scripts/tiktok-common.js
# Erzeugt: 2026-12-05 durch ABSTRACTIONS_MANAGER.py

"""Reuse the basic skill's normalization, load, selector, URL, and result
contract so both extractors classify identical inputs consistently."""

import importlib.util
import sys
from pathlib import Path

# Resolve the shared module the way Node's require() would: prefer a plain
# module file, then fall back to a package's __init__.py.
_here = Path(__file__).resolve().parent
_scripts = _here.parent.parent / "tiktok-live" / "scripts"
_target = _scripts / "tiktok-common.py"
if not _target.is_file():
    _target = _scripts / "tiktok-common" / "__init__.py"

_spec = importlib.util.spec_from_file_location("tiktok_live_common", _target)
if _spec is None or _spec.loader is None:
    raise ImportError(f"cannot load tiktok-common from {_target}")

_module = importlib.util.module_from_spec(_spec)
sys.modules[_spec.name] = _module
_spec.loader.exec_module(_module)

# Re-export the public names, mirroring `module.exports = require(...)`.
_exported = getattr(_module, "__all__", None)
if _exported is None:
    _exported = [name for name in dir(_module) if not name.startswith("_")]
__all__ = list(_exported)
for _name in __all__:
    globals()[_name] = getattr(_module, _name)

for _cleanup in ("_name", "_exported", "_spec", "_module", "_here", "_scripts", "_target"):
    globals().pop(_cleanup, None)
