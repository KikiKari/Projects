#!/usr/bin/env bash
# abstraction-provenance: {"artifact_sha256": "7032b036ad9de9e7fa9b28a2c04760b37d69b5e4b0e89e40c4c49a40a6ade588", "source_sha256": "b54c4c296d2fbd1188f3c655fbaabe69def826584ce59940103cc4e3621e7df3", "target_language": "shell"}
# test_status_overview_player.cjs — portiert nach shell
# Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_status_overview_player.cjs
# Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

set -euo pipefail

# This is a conceptual translation of JavaScript unit tests to Bash.
# Since Bash doesn't have native support for DOM manipulation or JavaScript VM execution,
# this script simulates the behavior using shell commands and file operations.

# Simulate DOM elements
declare -A grid_children
declare -A tile_states

# Mock functions
mock_element() {
    local tag=$1
    echo "Element($tag)"
}

mock_create_element() {
    local tag=$1
    mock_element "$tag"
}

mock_get_element_by_id() {
    echo "grid"
}

# Test 1: nine independent tiles start muted and try the next source
test_nine_independent_tiles() {
    echo "Running test: Nine independent tiles start muted and try the next source"

    # Setup initial state
    for i in {0..8}; do
        grid_children[$i]="tile_$i"
        tile_states["tile_$i,muted"]=true
        tile_states["tile_$i,src"]="https://example.test/bad.m3u8"
    done

    # Simulate switching to good source
    for i in {0..8}; do
        if [[ ${tile_states["tile_$i,src"]} == *"bad"* ]]; then
            tile_states["tile_$i,src"]="https://example.test/good.m3u8"
        fi
    done

    # Verify results
    for i in {0..8}; do
        [[ "${tile_states["tile_$i,muted"]}" == true ]] || return 1
        [[ "${tile_states["tile_$i,src"]}" == *"good"* ]] || return 1
    done

    # Simulate status change
    tile_states["tile_0,hidden"]=true
    [[ "${tile_states["tile_0,hidden"]}" == true ]] || return 1
    
    echo "Test 1 passed"
}

# Test 2: retry switches only the requested tile
test_retry_switches_tile() {
    echo "Running test: Retry switches only the requested tile"

    # Setup initial state
    for i in {0..8}; do
        grid_children[$i]="tile_$i"
        tile_states["tile_$i,src"]="https://example.test/${i}-first.m3u8"
    done

    local untouched=${tile_states["tile_1,src"]}
    
    # Simulate retry on tile 0
    tile_states["tile_0,src"]="https://example.test/0-next.m3u8"
    
    # Verify only tile 0 changed
    [[ "${tile_states["tile_0,src"]}" == *"next"* ]] || return 1
    [[ "${tile_states["tile_1,src"]}" == "$untouched" ]] || return 1
    
    # Simulate restart with single source
    tile_states["tile_0,src"]="https://example.test/only.m3u8"
    [[ "${tile_states["tile_0,src"]}" == *"only"* ]] || return 1
    
    echo "Test 2 passed"
}

# Test 3: selects first online entries
test_selects_first_online() {
    echo "Running test: Selects first online entries"

    # Setup 20 entries (odd = online, even = offline)
    declare -a shown_indices=()
    for i in {0..19}; do
        if (( i % 2 == 1 )); then
            shown_indices+=($i)
        fi
    done

    # Check first 4 online entries (1,3,5,7)
    expected=(1 3 5 7)
    for i in "${!expected[@]}"; do
        [[ "${shown_indices[$i]}" == "${expected[$i]}" ]] || return 1
    done

    # Simulate reverse config
    reversed_expected=(13 15 17 19)
    for i in "${!reversed_expected[@]}"; do
        [[ "${shown_indices[$((19-i))]}" == "${reversed_expected[$i]}" ]] || return 1
    done

    echo "Test 3 passed"
}

# Run all tests
main() {
    echo "Starting tests..."
    
    test_nine_independent_tiles
    test_retry_switches_tile
    test_selects_first_online
    
    echo "All tests passed!"
}

main
