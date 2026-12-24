#!/usr/bin/env pwsh
# abstraction-provenance: {"artifact_sha256": "d0c6d1eb8d6eca5ca9c46d36f32152da4e4ab5484c37b6b2162ba78a1cd95cbc", "source_sha256": "63aefcaed5736baa675c1711ca9e943a6a6ab62c564c553403bbd1cca8a84a8a", "target_language": "powershell"}
# eval-review.css — portiert nach powershell
# Quelle: css, Projects@abstractions:css/eval-review.css
# Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py

param(
    [Parameter(Position = 0)]
    [string]$OutputPath = 'eval-review.css'
)

$script:CssLines = [System.Collections.Generic.List[string]]::new()

function Add-CssBlank {
    $script:CssLines.Add('')
}

function Add-CssComment {
    param([Parameter(Mandatory)][string]$Text)
    $script:CssLines.Add("/* $Text */")
}

function Add-CssRule {
    param(
        [Parameter(Mandatory)][string]$Selector,
        [Parameter(Mandatory)][System.Collections.IDictionary]$Declarations
    )

    $script:CssLines.Add("$Selector {")
    foreach ($property in $Declarations.Keys) {
        $script:CssLines.Add("  ${property}: $($Declarations[$property]);")
    }
    $script:CssLines.Add('}')
}

Add-CssComment 'abstraction-provenance: {"artifact_sha256": "d20cc8b68fe5b1b7d37694b7d7255c60a870b7de1e05b672f4f91c9dec72f7a1", "source_sha256": "32c553ff84db01353f38346d4062c20eca53266e73641dd91fab7299527d9d37", "target_language": "css"}'
Add-CssComment 'eval-review.html — portiert nach css'
Add-CssComment 'Quelle: html, Projects@python-hardener:python-hardener/eval-review.html'
Add-CssComment 'Erzeugt: 2026-11-26 durch ABSTRACTIONS_MANAGER.py'
Add-CssBlank

Add-CssRule ':root' ([ordered]@{
    '--bg' = '#faf9f5'
    '--surface' = '#ffffff'
    '--border' = '#e8e6dc'
    '--text' = '#141413'
    '--text-muted' = '#b0aea5'
    '--accent' = '#d97757'
    '--accent-hover' = '#c4613f'
    '--green' = '#788c5d'
    '--green-bg' = '#eef2e8'
    '--red' = '#c44'
    '--red-bg' = '#fceaea'
    '--header-bg' = '#141413'
    '--header-text' = '#faf9f5'
    '--radius' = '6px'
})
Add-CssBlank

Add-CssRule '*' ([ordered]@{
    'box-sizing' = 'border-box'
    'margin' = '0'
    'padding' = '0'
})
Add-CssBlank

Add-CssRule 'body' ([ordered]@{
    'font-family' = "'Lora', Georgia, serif"
    'background' = 'var(--bg)'
    'color' = 'var(--text)'
    'height' = '100vh'
    'display' = 'flex'
    'flex-direction' = 'column'
})
Add-CssBlank

Add-CssComment '---- Header ----'
Add-CssRule '.header' ([ordered]@{
    'background' = 'var(--header-bg)'
    'color' = 'var(--header-text)'
    'padding' = '1rem 2rem'
    'display' = 'flex'
    'justify-content' = 'space-between'
    'align-items' = 'center'
    'flex-shrink' = '0'
})
Add-CssBlank

Add-CssRule '.header h1' ([ordered]@{
    'font-family' = "'Poppins', sans-serif"
    'font-size' = '1.25rem'
    'font-weight' = '600'
})
Add-CssBlank

Add-CssRule '.header .instructions' ([ordered]@{
    'font-size' = '0.8rem'
    'opacity' = '0.7'
    'margin-top' = '0.25rem'
})
Add-CssBlank

Add-CssRule '.header .progress' ([ordered]@{
    'font-size' = '0.875rem'
    'opacity' = '0.8'
    'text-align' = 'right'
})
Add-CssBlank

Add-CssComment '---- Main content ----'
Add-CssRule '.main' ([ordered]@{
    'flex' = '1'
    'overflow-y' = 'auto'
    'padding' = '1.5rem 2rem'
    'display' = 'flex'
    'flex-direction' = 'column'
    'gap' = '1.25rem'
})
Add-CssBlank

