#!/usr/bin/env python3
# abstraction-provenance: {"artifact_sha256": "e78a5d4c51fd4845375f96577297cd6fe3056b539225de7cb3cbadbebbd187f5", "source_sha256": "284e5f2f38202ef94d3084af492fb72ccc5e6df44d927a7a9180dd4e9130781e", "target_language": "python"}
# 1781743218784_0122af_023e80_016765_04d26f_007e63_3f4b79_0493c0.tcl — portiert nach python
# Quelle: tcl, Projects@abstractions:tcl/1781743218784_0122af_023e80_016765_04d26f_007e63_3f4b79_0493c0.tcl
# Erzeugt: 2026-12-07 durch ABSTRACTIONS_MANAGER.py

# abstraction-provenance: {"artifact_sha256": "96d8849e4acbfacccf9cff8f00c52b13d8a3d7db60b9a58c9f9b7541dd3c6f4f", "source_sha256": "0493c0ae09e691fa05a0319314a729d31785bc32545318ec12fe5395884b65eb", "target_language": "python"}
# 1781743218784_0122af_023e80_016765_04d26f_007e63_3f4b79.cpp — portiert nach Python
# Quelle: cpp, Projects@abstractions:cpp/1781743218784_0122af_023e80_016765_04d26f_007e63_3f4b79.cpp
# Erzeugt: 2026-12-05 durch ABSTRACTIONS_MANAGER.py

import base64
import hashlib
import hmac
import json
import os
import tkinter as tk
from datetime import datetime, timezone
from tkinter import filedialog, ttk

# ---------------------------------------------------------------------------
# Übersetzungen (im Original über tr() ausgelagert)
# ---------------------------------------------------------------------------

TR = {
    "del": "Löschen",
    "newField": "Neues Feld",
    "newValue": "Neuer Wert",
    "addField": "Feld hinzufügen",
    "needPass": "Passwort erforderlich",
    "noInput": "Keine Eingabe",
    "opened": "Geöffnet",
    "bad": "Falsches Passwort oder beschädigte Daten",
    "created": "Neu erstellt",
    "needOpen": "Kein Tresor geöffnet",
    "encrypted": "Verschlüsselt",
}


def tr(key):
    return TR.get(key, key)


# ---------------------------------------------------------------------------
# HTML-Escaping (Helfer aus dem Original, für HTML-Ausgaben erhalten)
# ---------------------------------------------------------------------------

def esc(s):
    if s is None:
        return ""
    s = str(s)
    return (s.replace("&", "&amp;")
             .replace("<", "&lt;")
             .replace(">", "&gt;")
             .replace('"', "&quot;"))


# ---------------------------------------------------------------------------
# Krypto: base64 + PBKDF2-HMAC-SHA256 + XOR-Keystream + HMAC-SHA256
# ---------------------------------------------------------------------------

_MAGIC = b"SVPB1"
_ITERATIONS = 200_000
_SALT_LEN = 16
_TAG_LEN = 32


def _keystream(key, length):
    out = bytearray()
    counter = 0
    while len(out) < length:
        out += hashlib.sha256(key + counter.to_bytes(8, "big")).digest()
        counter += 1
    return bytes(out[:length])


def _xor(data, key):
    ks = _keystream(key, len(data))
    return bytes(a ^ b for a, b in zip(data, ks))


def _derive(password, salt):
    dk = hashlib.pbkdf2_hmac("sha256", password.encode("utf-8"), salt,
                             _ITERATIONS, dklen=64)
    return dk[:32], dk[32:]


def encrypt_obj(obj, password):
    plaintext = json.dumps(obj, ensure_ascii=False,
                           separators=(",", ":")).encode("utf-8")
    salt = os.urandom(_SALT_LEN)
    enc_key, mac_key = _derive(password, salt)
    ct = _xor(plaintext, enc_key)
    tag = hmac.new(mac_key, _MAGIC + salt + ct, hashlib.sha256).digest()
    return base64.b64encode(_MAGIC + salt + tag + ct).decode("ascii")


def decrypt_b64(blob, password):
    raw = base64.b64decode(blob.strip(), validate=True)
    if len(raw) < len(_MAGIC) + _SALT_LEN + _TAG_LEN or raw[:len(_MAGIC)] != _MAGIC:
        raise ValueError("ungültiges Format")
    off = len(_MAGIC)
    salt = raw[off:off + _SALT_LEN]
    off += _SALT_LEN
    tag = raw[off:off + _TAG_LEN]
    off += _TAG_LEN
    ct = raw[off:]
    enc_key, mac_key = _derive(password, salt)
    expected = hmac.new(mac_key, _MAGIC + salt + ct, hashlib.sha256).digest()
    if not hmac.compare_digest(tag, expected):
        raise
