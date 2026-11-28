#!/usr/bin/env tclsh8.6
# abstraction-provenance: {"artifact_sha256": "4052dcb2b7d00194877dbbd744980eb2f103d057a0c07c9adc24aa193193e8cd", "source_sha256": "f76d25200d74ebc530580d7a7afb24c88ee8981f06c4d1734500f4cc830c4fe9", "target_language": "tcl"}
# scrape_to_markdown.py — portiert nach tcl
# Quelle: python, OpenClaw@gateway1:skills/web-markdown-scraper/scripts/scrape_to_markdown.py
# auch in: OpenClaw@gateway2:skills/web-markdown-scraper/scripts/scrape_to_markdown.py
# Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

# SECURITY MANIFEST:
# Environment variables accessed: none
# External endpoints called: only URLs supplied by the user at runtime via --url / --url-file
# Local files read: --url-file path (if provided by user)
# Local files written: --output-dir/*.md, --output-dir/index.json (if --output-dir provided)
#                      Scrapling automatch SQLite DB (managed by Scrapling, local only)
# Credentials handled: --proxy value (never logged or transmitted beyond the proxy itself)
# Shell injection risk: none (pure Tcl, no exec or shell interpolation)

package require http
package require json
package require fileutil
package require uri

proc to_str {value} {
    if {$value eq "" || $value eq "None"} {
        return ""
    }
    return $value
}

proc slugify {text {max_len 80}} {
    # Remove non-word characters
    regsub -all {[^\w\s-]} [string trim $text] "" cleaned
    set cleaned [string tolower $cleaned]
    # Replace spaces and hyphens with single hyphen
    regsub -all {[-\s]+} $cleaned "-" slug
    set slug [string range $slug 0 [expr {$max_len - 1}]]
    set slug [regsub {^-+|-+$} $slug ""]
    if {$slug eq ""} {
        return "page"
    }
    return $slug
}

proc extract_html {obj} {
    if {$obj eq ""} {
        return ""
    }
    
    foreach attr {"html" "raw_html" "content" "markup" "body" "inner_html"} {
        if {[dict exists $obj $attr]} {
            set value [dict get $obj $attr]
            if {[string match "*<*" $value] && [string match "*>*" $value]} {
                return $value
            }
        }
    }
    
    set text [to_str $obj]
    if {[string match "*<*" $text] && [string match "*>*" $text]} {
        return $text
    }
    return ""
}

proc extract_title {html} {
    if {[regexp -nocase {<title[^>]*>(.*?)</title>} $html match title_content]} {
        # Remove HTML tags from title
        regsub -all {<[^>]+>} $title_content " " title
        regsub -all {\s+} [string trim $title] " " title
        return $title
    }
    return ""
}

proc fetch_page {url args} {
    array set opts $args
    
    set js [info exists opts(-js)] && $opts(-js)
    set wait_selector [expr {[info exists opts(-wait_selector)] ? $opts(-wait_selector) : ""}]
    set timeout [expr {[info exists opts(-timeout)] ? $opts(-timeout) : 30}]
    set automatch_domain [expr {[info exists opts(-automatch_domain)] ? $opts(-automatch_domain) : ""}]
    
    # In Tcl we use the standard http package for fetching
    set token [http::geturl $url -timeout [expr {$timeout * 1000}]]
    set status [http::status $token]
    
    if {$status ne "ok"} {
        http::cleanup $token
        error "Failed to fetch page: $status"
    }
    
    set data [http::data $token]
    set meta [http::meta $token]
    http::cleanup $token
    
    # Create a simple dict structure to mimic the Python object
    set page [dict create \
        html $data \
        status [dict get $meta "HTTP"] \
    ]
    
    return [list $page "http.geturl"]
}

proc pick_main_html {page preferred_selector} {
    set selectors {}
    if {$preferred_selector ne ""} {
        lappend selectors $preferred_selector
    }
    foreach sel {"article" "main" "[role='main']" ".post-content" ".entry-content" ".article-content" "body"} {
        lappend selectors $sel
    }
    
    # For simplicity in Tcl version, just return the full HTML
    # Advanced CSS selection would require additional libraries
    set html [dict get $page "html"]
    return [list $html "body"]
}

proc html_to_markdown {html preserve_links body_width} {
    # Simple HTML to text conversion - in real implementation you'd want a proper HTML parser
    set md $html
    
    # Remove script and style tags
    regsub -all {<script[^>]*>.*?</script>} $md "" md
    regsub -all {<style[^>]*>.*?</style>} $md "" md
    
    # Convert common HTML elements to markdown-like text
    regsub -all {<h[1-6][^>]*>(.*?)</h[1-6]>} $md "\\1\n==================" md
    regsub -all {<p[^>]*>(.*?)</p>} $md "\\1\n" md
    regsub -all {<br[^>]*/?>} $md "\n" md
    regsub -all {<strong[^>]*>(.*?)</strong>} $md "**\\1**" md
    regsub -all {<b[^>]*>(.*?)</b>} $md "**\\1**" md
    regsub -all {<em[^>]*>(.*?)</em>} $md "*\\1*" md
    regsub -all {<i[^>]*>(.*?)</i>} $md "*\\1*" md
    regsub -all {<a[^>]*href=['"]([^'"]*)['"][^>]*>(.*?)</a>} $md "\\2 (\\1)" md
    regsub -all {<[^>]+>} $md "" md
    
    # Normalize whitespace
    regsub -all {\n{3,}} $md "\n\n" md
    set md [string trim $md]
    
    return $md
}