Add-CssComment '---- Sections ----'
Add-CssRule '.section' ([ordered]@{
    'background' = 'var(--surface)'
    'border' = '1px solid var(--border)'
    'border-radius' = 'var(--radius)'
    'flex-shrink' = '0'
})
Add-CssBlank

Add-CssRule '.section-header' ([ordered]@{
    'font-family' = "'Poppins', sans-serif"
    'padding' = '0.75rem 1rem'
    'font-size' = '0.75rem'
    'font-weight' = '500'
    'text-transform' = 'uppercase'
    'letter-spacing' = '0.05em'
    'color' = 'var(--text-muted)'
    'border-bottom' = '1px solid var(--border)'
    'background' = 'var(--bg)'
})
Add-CssBlank

Add-CssRule '.section-body' ([ordered]@{
    'padding' = '1rem'
})
Add-CssBlank

Add-CssComment '---- Config badge ----'
Add-CssRule '.config-badge' ([ordered]@{
    'display' = 'inline-block'
    'padding' = '0.2rem 0.625rem'
    'border-radius' = '9999px'
    'font-family' = "'Poppins', sans-serif"
    'font-size' = '0.6875rem'
    'font-weight' = '600'
    'text-transform' = 'uppercase'
    'letter-spacing' = '0.03em'
    'margin-left' = '0.75rem'
    'vertical-align' = 'middle'
})
Add-CssBlank

Add-CssRule '.config-badge.config-primary' ([ordered]@{
    'background' = 'rgba(33, 150, 243, 0.12)'
    'color' = '#1976d2'
})
Add-CssBlank

Add-CssRule '.config-badge.config-baseline' ([ordered]@{
    'background' = 'rgba(255, 193, 7, 0.15)'
    'color' = '#f57f17'
})
Add-CssBlank

Add-CssComment '---- Prompt ----'
Add-CssRule '.prompt-text' ([ordered]@{
    'white-space' = 'pre-wrap'
    'font-size' = '0.9375rem'
    'line-height' = '1.6'
})
Add-CssBlank

Add-CssComment '---- Outputs ----'
Add-CssRule '.output-file' ([ordered]@{
    'border' = '1px solid var(--border)'
    'border-radius' = 'var(--radius)'
    'overflow' = 'hidden'
})
Add-CssBlank

Add-CssRule '.output-file + .output-file' ([ordered]@{
    'margin-top' = '1rem'
})
Add-CssBlank

Add-CssRule '.output-file-header' ([ordered]@{
    'padding' = '0.5rem 0.75rem'
    'font-size' = '0.8rem'
    'font-weight' = '600'
    'color' = 'var(--text-muted)'
    'background' = 'var(--bg)'
    'border-bottom' = '1px solid var(--border)'
    'font-family' = "'SF Mono', SFMono-Regular, Consolas, 'Liberation Mono', Menlo, monospace"
    'display' = 'flex'
    'justify-content' = 'space-between'
    'align-items' = 'center'
})
Add-CssBlank

Add-CssRule '.output-file-header .dl-btn' ([ordered]@{
    'font-size' = '0.7rem'
    'color' = 'var(--accent)'
    'text-decoration' = 'none'
    'cursor' = 'pointer'
    'font-family' = "-apple-system, BlinkMacSystemFont, 'Segoe UI', sans-serif"
    'font-weight' = '500'
    'opacity' = '0.8'
})
Add-CssBlank

Add-CssRule '.output-file-header .dl-btn:hover' ([ordered]@{
    'opacity' = '1'
    'text-decoration' = 'underline'
})
Add-CssBlank

Add-CssRule '.output-file-content' ([ordered]@{
    'padding' = '0.75rem'
    'overflow-x' = 'auto'
})
Add-CssBlank

Add-CssRule '.output-file-content pre' ([ordered]@{
    'font-size' = '0.8125rem'
    'line-height' = '1.5'
    'white-space' = 'pre-wrap'
    'word-break' = 'break-word'
    'font-family' = "'SF Mono', SFMono-Regular, Consolas, 'Liberation Mono', Menlo, monospace"
})
Add-CssBlank

Add-CssRule '.output-file-content img' ([ordered]@{
    'max-width' = '100%'
    'height' = 'auto'
    'border-radius' = '4px'
})
Add-CssBlank

