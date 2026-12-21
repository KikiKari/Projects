#!/usr/bin/env tclsh
# abstraction-provenance: {"artifact_sha256": "c61d006e36c695efc346b56713894cbed01f3fe1e0e76552da553f8b3aa22c42", "source_sha256": "4f1a200d00a9dbd2b5a27f5f10302d5ebe3400d1f678d6b707c20e14d270c616", "target_language": "tcl"}
# update_docs_db.py — portiert nach tcl
# Quelle: python, OpenClaw@gateway1:scripts/update_docs_db.py
# Erzeugt: 2026-12-21 durch ABSTRACTIONS_MANAGER.py

# Scannt alle vorhandenen Dokumentationen und aktualisiert docs.db

package require sqlite3

set WORKSPACE "/home/openclaw/.openclaw/workspace"
set DB_PATH [file join $WORKSPACE db docs.db]
set SQL_NULL "__UPDATE_DOCS_DB_SQL_NULL_8F2A7C__"
set DB_NULL "__UPDATE_DOCS_DB_DATABASE_NULL_8F2A7C__"

proc md_files {directory} {
    set files {}
    foreach pattern {*.md .*.md} {
        foreach path [glob -nocomplain -directory $directory $pattern] {
            if {[lsearch -exact $files $path] < 0} {
                lappend files $path
            }
        }
    }
    return $files
}

proc get_description {md_file} {
    if {[catch {
        set channel [open $md_file r]
        fconfigure $channel -encoding utf-8
        if {[gets $channel first_line] < 0} {
            set first_line ""
        }
        close $channel
        set first_line [string trim $first_line]
        if {[string index $first_line 0] eq "#"} {
            return [string trim [string trimleft $first_line "#"]]
        }
        if {[string length $first_line] > 50} {
            return "[string range $first_line 0 49]..."
        }
        return $first_line
    }]} {
        catch {close $channel}
        return "Dokumentation"
    }
}

proc get_mtime {md_file} {
    if {[catch {
        set mtime [file mtime $md_file]
        return [clock format $mtime -format "%Y-%m-%d"]
    }]} {
        return "2026-04-18"
    }
}

proc scan_documentations {} {
    global WORKSPACE
    set docs {}

    # Hauptverzeichnis
    foreach md_file [md_files $WORKSPACE] {
        if {[file isfile $md_file] && [file type $md_file] ne "link"} {
            lappend docs [dict create \
                name [file tail $md_file] \
                path "/" \
                category "main" \
                description [get_description $md_file] \
                type "doc" \
                has_symlink 0 \
                symlink_path $::SQL_NULL \
                last_update [get_mtime $md_file]]
        }
    }

    # WebSearch Verzeichnis
    set websearch_dir [file join $WORKSPACE websearch]
    if {[file exists $websearch_dir]} {
        foreach md_file [md_files $websearch_dir] {
            set name [file tail $md_file]
            set type [expr {[string first "GUIDE" $name] >= 0 ? "guide" : "config"}]
            lappend docs [dict create \
                name $name \
                path "websearch/" \
                category "websearch" \
                description [get_description $md_file] \
                type $type \
                has_symlink 1 \
                symlink_path "websearch/$name" \
                last_update [get_mtime $md_file]]
        }
    }

    # MCP Verzeichnis
    set mcp_dir [file join $WORKSPACE mcp]
    if {[file exists $mcp_dir]} {
        foreach md_file [md_files $mcp_dir] {
            set is_link [expr {[file type $md_file] eq "link"}]
            set symlink_path $::SQL_NULL
            if {$is_link} {
                if {[catch {file readlink $md_file} symlink_path]} {
                    set symlink_path $::SQL_NULL
                }
            }
            lappend docs [dict create \
                name [file tail $md_file] \
                path "mcp/" \
                category "mcp" \
                description [get_description $md_file] \
                type [expr {$is_link ? "symlink" : "guide"}] \
                has_symlink $is_link \
                symlink_path $symlink_path \
                last_update [get_mtime $md_file]]
        }
    }

    # Docs-Unterverzeichnisse
    set docs_dir [file join $WORKSPACE docs]
    if {[file exists $docs_dir]} {
        foreach subdir [glob -nocomplain -directory $docs_dir * .*] {
            if {[file tail $subdir] in {. ..}} {
                continue
            }
            if {[file isdirectory $subdir]} {
                set subdir_name [file tail $subdir]
                foreach md_file [md_files $subdir] {
                    lappend docs [dict create \
                        name [file tail $md_file] \
                        path "docs/$subdir_name/" \
                        category $subdir_name \
                        description [get_description $md_file] \
                        type "doc" \
                        has_symlink 0 \
                        symlink_path $::SQL_NULL \
                        last_update [get_mtime $md_file]]
                }
            }
        }
    }

    # Cluster, Memory, Reports, Skills
    foreach category {cluster memory reports skills} {
        set cat_dir [file join $WORKSPACE $category]
        if {[file exists $cat_dir]} {
            foreach md_file [md_files $cat_dir] {
                lappend docs [dict create \
                    name [file tail $md_file] \
                    path "$category/" \
                    category $category \
                    description [get_description $md_file] \
                    type "doc" \
                    has_symlink 0 \
                    symlink_path $::SQL_NULL \
                    last_update [get_mtime $md_file]]
            }
        }
    }

    return $docs
}

proc sql_literal {value} {
    global SQL_NULL
    if {$value eq $SQL_NULL} {
        return "NULL"
    }
    set escaped [string map [list "'" "''"] $value]
    return "'$escaped'"
}

