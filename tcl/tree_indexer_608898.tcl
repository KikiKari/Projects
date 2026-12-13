# abstraction-provenance: {"artifact_sha256": "3188e92a2c3e50399c705c00ac533a0565c02d57bf77160d1690772692a85f3d", "source_sha256": "608898d3550bce910de6fb0858418c63a5929290a52ba93e7f19f6be370b8c25", "target_language": "tcl"}
# tree_indexer.py — portiert nach tcl
# Quelle: python, OpenClaw@gateway1:scripts/tree_indexer.py
# auch in: OpenClaw@gateway2:scripts/tree_indexer.py
# Erzeugt: 2026-12-13 durch ABSTRACTIONS_MANAGER.py

ones... actually connect() reassigns self.conn, leaking previous connections, but whatever). In Tcl, `sqlite3 cmdname path` — if cmdname already exists, it opens the new path on the same command. Calling `sqlite3 db $path` twice: the second call re-opens the same command to the new path. That's fine. But I should `catch {db close}` before reopening? If I call `sqlite3 DBHANDLE PATH` where DBHANDLE exists, it closes the old and opens new. Actually from docs: "If the command already exists, it is first deleted" — hmm, I think calling `sqlite3 db path` when `db` exists re-opens it. Let me just structure: a `connect` proc that does:

```tcl
proc connect {} {
    variable db_path
    variable conn
    if {[catch {$conn close}]} {}
    sqlite3 conn $db_path
    return conn
}
```

Hmm wait, `variable conn` then `sqlite3 conn $db_path` creates command `conn` at global scope. Using a fixed command name `conn` is simplest. But if `conn` command already exists from a previous connect, `sqlite3 conn $db_path` — does it error? Let me recall: `sqlite3 CMD DB` — "The sqlite3 command opens the database... If CMD already exists as a command, it is deleted first"? I believe tclsqlite deletes the existing command and creates a new one. From the docs: "sqlite3 cmdname database" — I think if cmdname exists it gets replaced. Actually I recall that re-invoking `sqlite3` on an existing handle gives an error "command already exists"? Hmm.

Let me check: In tclsqlite source, `DbUse`... The `sqlite3` Tcl command: `sqlite3 handle filename` — it calls `Tcl_CreateObjCommand`... if the command exists, Tcl_CreateObjCommand silently replaces it? No — Tcl_CreateObjCommand replaces existing commands silently (the old one is deleted). Hmm, but then the old DB handle would leak (not closed). Actually I remember: tclsqlite's `sqlite3` command does `Tcl_DeleteCommand` if exists? I'm not 100% sure.

Safest approach: in `connect`, do:

```tcl
proc ::treeindexer::connect {} {
    variable db_path
    # Alte Verbindung schliessen, falls vorhanden
    catch {conn close}
    sqlite3 conn $db_path
    return conn
}
```

`catch {conn close}` handles the case where conn doesn't exist yet (error caught) or exists (closed). Then `sqlite3 conn $db_path` creates fresh. That's robust.

But wait — Python's `connect()` doesn't close the old connection; it just reassigns. Behaviorally, closing and reopening is equivalent for our purposes (same file). Fine.

Also Python sets `row_factory = sqlite3.Row` — only affects row access style; in Tcl we handle rows as lists/dicts directly. Not needed.

Now `export_csv`:

```python
cursor.execute('SELECT * FROM tree_entries ORDER BY root_path, depth, name')
rows = cursor.fetchall()
if not rows: print warning, return None
csv_path = WORKSPACE / "export_tree_all.csv"
write header from cursor.description, then rows
```

In Tcl:

```tcl
proc export_csv {} {
    set db [connect]
    set rows [db eval {SELECT * FROM tree_entries ORDER BY root_path, depth, name}]
```

Hmm, `db eval` with a SELECT and no array/script returns a list of all values (flattened). To get rows, use `db eval {...} row { lappend rows [array get row] }`? Or use `db eval {SELECT ...} -> list of column values flattened; then group by number of columns. To know column count: `db eval {PRAGMA table_info(tree_entries)}` or use the row array approach:

```tcl
set rows {}
db eval {SELECT * FROM tree_entries ORDER BY root_path, depth, name} r {
    lappend rows [list $r(root_path) $r(relative_path) $r(name) $r(type) $r(depth) $r(parent_path) $r(size)]
}
```

But that hardcodes column names — which we know from our CREATE TABLE. But if the table was created elsewhere with different columns... The Python version uses `cursor.description` dynamically. To be dynamic in Tcl: get column names via `db eval {PRAGMA table_info(tree_entries)}` → returns rows of (cid, name, type, notnull, dflt_value, pk). Then build row lists dynamically:

```tcl
set