Add-CssRule '.output-file-content iframe' ([ordered]@{
    'width' = '100%'
    'height' = '600px'
    'border' = 'none'
})
Add-CssBlank

Add-CssRule '.output-file-content table' ([ordered]@{
    'border-collapse' = 'collapse'
    'font-size' = '0.8125rem'
    'width' = '100%'
})
Add-CssBlank

Add-CssRule '.output-file-content table td,
.output-file-content table th' ([ordered]@{
    'border' = '1px solid var(--border)'
    'padding' = '0.375rem 0.5rem'
    'text-align' = 'left'
})
Add-CssBlank

Add-CssRule '.output-file-content table th' ([ordered]@{
    'background' = 'var(--bg)'
    'font-weight' = '600'
})
Add-CssBlank

Add-CssRule '.output-file-content .download-link' ([ordered]@{
    'display' = 'inline-flex'
    'align-items' = 'center'
    'gap' = '0.5rem'
    'padding' = '0.5rem 1rem'
    'background' = 'var(--bg)'
    'border' = '1px solid var(--border)'
    'border-radius' = '4px'
    'color' = 'var(--accent)'
    'text-decoration' = 'none'
    'font-size' = '0.875rem'
    'cursor' = 'pointer'
})
Add-CssBlank

Add-CssRule '.output-file-content .download-link:hover' ([ordered]@{
    'background' = 'var(--border)'
})
Add-CssBlank

Add-CssRule '.empty-state' ([ordered]@{
    'color' = 'var(--text-muted)'
    'font-style' = 'italic'
    'padding' = '2rem'
    'text-align' = 'center'
})
Add-CssBlank

Add-CssComment '---- Feedback ----'
Add-CssRule '.prev-feedback' ([ordered]@{
    'background' = 'var(--bg)'
    'border' = '1px solid var(--border)'
    'border-radius' = '4px'
    'padding' = '0.625rem 0.75rem'
    'margin-top' = '0.75rem'
    'font-size' = '0.8125rem'
    'color' = 'var(--text-muted)'
    'line-height' = '1.5'
})
Add-CssBlank

Add-CssRule '.prev-feedback-label' ([ordered]@{
    'font-size' = '0.7rem'
    'font-weight' = '600'
    'text-transform' = 'uppercase'
    'letter-spacing' = '0.04em'
    'margin-bottom' = '0.25rem'
    'color' = 'var(--text-muted)'
})
Add-CssBlank

Add-CssRule '.feedback-textarea' ([ordered]@{
    'width' = '100%'
    'min-height' = '100px'
    'padding' = '0.75rem'
    'border' = '1px solid var(--border)'
    'border-radius' = '4px'
    'font-family' = 'inherit'
    'font-size' = '0.9375rem'
    'line-height' = '1.5'
    'resize' = 'vertical'
    'color' = 'var(--text)'
})
Add-CssBlank

Add-CssRule '.feedback-textarea:focus' ([ordered]@{
    'outline' = 'none'
    'border-color' = 'var(--accent)'
    'box-shadow' = '0 0 0 3px rgba(37, 99, 235, 0.1)'
})
Add-CssBlank

Add-CssRule '.feedback-status' ([ordered]@{
    'font-size' = '0.75rem'
    'color' = 'var(--text-muted)'
    'margin-top' = '0.5rem'
    'min-height' = '1.1em'
})
Add-CssBlank

Add-CssComment '---- Grades (collapsible) ----'
Add-CssRule '.grades-toggle' ([ordered]@{
    'display' = 'flex'
    'align-items' = 'center'
    'cursor' = 'pointer'
    'user-select' = 'none'
})
Add-CssBlank

Add-CssRule '.grades-toggle:hover' ([ordered]@{
    'color' = 'var(--accent)'
})
Add-CssBlank

Add-CssRule '.grades-toggle .arrow' ([ordered]@{
    'margin-right' = '0.5rem'
    'transition' = 'transform 0.15s'
    'font-size' = '0.75rem'
})
Add-CssBlank

Add-CssRule '.grades-toggle .arrow.open' ([ordered]@{
    'transform' = 'rotate(90deg)'
})
Add-CssBlank

Add-CssRule '.grades-content' ([ordered]@{
    'display' = 'none'
    'margin-top' = '0.75rem'
})
Add-CssBlank

