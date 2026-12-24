#!/usr/bin/env tclsh
# abstraction-provenance: {"artifact_sha256": "108a94439ad92f90210b2822b3346c5c06bf4c7fef0164da6885bf73aa05a414", "source_sha256": "63aefcaed5736baa675c1711ca9e943a6a6ab62c564c553403bbd1cca8a84a8a", "target_language": "tcl"}
# eval-review.css — portiert nach tcl
# Quelle: css, Projects@abstractions:css/eval-review.css
# Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py

proc D {args} {
    return $args
}

proc addRule {selector declarations} {
    global document
    lappend document [list rule $selector $declarations]
}

proc addComment {text} {
    global document
    lappend document [list comment $text]
}

proc renderDocument {} {
    global document
    set output ""

    foreach item $document {
        set type [lindex $item 0]
        if {$type eq "comment"} {
            append output "/* [lindex $item 1] */\n"
            continue
        }

        set selector [lindex $item 1]
        set declarations [lindex $item 2]
        append output "$selector {\n"
        foreach {property value} $declarations {
            append output "  $property: $value;\n"
        }
        append output "}\n\n"
    }

    return $output
}

if {$argc != 1} {
    puts stderr "Usage: $argv0 output.css"
    exit 1
}

set document {}

addComment {abstraction-provenance: {"artifact_sha256": "d20cc8b68fe5b1b7d37694b7d7255c60a870b7de1e05b672f4f91c9dec72f7a1", "source_sha256": "32c553ff84db01353f38346d4062c20eca53266e73641dd91fab7299527d9d37", "target_language": "css"}}
addComment {eval-review.html — portiert nach css}
addComment {Quelle: html, Projects@python-hardener:python-hardener/eval-review.html}
addComment {Erzeugt: 2026-11-26 durch ABSTRACTIONS_MANAGER.py}
append document [list blank]

addRule {:root} [D \
    --bg #faf9f5 \
    --surface #ffffff \
    --border #e8e6dc \
    --text #141413 \
    --text-muted #b0aea5 \
    --accent #d97757 \
    --accent-hover #c4613f \
    --green #788c5d \
    --green-bg #eef2e8 \
    --red #c44 \
    --red-bg #fceaea \
    --header-bg #141413 \
    --header-text #faf9f5 \
    --radius {6px}]

addRule {*} [D \
    box-sizing {border-box} \
    margin 0 \
    padding 0]

addRule {body} [D \
    font-family {'Lora', Georgia, serif} \
    background {var(--bg)} \
    color {var(--text)} \
    height {100vh} \
    display flex \
    flex-direction column]

addComment {---- Header ----}
addRule {.header} [D \
    background {var(--header-bg)} \
    color {var(--header-text)} \
    padding {1rem 2rem} \
    display flex \
    justify-content {space-between} \
    align-items center \
    flex-shrink 0]

addRule {.header h1} [D \
    font-family {'Poppins', sans-serif} \
    font-size {1.25rem} \
    font-weight 600]

addRule {.header .instructions} [D \
    font-size {0.8rem} \
    opacity 0.7 \
    margin-top {0.25rem}]

addRule {.header .progress} [D \
    font-size {0.875rem} \
    opacity 0.8 \
    text-align right]

addComment {---- Main content ----}
addRule {.main} [D \
    flex 1 \
    overflow-y auto \
    padding {1.5rem 2rem} \
    display flex \
    flex-direction column \
    gap {1.25rem}]

addComment {---- Sections ----}
addRule {.section} [D \
    background {var(--surface)} \
    border {1px solid var(--border)} \
    border-radius {var(--radius)} \
    flex-shrink 0]

addRule {.section-header} [D \
    font-family {'Poppins', sans-serif} \
    padding {0.75rem 1rem} \
    font-size {0.75rem} \
    font-weight 500 \
    text-transform uppercase \
    letter-spacing {0.05em} \
    color {var(--text-muted)} \
    border-bottom {1px solid var(--border)} \
    background {var(--bg)}]

addRule {.section-body} [D \
    padding {1rem}]

addComment {---- Config badge ----}
addRule {.config-badge} [D \
    display inline-block \
    padding {0.2rem 0.625rem} \
    border-radius {9999px} \
    font-family {'Poppins', sans-serif} \
    font-size {0.6875rem} \
    font-weight 600 \
    text-transform uppercase \
    letter-spacing {0.03em} \
    margin-left {0.75rem} \
    vertical-align middle]

