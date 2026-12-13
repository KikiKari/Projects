// abstraction-provenance: {"artifact_sha256": "62907ec73ede54307e8dc46a7d11b166bd1fd36751c45613437b3b0a75c31b8d", "source_sha256": "6b7d2f5cf57c1b0b7f22fc38614434c95ac462a10906924764335939ac2e863a", "target_language": "fsharp"}
// tree_indexer_v2.py — portiert nach fsharp
// Quelle: python, OpenClaw@gateway2:scripts/tree_indexer_v2.py
// Erzeugt: 2026-12-13 durch ABSTRACTIONS_MANAGER.py

// Tree Indexer v2 - Erweitertes Tracking mit Metadaten
// Portierung von Python nach F#.
// Da SQLite nicht zu den Bordmitteln von .NET/F# gehört, wird die
// Datenbank als JSON-Datei mit identischer Tabellenstruktur
// (tree_entries_v2, file_history) realisiert.

module TreeIndexerV2 =

    open System
    open System.Collections.Generic
    open System.Globalization
    open System.IO
    open System.Security.Cryptography
    open System.Text

    // ------------------------------------------------------------------
    // Kon