Add-CssRule '.grades-content.open' ([ordered]@{
    'display' = 'block'
})
Add-CssBlank

Add-CssRule '.grades-summary' ([ordered]@{
    'font-size' = '0.875rem'
    'margin-bottom' = '0.75rem'
    'display' = 'flex'
    'align-items' = 'center'
    'gap' = '0.5rem'
})
Add-CssBlank

Add-CssRule '.grade-badge' ([ordered]@{
    'display' = 'inline-block'
    'padding' = '0.125rem 0.5rem'
    'border-radius' = '9999px'
    'font-size' = '0.75rem'
    'font-weight' = '600'
})
Add-CssBlank

Add-CssRule '.grade-pass' ([ordered]@{
    'background' = 'var(--green-bg)'
    'color' = 'var(--green)'
})
Add-CssBlank

Add-CssRule '.grade-fail' ([ordered]@{
    'background' = 'var(--red-bg)'
    'color' = 'var(--red)'
})
Add-CssBlank

Add-CssRule '.assertion-list' ([ordered]@{
    'list-style' = 'none'
})
Add-CssBlank

Add-CssRule '.assertion-item' ([ordered]@{
    'padding' = '0.625rem 0'
    'border-bottom' = '1px solid var(--border)'
    'font-size' = '0.8125rem'
})
Add-CssBlank

Add-CssRule '.assertion-item:last-child' ([ordered]@{
    'border-bottom' = 'none'
})
Add-CssBlank

Add-CssRule '.assertion-status' ([ordered]@{
    'font-weight' = '600'
    'margin-right' = '0.5rem'
})
Add-CssBlank

Add-CssRule '.assertion-status.pass' ([ordered]@{
    'color' = 'var(--green)'
})
Add-CssBlank

Add-CssRule '.assertion-status.fail' ([ordered]@{
    'color' = 'var(--red)'
})
Add-CssBlank

Add-CssRule '.assertion-evidence' ([ordered]@{
    'color' = 'var(--text-muted)'
    'font-size' = '0.75rem'
    'margin-top' = '0.25rem'
    'padding-left' = '1.5rem'
})
Add-CssBlank

Add-CssComment '---- View tabs ----'
Add-CssRule '.view-tabs' ([ordered]@{
    'display' = 'flex'
    'gap' = '0'
    'padding' = '0 2rem'
    'background' = 'var(--bg)'
    'border-bottom' = '1px solid var(--border)'
    'flex-shrink' = '0'
})
Add-CssBlank

Add-CssRule '.view-tab' ([ordered]@{
    'font-family' = "'Poppins', sans-serif"
    'padding' = '0.625rem 1.25rem'
    'font-size' = '0.8125rem'
    'font-weight' = '500'
    'cursor' = 'pointer'
    'border' = 'none'
    'background' = 'none'
    'color' = 'var(--text-muted)'
    'border-bottom' = '2px solid transparent'
    'transition' = 'all 0.15s'
})
Add-CssBlank

Add-CssRule '.view-tab:hover' ([ordered]@{
    'color' = 'var(--text)'
})
Add-CssBlank

Add-CssRule '.view-tab.active' ([ordered]@{
    'color' = 'var(--accent)'
    'border-bottom-color' = 'var(--accent)'
})
Add-CssBlank

Add-CssRule '.view-panel' ([ordered]@{
    'display' = 'none'
})
Add-CssBlank

Add-CssRule '.view-panel.active' ([ordered]@{
    'display' = 'flex'
    'flex-direction' = 'column'
    'flex' = '1'
    'overflow' = 'hidden'
})
Add-CssBlank

Add-CssComment '---- Benchmark view ----'
Add-CssRule '.benchmark-view' ([ordered]@{
    'padding' = '1.5rem 2rem'
    'overflow-y' = 'auto'
    'flex' = '1'
})
Add-CssBlank

Add-CssRule '.benchmark-table' ([ordered]@{
    'border-collapse' = 'collapse'
    'background' = 'var(--surface)'
    'border' = '1px solid var(--border)'
    'border-radius' = 'var(--radius)'
    'font-size' = '0.8125rem'
    'width' = '100%'
    'margin-bottom' = '1.5rem'
})
Add-CssBlank