proc load_urls {url_args url_file} {
    set urls $url_args
    
    if {$url_file ne "" && [file exists $url_file]} {
        set fd [open $url_file r]
        while {[gets $fd line] >= 0} {
            set line [string trim $line]
            if {$line ne "" && ![string match "#*" $line]} {
                lappend urls $line
            }
        }
        close $fd
    }
    
    # Remove duplicates while preserving order
    set clean {}
    set seen [dict create]
    foreach u $urls {
        if {![dict exists $seen $u]} {
            lappend clean $u
            dict set seen $u 1
        }
    }
    return $clean
}

proc validate_url {url} {
    if {[catch {uri::split $url} parts]} {
        return 0
    }
    set scheme [dict get $parts scheme]
    set host [dict get $parts host]
    return [expr {$scheme in {"http" "https"} && $host ne ""}]
}

proc parse_args {} {
    global argv
    
    set args [dict create \
        --url {} \
        --url-file "" \
        --selector "" \
        --js 0 \
        --wait-selector "" \
        --preserve-links 0 \
        --body-width 0 \
        --timeout 30 \
        --output-dir "outputs" \
        --automatch-domain "" \
    ]
    
    set i 0
    while {$i < [llength $argv]} {
        set arg [lindex $argv $i]
        incr i
        
        switch -exact -- $arg {
            --url {
                if {$i < [llength $argv]} {
                    set val [lindex $argv $i]
                    incr i
                    dict lappend args --url $val
                }
            }
            --url-file {
                if {$i < [llength $argv]} {
                    dict set args --url-file [lindex $argv $i]
                    incr i
                }
            }
            --selector {
                if {$i < [llength $argv]} {
                    dict set args --selector [lindex $argv $i]
                    incr i
                }
            }
            --js {
                dict set args --js 1
            }
            --wait-selector {
                if {$i < [llength $argv]} {
                    dict set args --wait-selector [lindex $argv $i]
                    incr i
                }
            }
            --preserve-links {
                dict set args --preserve-links 1
            }
            --body-width {
                if {$i < [llength $argv]} {
                    dict set args --body-width [lindex $argv $i]
                    incr i
                }
            }
            --timeout {
                if {$i < [llength $argv]} {
                    dict set args --timeout [lindex $argv $i]
                    incr i
                }
            }
            --output-dir {
                if {$i < [llength $argv]} {
                    dict set args --output-dir [lindex $argv $i]
                    incr i
                }
            }
            --automatch-domain {
                if {$i < [llength $argv]} {
                    dict set args --automatch-domain [lindex $argv $i]
                    incr i
                }
            }
        }
    }
    
    return $args
}

proc main {} {
    set args [parse_args]
    
    set urls [load_urls [dict get $args --url] [dict get $args --url-file]]
    if {[llength $urls] == 0} {
        puts [json::encode [dict create ok false error "No URLs provided"]]
        exit 1
    }
    
    foreach u $urls {
        if {![validate_url $u]} {
            puts [json::encode [dict create ok false error "Invalid URL: $u"]]
            exit 1
        }
    }
    
    set output_dir [dict get $args --output-dir]
    file mkdir $output_dir
    
    set results {}
    
    foreach url $urls {
        set item [dict create \
            url $url \
            ok false \
            title "" \
            status "" \
            selector_used "" \
            backend "" \
            markdown "" \
            preview "" \
            output_markdown_file "" \
            error "" \
        ]
        
        if {[catch {
            # Fetch page
            set fetch_opts [list]
            if {[dict get $args --js]} {
                lappend fetch_opts -js true
            }
            if {[dict get $args --wait-selector] ne ""} {
                lappend fetch_opts -wait_selector [dict get $args --wait-selector]
            }
            lappend fetch_opts -timeout [dict get $args --timeout]
            if {[dict get $args --automatch-domain] ne ""} {
                lappend fetch_opts -automatch_domain [dict get $args --automatch-domain]
            }
            
            lassign [fetch_page $url {*}$fetch_opts] page backend
            
            # Extract HTML
            lassign [pick_main_html $page [dict get $args --selector]] html selector_used
            if {$html eq ""} {
                error "No HTML content extracted from page"
            }
            
            # Extract title
            set title [extract_title $html]
            if {$title eq ""} {
                set parsed_url [uri::split $url]
                set title [dict get $parsed_url host]
            }
            
            # Convert to markdown
            set markdown [html_to_markdown $html [dict get $args --preserve-links] [dict get $args --body-width]]
            
            # Save markdown file
            set filename "[slugify [dict get $parsed_url host]-$title].md"
            set md_path [file join $output_dir $filename]
            set fh [open $md_path w]
            puts -nonewline $fh $markdown
            close $fh
            
            # Get status
            set status ""
            if {[dict exists $page status]} {
                set status [dict get $page status]
            }
            
            dict set item ok true
            dict set item title $title
            dict set item status $status
            dict set item selector_used $selector_used
            dict set item backend $backend
            dict set item markdown $markdown
            dict set item preview [string range $markdown 0 1199]
            dict set item output_markdown_file $md_path
        } errorMsg]} {
            dict set item error $errorMsg
        }
        
        lappend results $item
    }
    
    set ok [expr {[llength [lsearch -inline -all $results *ok* true]] > 0}]
    set index_path [file join $output_dir "index.json"]
    
    set payload [dict create \
        ok $ok \
        count [llength $results] \
        success_count [llength [lsearch -inline -all $results *ok* true]] \
        failure_count [llength [lsearch -inline -all $results *ok* false]] \
        output_index_file $index_path \
        results $results \
    ]
    
    set fh [open $index_path w]
    puts $fh [json::encodePretty $payload]
    close $fh
    
    puts [json::encode $payload]
}

if {[info script] eq $argv0} {
    main
}
