#!/usr/bin/env tclsh
# abstraction-provenance: {"artifact_sha256": "6840d8542d813a8cfb1f33bd7e368e5934974a14dfaf94fe164b246f6a3a7df3", "source_sha256": "0fed9a52fe39dad803724e2ee35889a4c7781dcd93492784564d895c974ee47b", "target_language": "tcl"}
# verify-downloads.py — portiert nach tcl
# Quelle: python, Projects@TikTok-Live-Companion:site/scripts/verify-downloads.py
# auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:site/scripts/verify-downloads.py
# Erzeugt: 2026-12-21 durch ABSTRACTIONS_MANAGER.py

package require Tcl 8.6
package require http

proc readBinaryFile {path} {
    set channel [open $path rb]
    try {
        return [read $channel]
    } finally {
        close $channel
    }
}

proc sha256 {data} {
    set mask 0xffffffff
    set constants {
        0x428a2f98 0x71374491 0xb5c0fbcf 0xe9b5dba5
        0x3956c25b 0x59f111f1 0x923f82a4 0xab1c5ed5
        0xd807aa98 0x12835b01 0x243185be 0x550c7dc3
        0x72be5d74 0x80deb1fe 0x9bdc06a7 0xc19bf174
        0xe49b69c1 0xefbe4786 0x0fc19dc6 0x240ca1cc
        0x2de92c6f 0x4a7484aa 0x5cb0a9dc 0x76f988da
        0x983e5152 0xa831c66d 0xb00327c8 0xbf597fc7
        0xc6e00bf3 0xd5a79147 0x06ca6351 0x14292967
        0x27b70a85 0x2e1b2138 0x4d2c6dfc 0x53380d13
        0x650a7354 0x766a0abb 0x81c2c92e 0x92722c85
        0xa2bfe8a1 0xa81a664b 0xc24b8b70 0xc76c51a3
        0xd192e819 0xd6990624 0xf40e3585 0x106aa070
        0x19a4c116 0x1e376c08 0x2748774c 0x34b0bcb5
        0x391c0cb3 0x4ed8aa4a 0x5b9cca4f 0x682e6ff3
        0x748f82ee 0x78a5636f 0x84c87814 0x8cc70208
        0x90befffa 0xa4506ceb 0xbef9a3f7 0xc67178f2
    }
    set h {
        0x6a09e667 0xbb67ae85 0x3c6ef372 0xa54ff53a
        0x510e527f 0x9b05688c 0x1f83d9ab 0x5be0cd19
    }

    binary scan $data cu* bytes
    set bitLength [expr {[llength $bytes] * 8}]
    lappend bytes 128
    while {[llength $bytes] % 64 != 56} {
        lappend bytes 0
    }
    for {set shift 56} {$shift >= 0} {incr shift -8} {
        lappend bytes [expr {($bitLength >> $shift) & 0xff}]
    }

    set total [llength $bytes]
    for {set offset 0} {$offset < $total} {incr offset 64} {
        set w {}
        for {set i 0} {$i < 16} {incr i} {
            set p [expr {$offset + 4 * $i}]
            set value [expr {
                ([lindex $bytes $p] << 24) |
                ([lindex $bytes [expr {$p + 1}]] << 16) |
                ([lindex $bytes [expr {$p + 2}]] << 8) |
                [lindex $bytes [expr {$p + 3}]]
            }]
            lappend w $value
        }
        for {set i 16} {$i < 64} {incr i} {
            set x [lindex $w [expr {$i - 15}]]
            set s0 [expr {((($x >> 7) | ($x << 25)) ^ (($x >> 18) | ($x << 14)) ^ ($x >> 3)) & $mask}]
            set y [lindex $w [expr {$i - 2}]]
            set s1 [expr {((($y >> 17) | ($y << 15)) ^ (($y >> 19) | ($y << 13)) ^ ($y >> 10)) & $mask}]
            set value [expr {([lindex $w [expr {$i - 16}]] + $s0 + [lindex $w [expr {$i - 7}]] + $s1) & $mask}]
            lappend w $value
        }

        lassign $h a b c d e f g hh
        for {set i 0} {$i < 64} {incr i} {
            set s1 [expr {((($e >> 6) | ($e << 26)) ^ (($e >> 11) | ($e << 21)) ^ (($e >> 25) | ($e << 7))) & $mask}]
            set ch [expr {(($e & $f) ^ ((~$e) & $g)) & $mask}]
            set temp1 [expr {($hh + $s1 + $ch + [lindex $constants $i] + [lindex $w $i]) & $mask}]
            set s0 [expr {((($a >> 2) | ($a << 30)) ^ (($a >> 13) | ($a << 19)) ^ (($a >> 22) | ($a << 10))) & $mask}]
            set maj [expr {(($a & $b) ^ ($a & $c) ^ ($b & $c)) & $mask}]
            set temp2 [expr {($s0 + $maj) & $mask}]
            set hh $g
            set g $f
            set f $e
            set e [expr {($d + $temp1) & $mask}]
            set d $c
            set c $b
            set b $a
            set a [expr {($temp1 + $temp2) & $mask}]
        }
        set h [list \
            [expr {([lindex $h 0] + $a) & $mask}] \
            [expr {([lindex $h 1] + $b) & $mask}] \
            [expr {([lindex $h 2] + $c) & $mask}] \
            [expr {([lindex $h 3] + $d) & $mask}] \
            [expr {([lindex $h 4] + $e) & $mask}] \
            [expr {([lindex $h 5] + $f) & $mask}] \
            [expr {([lindex $h 6] + $g) & $mask}] \
            [expr {([lindex $h 7] + $hh) & $mask}]
        ]
    }

    set result ""
    foreach value $h {
        append result [format %08x $value]
    }
    return $result
}