Add-CssRule '.benchmark-table th,
.benchmark-table td' ([ordered]@{
    'padding' = '0.625rem 0.75rem'
    'text-align' = 'left'
    'border' = '1px solid var(--border)'
})
Add-CssBlank

Add-CssRule '.benchmark-table th' ([ordered]@{
    'font-family' = "'Poppins', sans-serif"
    'background' = 'var(--header-bg)'
    'color' = 'var(--header-text)'
    'font-weight' = '500'
    'font-size' = '0.75rem'
    'text-transform' = 'uppercase'
    'letter-spacing' = '0.04em'
})
Add-CssBlank

Add-CssRule '.benchmark-table tr:hover' ([ordered]@{
    'background' = 'var(--bg)'
})
Add-CssBlank

Add-CssRule '.benchmark-table tr.benchmark-row-with' ([ordered]@{
    'background' = 'rgba(33, 150, 243, 0.06)'
})
Add-CssBlank

Add-CssRule '.benchmark-table tr.benchmark-row-without' ([ordered]@{
    'background' = 'rgba(255, 193, 7, 0.06)'
})
Add-CssBlank

Add-CssRule '.benchmark-table tr.benchmark-row-with:hover' ([ordered]@{
    'background' = 'rgba(33, 150, 243, 0.12)'
})
Add-CssBlank

Add-CssRule '.benchmark-table tr.benchmark-row-without:hover' ([ordered]@{
    'background' = 'rgba(255, 193, 7, 0.12)'
})
Add-CssBlank

Add-CssRule '.benchmark-table tr.benchmark-row-avg' ([ordered]@{
    'font-weight' = '600'
    'border-top' = '2px solid var(--border)'
})
Add-CssBlank

Add-CssRule '.benchmark-table tr.benchmark-row-avg.benchmark-row-with' ([ordered]@{
    'background' = 'rgba(33, 150, 243, 0.12)'
})
Add-CssBlank

Add-CssRule '.benchmark-table tr.benchmark-row-avg.benchmark-row-without' ([ordered]@{
    'background' = 'rgba(255, 193, 7, 0.12)'
})
Add-CssBlank

Add-CssRule '.benchmark-delta-positive' ([ordered]@{
    'color' = 'var(--green)'
    'font-weight' = '600'
})
Add-CssBlank

Add-CssRule '.benchmark-delta-negative' ([ordered]@{
    'color' = 'var(--red)'
    'font-weight' = '600'
})
Add-CssBlank

Add-CssRule '.benchmark-notes' ([ordered]@{
    'background' = 'var(--surface)'
    'border' = '1px solid var(--border)'
    'border-radius' = 'var(--radius)'
    'padding' = '1rem'
})
Add-CssBlank

Add-CssRule '.benchmark-notes h3' ([ordered]@{
    'font-family' = "'Poppins', sans-serif"
    'font-size' = '0.875rem'
    'margin-bottom' = '0.75rem'
})
Add-CssBlank

Add-CssRule '.benchmark-notes ul' ([ordered]@{
    'list-style' = 'disc'
    'padding-left' = '1.25rem'
})
Add-CssBlank

Add-CssRule '.benchmark-notes li' ([ordered]@{
    'font-size' = '0.8125rem'
    'line-height' = '1.6'
    'margin-bottom' = '0.375rem'
})
Add-CssBlank

Add-CssRule '.benchmark-empty' ([ordered]@{
    'color' = 'var(--text-muted)'
    'font-style' = 'italic'
    'text-align' = 'center'
    'padding' = '3rem'
})
Add-CssBlank

Add-CssComment '---- Navigation ----'
Add-CssRule '.nav' ([ordered]@{
    'display' = 'flex'
    'justify-content' = 'space-between'
    'align-items' = 'center'
    'padding' = '1rem 2rem'
    'border-top' = '1px solid var(--border)'
    'background' = 'var(--surface)'
    'flex-shrink' = '0'
})
Add-CssBlank

Add-CssRule '.nav-btn' ([ordered]@{
    'font-family' = "'Poppins', sans-serif"
    'padding' = '0.5rem 1.25rem'
    'border' = '1px solid var(--border)'
    'border-radius' = 'var(--radius)'
    'background' = 'var(--surface)'
    'cursor' = 'pointer'
    'font-size' = '0.875rem'
    'font-weight' = '500'
    'color' = 'var(--text)'
    'transition' = 'all 0.15s'
})
Add-CssBlank