addRule {.config-badge.config-primary} [D \
    background {rgba(33, 150, 243, 0.12)} \
    color #1976d2]

addRule {.config-badge.config-baseline} [D \
    background {rgba(255, 193, 7, 0.15)} \
    color #f57f17]

addComment {---- Prompt ----}
addRule {.prompt-text} [D \
    white-space pre-wrap \
    font-size {0.9375rem} \
    line-height 1.6]

addComment {---- Outputs ----}
addRule {.output-file} [D \
    border {1px solid var(--border)} \
    border-radius {var(--radius)} \
    overflow hidden]

addRule {.output-file + .output-file} [D \
    margin-top {1rem}]

addRule {.output-file-header} [D \
    padding {0.5rem 0.75rem} \
    font-size {0.8rem} \
    font-weight 600 \
    color {var(--text-muted)} \
    background {var(--bg)} \
    border-bottom {1px solid var(--border)} \
    font-family {'SF Mono', SFMono-Regular, Consolas, 'Liberation Mono', Menlo, monospace} \
    display flex \
    justify-content {space-between} \
    align-items center]

addRule {.output-file-header .dl-btn} [D \
    font-size {0.7rem} \
    color {var(--accent)} \
    text-decoration none \
    cursor pointer \
    font-family {-apple-system, BlinkMacSystemFont, 'Segoe UI', sans-serif} \
    font-weight 500 \
    opacity 0.8]

addRule {.output-file-header .dl-btn:hover} [D \
    opacity 1 \
    text-decoration underline]

addRule {.output-file-content} [D \
    padding {0.75rem} \
    overflow-x auto]

addRule {.output-file-content pre} [D \
    font-size {0.8125rem} \
    line-height 1.5 \
    white-space pre-wrap \
    word-break break-word \
    font-family {'SF Mono', SFMono-Regular, Consolas, 'Liberation Mono', Menlo, monospace}]

addRule {.output-file-content img} [D \
    max-width {100%} \
    height auto \
    border-radius {4px}]

addRule {.output-file-content iframe} [D \
    width {100%} \
    height {600px} \
    border none]

addRule {.output-file-content table} [D \
    border-collapse collapse \
    font-size {0.8125rem} \
    width {100%}]

addRule {.output-file-content table td, .output-file-content table th} [D \
    border {1px solid var(--border)} \
    padding {0.375rem 0.5rem} \
    text-align left]

addRule {.output-file-content table th} [D \
    background {var(--bg)} \
    font-weight 600]

addRule {.output-file-content .download-link} [D \
    display inline-flex \
    align-items center \
    gap {0.5rem} \
    padding {0.5rem 1rem} \
    background {var(--bg)} \
    border {1px solid var(--border)} \
    border-radius {4px} \
    color {var(--accent)} \
    text-decoration none \
    font-size {0.875rem} \
    cursor pointer]

addRule {.output-file-content .download-link:hover} [D \
    background {var(--border)}]

addRule {.empty-state} [D \
    color {var(--text-muted)} \
    font-style italic \
    padding {2rem} \
    text-align center]

addComment {---- Feedback ----}
addRule {.prev-feedback} [D \
    background {var(--bg)} \
    border {1px solid var(--border)} \
    border-radius {4px} \
    padding {0.625rem 0.75rem} \
    margin-top {0.75rem} \
    font-size {0.8125rem} \
    color {var(--text-muted)} \
    line-height 1.5]

addRule {.prev-feedback-label} [D \
    font-size {0.7rem} \
    font-weight 600 \
    text-transform uppercase \
    letter-spacing {0.04em} \
    margin-bottom {0.25rem} \
    color {var(--text-muted)}]

addRule {.feedback-textarea} [D \
    width {100%} \
    min-height {100px} \
    padding {0.75rem} \
    border {1px solid var(--border)} \
    border-radius {4px} \
    font-family inherit \
    font-size {0.9375rem} \
    line-height 1.5 \
    resize vertical \
    color {var(--text)}]

addRule {.feedback-textarea:focus} [D \
    outline none \
    border-color {var(--accent)} \
    box-shadow {0 0 0 3px rgba(37, 99, 235, 0.1)}]

addRule {.feedback-status} [D \
    font-size {0.75rem} \
    color {var(--text-muted)} \
    margin-top {0.5rem} \
    min-height {1.1em}]

addComment {---- Grades (collapsible) ----}
addRule {.grades-toggle} [D \
    display flex \
    align-items center \
    cursor pointer \
    user-select none]

addRule {.grades-toggle:hover} [D \
    color {var(--accent)}]

addRule {.grades-toggle .arrow} [D \
    margin-right {0.5rem} \
    transition {transform 0.15s} \
    font-size {0.75rem}]

addRule {.grades-toggle .arrow.open} [D \
    transform {rotate(90deg)}]

addRule {.grades-content} [D \
    display none \
    margin-top {0.75rem}]

addRule {.grades-content.open} [D \
    display block]

addRule {.grades-summary} [D \
    font-size {0.875rem} \
    margin-bottom {0.75rem} \
    display flex \
    align-items center \
    gap {0.5rem}]

addRule {.grade-badge} [D \
    display inline-block \
    padding {0.125rem 0.5rem} \
    border-radius {9999px} \
    font-size {0.75rem} \
    font-weight 600]

addRule {.grade-pass} [D \
    background {var(--green-bg)} \
    color {var(--green)}]

addRule {.grade-fail} [D \
    background {var(--red-bg)} \
    color {var(--red)}]

addRule {.assertion-list} [D \
    list-style none]

addRule {.assertion-item} [D \
    padding {0.625rem 0} \
    border-bottom {1px solid var(--border)} \
    font-size {0.8125rem}]

addRule {.assertion-item:last-child} [D \
    border-bottom none]

addRule {.assertion-status} [D \
    font-weight 600 \
    margin-right {0.5rem}]

addRule {.assertion-status.pass} [D \
    color {var(--green)}]

addRule {.assertion-status.fail} [D \
    color {var(--red)}]

addRule {.assertion-evidence} [D \
    color {var(--text-muted)} \
    font-size {0.75rem} \
    margin-top {0.25rem} \
    padding-left {1.5rem}]

addComment {---- View tabs ----}
addRule {.view-tabs} [D \
    display flex \
    gap 0 \
    padding {0 2rem} \
    background {var(--bg)} \
    border-bottom {1px solid var(--border)} \
    flex-shrink 0]

addRule {.view-tab} [D \
    font-family {'Poppins', sans-serif} \
    padding {0.625rem 1.25rem} \
    font-size {0.8125rem} \
    font-weight 500 \
    cursor pointer \
    border none \
    background none \
    color {var(--text-muted)} \
    border-bottom {2px solid transparent} \
    transition {all 0.15s}]

addRule {.view-tab:hover} [D \
    color {var(--text)}]

addRule {.view-tab.active} [D \
    color {var(--accent)} \
    border-bottom-color {var(--accent)}]

addRule {.view-panel} [D \
    display none]

addRule {.view-panel.active} [D \
    display flex \
    flex-direction column \
    flex 1 \
    overflow hidden]

addComment {---- Benchmark view ----}
addRule {.benchmark-view} [D \
    padding {1.5rem 2rem} \
    overflow-y auto \
    flex 1]

addRule {.benchmark-table} [D \
    border-collapse collapse \
    background {var(--surface)} \
    border {1px solid var(--border)} \
    border-radius {var(--radius)} \
    font-size {0.8125rem} \
    width {100%} \
    margin-bottom {1.5rem}]

addRule {.benchmark-table th, .benchmark-table td} [D \
    padding {0.625rem 0.75rem} \
    text-align left \
    border {1px solid var(--border)}]

addRule {.benchmark-table th} [D \
    font-family {'Poppins', sans-serif} \
    background {var(--header-bg)} \
    color {var(--header-text)} \
    font-weight 500 \
    font-size {0.75rem} \
    text-transform uppercase \
    letter-spacing {0.04em}]

addRule {.benchmark-table tr:hover} [D \
    background {var(--bg)}]

addRule {.benchmark-table tr.benchmark-row-with} [D \
    background {rgba(33, 150, 243, 0.06)}]

addRule {.benchmark-table tr.benchmark-row-without} [D \
    background {rgba(255, 193, 7, 0.06)}]

addRule {.benchmark-table tr.benchmark-row-with:hover} [D \
    background {rgba(33, 150, 243, 0.12)}]

addRule {.benchmark-table tr.benchmark-row-without:hover} [D \
    background {rgba(255, 193, 7, 0.12)}]

addRule {.benchmark-table tr.benchmark-row-avg} [D \
    font-weight 600 \
    border-top {2px solid var(--border)}]

addRule {.benchmark-table tr.benchmark-row-avg.benchmark-row-with} [D \
    background {rgba(33, 150, 243, 0.12)}]

addRule {.benchmark-table tr.benchmark-row-avg.benchmark-row-without} [D \
    background {rgba(255, 193, 7, 0.12)}]

addRule {.benchmark-delta-positive} [D \
    color {var(--green)} \
    font-weight 600]

addRule {.benchmark-delta-negative} [D \
    color {var(--red)} \
    font-weight 600]

addRule {.benchmark-notes} [D \
    background {var(--surface)} \
    border {1px solid var(--border)} \
    border-radius {var(--radius)} \
    padding {1rem}]

addRule {.benchmark-notes h3} [D \
    font-family {'Poppins', sans-serif} \
    font-size {0.875rem} \
    margin-bottom {0.75rem}]

addRule {.benchmark-notes ul} [D \
    list-style disc \
    padding-left {1.25rem}]

addRule {.benchmark-notes li} [D \
    font-size {0.8125rem} \
    line-height 1.6 \
    margin-bottom {0.375rem}]

addRule {.benchmark-empty} [D \
    color {var(--text-muted)} \
    font-style italic \
    text-align center \
    padding {3rem}]

addComment {---- Navigation ----}
addRule {.nav} [D \
    display flex \
    justify-content {space-between} \
    align-items center \
    padding {1rem 2rem} \
    border-top {1px solid var(--border)} \
    background {var(--surface)} \
    flex-shrink 0]

addRule {.nav-btn} [D \
    font-family {'Poppins', sans-serif} \
    padding {0.5rem 1.25rem} \
    border {1px solid var(--border)} \
    border-radius {var(--radius)} \
    background {var(--surface)} \
    cursor pointer \
    font-size {0.875rem} \
    font-weight 500 \
    color {var(--text)} \
    transition {all 0.15s}]

addRule {.nav-btn:hover:not(:disabled)} [D \
    background {var(--bg)} \
    border-color {var(--text-muted)}]

addRule {.nav-btn:disabled} [D \
    opacity 0.4 \
    cursor not-allowed]

addRule {.done-btn} [D \
    font-family {'Poppins', sans-serif} \
    padding {0.5rem 1.5rem} \
    border {1px solid var(--border)} \
    border-radius {var(--radius)} \
    background {var(--surface)} \
    color {var(--text)} \
    cursor pointer \
    font-size {0.875rem} \
    font-weight 500 \
    transition {all 0.15s}]

addRule {.done-btn:hover} [D \
    background {var(--bg)} \
    border-color {var(--text-muted)}]

addRule {.done-btn.ready} [D \
    border none \
    background {var(--accent)} \
    color white \
    font-weight 600]

addRule {.done-btn.ready:hover} [D \
    background {var(--accent-hover)}]

addComment {---- Done overlay ----}
addRule {.done-overlay} [D \
    display none \
    position fixed \
    inset 0 \
    background {rgba(0, 0, 0, 0.5)} \
    z-index 100 \
    justify-content center \
    align-items center]

addRule {.done-overlay.visible} [D \
    display flex]

addRule {.done-card} [D \
    background {var(--surface)} \
    border-radius {12px} \
    padding {2rem 3rem} \
    text-align center \
    box-shadow {0 20px 60px rgba(0, 0, 0, 0.3)} \
    max-width {500px}]

addRule {.done-card h2} [D \
    font-size {1.5rem} \
    margin-bottom {0.5rem}]

addRule {.done-card p} [D \
    color {var(--text-muted)} \
    margin-bottom {1.5rem} \
    line-height 1.5]

addRule {.done-card .btn-row} [D \
    display flex \
    gap {0.5rem} \
    justify-content center]

addRule {.done-card button} [D \
    padding {0.5rem 1.25rem} \
    border {1px solid var(--border)} \
    border-radius {var(--radius)} \
    background {var(--surface)} \
    cursor pointer \
    font-size {0.875rem}]

addRule {.done-card button:hover} [D \
    background {var(--bg)}]

addComment {---- Toast ----}
addRule {.toast} [D \
    position fixed \
    bottom {5rem} \
    left {50%} \
    transform {translateX(-50%)} \
    background {var(--header-bg)} \
    color {var(--header-text)} \
    padding {0.625rem 1.25rem} \
    border-radius {var(--radius)} \
    font-size {0.875rem} \
    opacity 0 \
    transition {opacity 0.3s} \
    pointer-events none \
    z-index 200]

addRule {.toast.visible} [D \
    opacity 1]

set outputPath [lindex $argv 0]
set file [open $outputPath w]
fconfigure $file -encoding utf-8 -translation lf

set css ""
foreach item $document {
    if {[lindex $item 0] eq "blank"} {
        append css "\n"
    } elseif {[lindex $item 0] eq "comment"} {
        append css "/* [lindex $item 1] */\n"
    } else {
        set selector [lindex $item 1]
        set declarations [lindex $item 2]
        append css "$selector {\n"
        foreach {property value} $declarations {
            append css "  $property: $value;\n"
        }
        append css "}\n\n"
    }
}

puts -nonewline $file $css
close $file
