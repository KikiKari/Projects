// abstraction-provenance: {"artifact_sha256": "d1b7c2d50457fccb62467e81af9eafb2242bd4cf701f2a80b4ca48184dc8c48f", "source_sha256": "608898d3550bce910de6fb0858418c63a5929290a52ba93e7f19f6be370b8c25", "target_language": "c"}
// tree_indexer.py — portiert nach c
// Quelle: python, OpenClaw@gateway1:scripts/tree_indexer.py
// auch in: OpenClaw@gateway2:scripts/tree_indexer.py
// Erzeugt: 2026-12-13 durch ABSTRACTIONS_MANAGER.py

/*
 * Tree Indexer - Scannt Verzeichnisbäume und speichert in tree.db
 * Portierung von tree_indexer.py nach C
 */

#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#include <errno.h>
#include <time.h>
#include <signal.h>
#include <sys/types.h>
#include <sys/wait.h>
#include <sys/select.h>
#include <sqlite3.h>

#define WORKSPACE "/home/openclaw/.openclaw/workspace"
#define DB_DIR    WORKSPACE "/db"
#define TREE_TIMEOUT_SEK 30

/* ------------------------------------------------------------------ */