proc littleEndian {bytes offset count} {
    set value 0
    for {set i [expr {$count - 1}]} {$i >= 0} {incr i -1} {
        set value [expr {($value << 8) | [lindex $bytes [expr {$offset + $i}]]}]
    }
    return $value
}

proc crc32 {data} {
    set crc 0xffffffff
    binary scan $data cu* bytes
    foreach byte $bytes {
        set crc [expr {$crc ^ $byte}]
        for {set bit 0} {$bit < 8} {incr bit} {
            if {$crc & 1} {
                set crc [expr {(($crc >> 1) ^ 0xedb88320) & 0xffffffff}]
            } else {
                set crc [expr {($crc >> 1) & 0xffffffff}]
            }
        }
    }
    return [expr {($crc ^ 0xffffffff) & 0xffffffff}]
}

proc zipContents {data name} {
    binary scan $data cu* bytes
    set length [llength $bytes]
    set searchStart [expr {max(0, $length - 65557)}]
    set eocd -1
    for {set i [expr {$length - 22}]} {$i >= $searchStart} {incr i -1} {
        if {$i + 3 < $length &&
            [lindex $bytes $i] == 80 &&
            [lindex $bytes [expr {$i + 1}]] == 75 &&
            [lindex $bytes [expr {$i + 2}]] == 5 &&
            [lindex $bytes [expr {$i + 3}]] == 6} {
            set eocd $i
            break
        }
    }
    if {$eocd < 0} {
        error "Corrupt archive: $name"
    }

    set entryCount [littleEndian $bytes [expr {$eocd + 10}] 2]
    set directoryOffset [littleEndian $bytes [expr {$eocd + 16}] 4]
    set offset $directoryOffset
    set contents {}

    for {set entry 0} {$entry < $entryCount} {incr entry} {
        if {$offset + 46 > $length ||
            [littleEndian $bytes $offset 4] != 0x02014b50} {
            error "Corrupt archive: $name"
        }

        set flags [littleEndian $bytes [expr {$offset + 8}] 2]
        set method [littleEndian $bytes [expr {$offset + 10}] 2]
        set expectedCrc [littleEndian $bytes [expr {$offset + 16}] 4]
        set compressedSize [littleEndian $bytes [expr {$offset + 20}] 4]
        set uncompressedSize [littleEndian $bytes [expr {$offset + 24}] 4]
        set filenameLength [littleEndian $bytes [expr {$offset + 28}] 2]
        set extraLength [littleEndian $bytes [expr {$offset + 30}] 2]
        set commentLength [littleEndian $bytes [expr {$offset + 32}] 2]
        set localOffset [littleEndian $bytes [expr {$offset + 42}] 4]

        set filenameBytes [lrange $bytes [expr {$offset + 46}] [expr {$offset + 45 + $filenameLength}]]
        set filename [encoding convertfrom utf-8 [binary format cu* $filenameBytes]]

        set localNameLength [littleEndian $bytes [expr {$localOffset + 26}] 2]
        set localExtraLength [littleEndian $bytes [expr {$localOffset + 28}] 2]
        if {$localOffset + 30 > $length ||
            [littleEndian $bytes $localOffset 4] != 0x04034b50 ||
            $localOffset + 30 + $localNameLength + $localExtraLength + $compressedSize > $length} {
            error "Corrupt archive: $name"
        }
        if {$flags & 1} {
            error "Corrupt archive: $name"
        }

        set dataOffset [expr {$localOffset + 30 + $localNameLength + $localExtraLength}]
        set compressed [binary format cu* [lrange $bytes $dataOffset [expr {$dataOffset + $compressedSize - 1}]]]
        switch -- $method {
            0 {
                set extracted $compressed
            }
            8 {
                if {[catch {
                    set stream [zlib stream inflate -nowrap]
                    $stream put $compressed
                    set extracted [$stream get]
                    $stream close
                } message]} {
                    catch {$stream close}
                    error "Corrupt archive: $name"
                }
            }
            default {
                error "Corrupt archive: $name"
            }
        }

        if {[string length $extracted] != $uncompressedSize ||
            [crc32 $extracted] != $expectedCrc} {
            error "Corrupt archive: $name"
        }
        dict set contents $filename $extracted
        set offset [expr {$offset + 46 + $filenameLength + $extraLength + $commentLength}]
    }

    return $contents
}