Add-CssRule '.nav-btn:hover:not(:disabled)' ([ordered]@{
    'background' = 'var(--bg)'
    'border-color' = 'var(--text-muted)'
})
Add-CssBlank

Add-CssRule '.nav-btn:disabled' ([ordered]@{
    'opacity' = '0.4'
    'cursor' = 'not-allowed'
})
Add-CssBlank

Add-CssRule '.done-btn' ([ordered]@{
    'font-family' = "'Poppins', sans-serif"
    'padding' = '0.5rem 1.5rem'
    'border' = '1px solid var(--border)'
    'border-radius' = 'var(--radius)'
    'background' = 'var(--surface)'
    'color' = 'var(--text)'
    'cursor' = 'pointer'
    'font-size' = '0.875rem'
    'font-weight' = '500'
    'transition' = 'all 0.15s'
})
Add-CssBlank

Add-CssRule '.done-btn:hover' ([ordered]@{
    'background' = 'var(--bg)'
    'border-color' = 'var(--text-muted)'
})
Add-CssBlank

Add-CssRule '.done-btn.ready' ([ordered]@{
    'border' = 'none'
    'background' = 'var(--accent)'
    'color' = 'white'
    'font-weight' = '600'
})
Add-CssBlank

Add-CssRule '.done-btn.ready:hover' ([ordered]@{
    'background' = 'var(--accent-hover)'
})
Add-CssBlank

Add-CssComment '---- Done overlay ----'
Add-CssRule '.done-overlay' ([ordered]@{
    'display' = 'none'
    'position' = 'fixed'
    'inset' = '0'
    'background' = 'rgba(0, 0, 0, 0.5)'
    'z-index' = '100'
    'justify-content' = 'center'
    'align-items' = 'center'
})
Add-CssBlank

Add-CssRule '.done-overlay.visible' ([ordered]@{
    'display' = 'flex'
})
Add-CssBlank

Add-CssRule '.done-card' ([ordered]@{
    'background' = 'var(--surface)'
    'border-radius' = '12px'
    'padding' = '2rem 3rem'
    'text-align' = 'center'
    'box-shadow' = '0 20px 60px rgba(0, 0, 0, 0.3)'
    'max-width' = '500px'
})
Add-CssBlank

Add-CssRule '.done-card h2' ([ordered]@{
    'font-size' = '1.5rem'
    'margin-bottom' = '0.5rem'
})
Add-CssBlank

Add-CssRule '.done-card p' ([ordered]@{
    'color' = 'var(--text-muted)'
    'margin-bottom' = '1.5rem'
    'line-height' = '1.5'
})
Add-CssBlank

Add-CssRule '.done-card .btn-row' ([ordered]@{
    'display' = 'flex'
    'gap' = '0.5rem'
    'justify-content' = 'center'
})
Add-CssBlank

Add-CssRule '.done-card button' ([ordered]@{
    'padding' = '0.5rem 1.25rem'
    'border' = '1px solid var(--border)'
    'border-radius' = 'var(--radius)'
    'background' = 'var(--surface)'
    'cursor' = 'pointer'
    'font-size' = '0.875rem'
})
Add-CssBlank

Add-CssRule '.done-card button:hover' ([ordered]@{
    'background' = 'var(--bg)'
})
Add-CssBlank

Add-CssComment '---- Toast ----'
Add-CssRule '.toast' ([ordered]@{
    'position' = 'fixed'
    'bottom' = '5rem'
    'left' = '50%'
    'transform' = 'translateX(-50%)'
    'background' = 'var(--header-bg)'
    'color' = 'var(--header-text)'
    'padding' = '0.625rem 1.25rem'
    'border-radius' = 'var(--radius)'
    'font-size' = '0.875rem'
    'opacity' = '0'
    'transition' = 'opacity 0.3s'
    'pointer-events' = 'none'
    'z-index' = '200'
})
Add-CssBlank

Add-CssRule '.toast.visible' ([ordered]@{
    'opacity' = '1'
})

$css = ($script:CssLines -join "`n") + "`n"
Set-Content -LiteralPath $OutputPath -Value $css -Encoding utf8NoBOM
