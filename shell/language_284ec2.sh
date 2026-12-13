#!/usr/bin/env bash
# abstraction-provenance: {"artifact_sha256": "07e4f0ce07aa41129b82f6213f3174219591c26582d41aee7677ef1dfa0d3e45", "source_sha256": "284ec2c382680f4605fc6954ec4962a60c68e2698a3daa2fc72ac627fbe3a14b", "target_language": "shell"}
# language.css — portiert nach shell
# Quelle: css, Projects@abstractions:css/language.css
# Erzeugt: 2026-12-13 durch ABSTRACTIONS_MANAGER.py

set -euo pipefail

# Erzeugt das Stylesheet language.css strukturell und schreibt es in eine Datei.
# Aufruf: language.sh <zieldatei>

if [ "$#" -ne 1 ]; then
    printf 'Aufruf: %s <zieldatei>\n' "${0##*/}" >&2
    exit 1
fi

ziel=$1

declare -a zeilen=()
indent=""

# Kommentarzeile an den Puffer anhaengen
kommentar() {
    zeilen+=("${indent}/* $* */")
}

# Leerzeile (innerhalb eines Blocks mit Einrueckung)
leerzeile() {
    zeilen+=("${indent}")
}

# Regel erzeugen: Selektor (darf Zeilenumbrueche enthalten), dann Deklarationen
regel() {
    local selektor=$1
    shift
    local eingerueckt=${selektor//$'\n'/$'\n'$indent}
    zeilen+=("${indent}${eingerueckt} {")
    local deklaration
    for deklaration in "$@"; do
        zeilen+=("${indent}    ${deklaration};")
    done
    zeilen+=("${indent}}")
}

# Medienblock oeffnen / schliessen
medien_start() {
    zeilen+=("@media $1 {")
    indent="    "
}

medien_ende() {
    indent=""
    zeilen+=("}")
}

# --- Kopfbereich / Herkunftsnachweis -----------------------------------------
kommentar 'abstraction-provenance: {"artifact_sha256": "b0a58ce2ef77f0cb611635f6e0b3487157c5206699dab86314850b15197ec634", "source_sha256": "0f3530ed5a95fa71241e65119ede0362d09d6dbde8fbabfc84d844298613edb6", "target_language": "css"}'
kommentar 'language.html — portiert nach css'
kommentar 'Quelle: html, OpenClaw@gateway1:skills/scripting-utils/references/raku/language.html'
kommentar 'auch in: OpenClaw@gateway2:skills/scripting-utils/references/raku/language.html'
kommentar 'Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py'
leerzeile

# --- Grundstile aus dem HTML-Dokument ----------------------------------------
kommentar 'Base styles from HTML document'
regel 'html' \
    'scroll-padding-top: 60px'
leerzeile
regel 'body' \
    'font-family: Arial, sans-serif' \
    'margin: 0' \
    'padding: 0' \
    'background-color: #fff' \
    'color: #333'
leerzeile

# --- Navigation ---------------------------------------------------------------
kommentar 'Navigation styles'
regel '.navbar' \
    'position: fixed' \
    'top: 0' \
    'width: 100%' \
    'background-color: #333' \
    'z-index: 1000' \
    'display: flex' \
    'flex-wrap: wrap' \
    'align-items: center' \
    'justify-content: space-between'
leerzeile
regel '.navbar-item' \
    'padding: 0.5rem 1rem'
leerzeile
regel '.navbar-logo' \
    'display: flex' \
    'align-items: center'
leerzeile
regel '.navbar-logo img' \
    'height: 38px' \
    'width: 52.83px'
leerzeile
regel '.navbar-logo-tm' \
    'font-size: 0.8rem' \
    'margin-left: 0.5rem' \
    'color: #fff'
leerzeile
regel '.navbar-menu' \
    'display: flex' \
    'flex-grow: 1' \
    'justify-content: space-between'
leerzeile
regel '.navbar-start, .navbar-end' \
    'display: flex' \
    'align-items: center'
leerzeile
regel '.navbar-dropdown' \
    'background-color: #333' \
    'border-radius: 4px' \
    'display: none' \
    'min-width: 160px' \
    'position: absolute' \
    'z-index: 1'
leerzeile
regel '.navbar-dropdown.is-right' \
    'right: 0'
leerzeile
regel '.navbar-dropdown.is-rounded' \
    'border-radius: 4px'
leerzeile
regel $'.navbar-link:hover + .navbar-dropdown,\n.navbar-dropdown:hover' \
    'display: block'
leerzeile
regel '.navbar-divider' \
    'background-color: #666' \
    'border: none' \
    'height: 1px' \
    'margin: 0.5rem 0'
leerzeile
regel '.navbar-item.has-dropdown' \
    'position: relative'
leerzeile
regel '.navbar-item.has-dropdown:hover .navbar-dropdown' \
    'display: block'
leerzeile
regel '.field.has-addons' \
    'display: flex'
leerzeile
regel '.control' \
    'position: relative'
leerzeile
regel '.input' \
    'padding: 0.5rem' \
    'border: 1px solid #ccc' \
    'border-radius: 4px'
leerzeile
regel '.button' \
    'padding: 0.5rem 1rem' \
    'background-color: #007bff' \
    'color: white' \
    'border: none' \
    'border-radius: 4px' \
    'cursor: pointer'
leerzeile
regel '.button:hover' \
    'background-color: #0056b3'
leerzeile

# --- Modaldialog --------------------------------------------------------------
kommentar 'Modal styles'
regel '.modal' \
    'display: none' \
    'position: fixed' \
    'z-index: 1001' \
    'left: 0' \
    'top: 0' \
    'width: 100%' \
    'height: 100%' \
    'overflow: auto' \
    'background-color: rgba(0,0,0,0.4)'
leerzeile
regel '.modal-background' \
    'position: fixed' \
    'top: 0' \
    'left: 0' \
    'width: 100%' \
    'height: 100%' \
    'background-color: rgba(0,0,0,0.4)'
leerzeile
regel '.modal-content' \
    'background-color: #fefefe' \
    'margin: 15% auto' \
    'padding: 20px' \
    'border: 1px solid #888' \
    'width: 80%' \
    'max-width: 600px' \
    'border-radius: 4px'
leerzeile
regel '.modal-close' \
    'color: #aaa' \
    'float: right' \
    'font-size: 28px' \
    'font-weight: bold' \
    'cursor: pointer'
leerzeile
regel $'.modal-close:hover,\n.modal-close:focus' \
    'color: black'
leerzeile

# --- Layout -------------------------------------------------------------------
kommentar 'Layout styles'
regel '.tile' \
    'display: flex' \
    'flex-wrap: wrap'
leerzeile
regel '.tile.is-ancestor' \
    'margin: 0 -0.75rem'
leerzeile
regel '.tile.is-parent' \
    'padding: 0.75rem'
leerzeile
regel '.tile.is-2' \
    'flex: none' \
    'width: 16.66667%'
leerzeile
regel '.tile.is-hidden' \
    'display: none'
leerzeile
regel '.section' \
    'padding: 3rem 0'
leerzeile
regel '.container' \
    'max-width: 1200px' \
    'margin: 0 auto' \
    'padding: 0 1rem'
leerzeile
regel '.columns' \
    'display: flex' \
    'flex-wrap: wrap'
leerzeile
regel '.one-col' \
    'width: 100%'
leerzeile

# --- Inhalt -------------------------------------------------------------------
kommentar 'Content styles'
regel '.page-header' \
    'text-align: center' \
    'padding: 2rem 0'
leerzeile
regel '.page-title' \
    'font-size: 2.5rem' \
    'font-weight: bold' \
    'margin-bottom: 1rem'
leerzeile
regel '.page-subtitle' \
    'font-size: 1.2rem' \
    'color: #666'
leerzeile
regel '.camelia' \
    'display: block' \
    'margin: 2rem auto' \
    'max-width: 300px' \
    'height: auto'
leerzeile
regel '.raku-h2' \
    'font-size: 2rem' \
    'margin: 2rem 0 1rem 0' \
    'color: #333'
leerzeile
regel '.raku-anchor' \
    'text-decoration: none' \
    'color: #007bff' \
    'margin-left: 0.5rem'
leerzeile
regel '.raku-anchor:hover' \
    'text-decoration: underline'
leerzeile

# --- Fusszeile ----------------------------------------------------------------
kommentar 'Footer styles'
regel '.footer' \
    'background-color: #f8f9fa' \
    'padding: 2rem 0' \
    'border-top: 1px solid #dee2e6'
leerzeile
regel '.level' \
    'display: flex' \
    'justify-content: space-between' \
    'align-items: center'
leerzeile
regel '.level-left, .level-right' \
    'display: flex' \
    'align-items: center'
leerzeile
regel '.level-item' \
    'margin: 0 1rem'
leerzeile

# --- Umschalter ---------------------------------------------------------------
kommentar 'Toggle switches'
regel '.chyronToggle, .centreToggle' \
    'display: inline-block' \
    'position: relative' \
    'width: var(--switch-width, 8em)' \
    'height: 2em' \
    'background-color: #ddd' \
    'border-radius: 1em' \
    'cursor: pointer'
leerzeile
regel '.chyronToggle input, .centreToggle input' \
    'opacity: 0' \
    'width: 0' \
    'height: 0'
leerzeile
regel '.chyronToggle .text, .centreToggle .text' \
    'position: absolute' \
    'top: 50%' \
    'left: 50%' \
    'transform: translate(-50%, -50%)' \
    'font-size: 0.8rem' \
    'font-weight: bold' \
    'color: #333'
leerzeile
regel $'.chyronToggle .on, .chyronToggle .off,\n.centreToggle .on, .centreToggle .off' \
    'position: absolute' \
    'top: 50%' \
    'transform: translateY(-50%)' \
    'font-size: 0.7rem' \
    'color: #666'
leerzeile
regel '.chyronToggle .on, .centreToggle .on' \
    'left: 0.5em'
leerzeile
regel '.chyronToggle .off, .centreToggle .off' \
    'right: 0.5em'
leerzeile

# --- Suche --------------------------------------------------------------------
kommentar 'Search styles'
regel '.autoComplete_options' \
    'position: relative'
leerzeile
regel '.ss-selected' \
    'font-weight: bold' \
    'color: #007bff'
leerzeile
regel '.options-search-controls' \
    'display: flex' \
    'flex-direction: column' \
    'gap: 1rem'
leerzeile

# --- Bearbeiten-Schaltflaeche -------------------------------------------------
kommentar 'Edit button'
regel '.page-edit' \
    'position: absolute' \
    'top: 1rem' \
    'right: 1rem' \
    'z-index: 100'
leerzeile
regel '.page-edit-button' \
    'background-color: #007bff' \
    'color: white' \
    'border: none' \
    'border-radius: 4px' \
    'padding: 0.5rem' \
    'cursor: pointer' \
    'text-decoration: none' \
    'display: inline-block'
leerzeile
regel '.page-edit-button:hover' \
    'background-color: #0056b3'
leerzeile
regel '.icon' \
    'display: inline-block'
leerzeile

# --- Responsive Anpassungen ---------------------------------------------------
kommentar 'Responsive adjustments'
medien_start 'screen and (max-width: 768px)'
regel '.navbar-menu' \
    'flex-direction: column'
leerzeile
regel '.navbar-start, .navbar-end' \
    'flex-direction: column' \
    'align-items: flex-start'
leerzeile
regel '.tile.is-2' \
    'width: 100%'
medien_ende

printf '%s\n' "${zeilen[@]}" > "$ziel"