proc update_database {docs} {
    global DB_PATH

    sqlite3 conn $DB_PATH
    conn eval "DELETE FROM documents WHERE category != 'config'"

    set inserted 0
    foreach doc $docs {
        set values {}
        foreach key {name path category description type has_symlink symlink_path last_update} {
            lappend values [sql_literal [dict get $doc $key]]
        }
        conn eval "INSERT INTO documents (name, path, category, description, type, has_symlink, symlink_path, last_update) VALUES ([join $values ,])"
        incr inserted
    }

    conn close
    return $inserted
}

proc json_quote {value} {
    set result "\""
    foreach char [split $value ""] {
        scan $char %c code
        switch -- $code {
            34 {append result {\"}}
            92 {append result {\\}}
            8  {append result {\b}}
            9  {append result {\t}}
            10 {append result {\n}}
            12 {append result {\f}}
            13 {append result {\r}}
            default {
                if {$code < 32} {
                    append result [format {\\u%04x} $code]
                } else {
                    append result $char
                }
            }
        }
    }
    append result "\""
    return $result
}

proc json_value {value sqlite_type} {
    switch -- $sqlite_type {
        null {
            return "null"
        }
        integer -
        real {
            return $value
        }
        default {
            return [json_quote $value]
        }
    }
}

proc json_object {row columns types level} {
    set indent [string repeat " " [expr {$level * 2}]]
    set child_indent [string repeat " " [expr {($level + 1) * 2}]]
    set parts {}
    for {set i 0} {$i < [llength $columns]} {incr i} {
        set column [lindex $columns $i]
        set value [dict get $row $column]
        set type [lindex $types $i]
        lappend parts "$child_indent[json_quote $column]: [json_value $value $type]"
    }
    if {![llength $parts]} {
        return "{}"
    }
    return "{\n[join $parts ",\n"]\n$indent}"
}

proc csv_field {value} {
    if {[string first "," $value] >= 0 ||
        [string first "\"" $value] >= 0 ||
        [string first "\r" $value] >= 0 ||
        [string first "\n" $value] >= 0} {
        return "\"[string map [list "\"" "\"\""] $value]\""
    }
    return $value
}

proc export_all {} {
    global DB_PATH WORKSPACE DB_NULL

    sqlite3 conn $DB_PATH
    conn nullvalue $DB_NULL

    foreach table {documents skills symlinks} {
        set columns {}
        conn eval "PRAGMA table_info(\"$table\")" info {
            lappend columns $info(name)
        }

        set type_expressions {}
        set types_aliases {}
        for {set i 0} {$i < [llength $columns]} {incr i} {
            set column [lindex $columns $i]
            set quoted_column [string map [list "\"" "\"\""] $column]
            set alias "__update_docs_type_$i"
            lappend type_expressions "typeof(\"$quoted_column\") AS \"$alias\""
            lappend types_aliases $alias
        }

        set query "SELECT *"
        if {[llength $type_expressions]} {
            append query ", " [join $type_expressions ", "]
        }
        append query " FROM \"$table\""

        set rows {}
        conn eval $query row {
            set row_data {}
            set row_types {}
            foreach column $columns {
                dict set row_data $column $row($column)
            }
            foreach alias $types_aliases {
                lappend row_types $row($alias)
            }
            lappend rows [list $row_data $row_types]
        }

        set json_path [file join $WORKSPACE "db_${table}.json"]
        set channel [open $json_path w]
        fconfigure $channel -encoding utf-8 -translation lf
        puts -nonewline $channel "[\n"
        set json_rows {}
        foreach row_entry $rows {
            lassign $row_entry row_data row_types
            lappend json_rows "  [json_object $row_data $columns $row_types 1]"
        }
        if {[llength $json_rows]} {
            puts -nonewline $channel "[join $json_rows ",\n"]\n"
        }
        puts -nonewline $channel "]"
        close $channel
        puts "✅ $json_path"

        set csv_path [file join $WORKSPACE "db_${table}.csv"]
        set channel [open $csv_path w]
        fconfigure $channel -encoding utf-8 -translation lf
        set csv_columns {}
        foreach column $columns {
            lappend csv_columns [csv_field $column]
        }
        puts -nonewline $channel "[join $csv_columns ,]\r\n"
        foreach row_entry $rows {
            lassign $row_entry row_data row_types
            set fields {}
            for {set i 0} {$i < [llength $columns]} {incr i} {
                set column [lindex $columns $i]
                set value [dict get $row_data $column]
                if {[lindex $row_types $i] eq "null"} {
                    set value ""
                }
                lappend fields [csv_field $value]
            }
            puts -nonewline $channel "[join $fields ,]\r\n"
        }
        close $channel
        puts "✅ $csv_path"
    }

    conn close
}

proc main {} {
    puts [string repeat "=" 60]
    puts "DOCS.DB UPDATER"
    puts [string repeat "=" 60]

    puts "\n--- Scanne Dokumentationen ---"
    set docs [scan_documentations]
    puts "Gefunden: [llength $docs] Dokumente"

    puts "\n--- Aktualisiere docs.db ---"
    set inserted [update_database $docs]
    puts "✅ $inserted Dokumente in docs.db aktualisiert"

    puts "\n--- Erstelle Exporte ---"
    export_all

    puts "\n[string repeat "=" 60]"
    puts "DOCS.DB AKTUALISIERT"
    puts [string repeat "=" 60]
}

if {[info exists argv0] && [file normalize [info script]] eq [file normalize $argv0]} {
    main
}