proc jsonQuote {value} {
    set result "\""
    foreach character [split $value ""] {
        scan $character %c code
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
                    append result [format {\u%04x} $code]
                } else {
                    append result $character
                }
            }
        }
    }
    append result "\""
    return $result
}

proc formatResults {results} {
    if {![llength $results]} {
        return "\[\]"
    }
    set output "\[\n"
    set first 1
    foreach result $results {
        if {!$first} {
            append output ",\n"
        }
        set first 0
        append output "  \{\n"
        append output "    \"name\": [jsonQuote [dict get $result name]],\n"
        append output "    \"sha256\": [jsonQuote [dict get $result sha256]],\n"
        append output "    \"bytes\": [dict get $result bytes],\n"
        append output "    \"verified\": true\n"
        append output "  \}"
    }
    append output "\n\]"
    return $output
}

proc parseArguments {argv} {
    set baseUrl ""
    set report ""
    set haveBase 0
    set haveReport 0
    for {set i 0} {$i < [llength $argv]} {incr i} {
        set option [lindex $argv $i]
        if {$option ni {--base-url --report}} {
            error "unrecognized arguments: $option"
        }
        if {$i + 1 >= [llength $argv]} {
            error "argument $option: expected one argument"
        }
        incr i
        set value [lindex $argv $i]
        if {$option eq "--base-url"} {
            set baseUrl $value
            set haveBase 1
        } else {
            set report $value
            set haveReport 1
        }
    }
    if {!$haveBase} {
        error "the following arguments are required: --base-url"
    }
    if {!$haveReport} {
        error "the following arguments are required: --report"
    }
    return [list $baseUrl $report]
}

lassign [parseArguments $argv] baseUrl reportPath

set scriptPath [file normalize [info script]]
set root [file dirname [file dirname $scriptPath]]
set checksumPath [file join $root public downloads tiktok-live-companion-0.8.2-SHA256.txt]
set checksumChannel [open $checksumPath r]
try {
    fconfigure $checksumChannel -encoding utf-8 -translation auto
    set checksumText [read $checksumChannel]
} finally {
    close $checksumChannel
}

if {[string match -nocase "https://*" $baseUrl]} {
    if {[catch {package require tls}]} {
        error "HTTPS support requires the Tcl tls package"
    }
    http::register https 443 ::tls::socket
}

set results {}
foreach line [split $checksumText "\n"] {
    set line [string trimright $line "\r"]
    if {$line eq ""} {
        continue
    }
    set separator [string first "  " $line]
    if {$separator < 0} {
        error "Invalid checksum entry: $line"
    }
    set expected [string range $line 0 [expr {$separator - 1}]]
    set name [string range $line [expr {$separator + 2}] end]
    set url "[string trimright $baseUrl /]/downloads/$name"

    set token [http::geturl $url -timeout 30000 -binary 1]
    try {
        set status [http::ncode $token]
        if {![string match "2*" $status]} {
            error "HTTP request failed for $url: [http::code $token]"
        }
        set data [http::data $token]
    } finally {
        http::cleanup $token
    }

    set actual [sha256 $data]
    set committedPath [file join $root public downloads $name]
    set committed [readBinaryFile $committedPath]
    if {$actual ne $expected || $data ne $committed} {
        error "HTTP artifact mismatch: $name"
    }

    set archive [zipContents $data $name]
    if {[string first "-extension-" $name] >= 0} {
        if {![dict exists $archive manifest.json]} {
            error "Corrupt archive: $name"
        }
        set manifest [dict get $archive manifest.json]
        if {![regexp {"version"\s*:\s*"([^"]*)"} $manifest -> version] || $version ne "0.8.2"} {
            error "Wrong extension version"
        }
        foreach source {background.js content.js sidepanel.js sidepanel.html} {
            set sourcePath [file join [file dirname $root] plugin-source browser-extension $source]
            if {![dict exists $archive $source] ||
                [dict get $archive $source] ne [readBinaryFile $sourcePath]} {
                error "Extension source mismatch: $source"
            }
        }
    }

    lappend results [dict create \
        name $name \
        sha256 $actual \
        bytes [string length $data] \
        verified 1]
}

set renderedResults [formatResults $results]
set reportChannel [open $reportPath w]
try {
    fconfigure $reportChannel -encoding utf-8 -translation lf
    puts -nonewline $reportChannel "\{\n  \"base_url\": [jsonQuote $baseUrl],\n  \"artifacts\": [string map [list "\n" "\n  "] $renderedResults]\n\}"
} finally {
    close $reportChannel
}

puts $renderedResults
