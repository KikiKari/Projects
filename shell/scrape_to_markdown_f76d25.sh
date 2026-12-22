#!/usr/bin/env bash
# abstraction-provenance: {"artifact_sha256": "794e3bb979aee8fcc343decf19d1929dcdaabed341ce18e38ee06f46971abc83", "source_sha256": "f76d25200d74ebc530580d7a7afb24c88ee8981f06c4d1734500f4cc830c4fe9", "target_language": "shell"}
# scrape_to_markdown.py — portiert nach shell
# Quelle: python, OpenClaw@gateway1:skills/web-markdown-scraper/scripts/scrape_to_markdown.py
# auch in: OpenClaw@gateway2:skills/web-markdown-scraper/scripts/scrape_to_markdown.py
# Erzeugt: 2026-12-22 durch ABSTRACTIONS_MANAGER.py

set -euo pipefail

# scrape_to_markdown.sh - Port of scrape_to_markdown.py to Bash 5
# Dependencies: curl, jq, pandoc (or html2text python), pup (optional), chromium (for --js)

to_str() {
    local value="$1"
    if [[ -z "$value" ]]; then
        echo ""
    elif [[ "$value" == *$'\0'* ]]; then
        printf '%s' "$value" | tr -d '\0'
    else
        printf '%s' "$value"
    fi
}

slugify() {
    local text="$1"
    local max_len="${2:-80}"
    text=$(printf '%s' "$text" | sed -E 's/[^[:alnum:]_ -]//g' | sed -E 's/^[[:space:]]+|[[:space:]]+$//g' | tr '[:upper:]' '[:lower:]')
    text=$(printf '%s' "$text" | sed -E 's/[[:space:]-]+/-/g')
    text="${text:0:max_len}"
    text="${text%-}"
    [[ -z "$text" ]] && text="page"
    printf '%s' "$text"
}

extract_html() {
    local obj="$1"
    if [[ -z "$obj" ]]; then
        echo ""
        return
    fi
    # In bash, we receive HTML as string directly
    printf '%s' "$obj"
}

extract_title() {
    local html="$1"
    local title
    title=$(printf '%s' "$html" | grep -ioP '(?<=<title[^>]*>).*?(?=</title>)' | head -1)
    if [[ -z "$title" ]]; then
        echo ""
        return
    fi
    title=$(printf '%s' "$title" | sed -E 's/<[^>]+>/ /g' | sed -E 's/[[:space:]]+/ /g' | sed -E 's/^[[:space:]]+|[[:space:]]+$//g')
    printf '%s' "$title"
}

fetch_page() {
    local url="$1"
    local js="$2"
    local wait_selector="$3"
    local timeout="$4"
    local automatch_domain="$5"
    local html=""
    local backend=""

    if [[ "$js" == "true" ]]; then
        # Try chromium headless for JS rendering
        if command -v chromium >/dev/null 2>&1 || command -v chromium-browser >/dev/null 2>&1 || command -v google-chrome >/dev/null 2>&1 || command -v chrome >/dev/null 2>&1; then
            local chrome_cmd=""
            for cmd in chromium chromium-browser google-chrome chrome; do
                if command -v "$cmd" >/dev/null 2>&1; then
                    chrome_cmd="$cmd"
                    break
                fi
            done
            local args=(--headless --disable-gpu --no-sandbox --dump-dom --virtual-time-budget=10000)
            if [[ -n "$wait_selector" ]]; then
                args+=(--wait-for-selector="$wait_selector")
            fi
            html=$("$chrome_cmd" "${args[@]}" "$url" 2>/dev/null || true)
            backend="chromium.headless.dump_dom"
        else
            # Fallback to curl even for JS (won't execute JS)
            html=$(curl -sS -L --max-time "$timeout" -A "Mozilla/5.0 (compatible; scrape_to_markdown/1.0)" "$url" 2>/dev/null || true)
            backend="curl.fallback"
        fi
    else
        html=$(curl -sS -L --max-time "$timeout" -A "Mozilla/5.0 (compatible; scrape_to_markdown/1.0)" "$url" 2>/dev/null || true)
        backend="curl.get"
    fi

    printf '%s\n%s' "$html" "$backend"
}

pick_main_html() {
    local page="$1"
    local preferred_selector="$2"
    local html=""
    local selector_used=""

    # Try preferred selector first with pup if available
    if command -v pup >/dev/null 2>&1; then
        local selectors=()
        if [[ -n "$preferred_selector" ]]; then
            selectors+=("$preferred_selector")
        fi
        selectors+=("article" "main" "[role='main']" ".post-content" ".entry-content" ".article-content" "body")

        for selector in "${selectors[@]}"; do
            html=$(printf '%s' "$page" | pup "$selector" html 2>/dev/null || true)
            if [[ -n "$html" && ${#html} -ge 120 ]]; then
                selector_used="$selector"
                printf '%s\n%s' "$html" "$selector_used"
                return
            fi
        done
    fi

    # Fallback: return full page
    printf '%s\n' "$page"
}

html_to_markdown() {
    local html="$1"
    local preserve_links="$2"
    local body_width="$3"
    local md=""

    if command -v pandoc >/dev/null 2>&1; then
        local pandoc_args=(-f html -t markdown)
        if [[ "$preserve_links" != "true" ]]; then
            pandoc_args+=(--no-wrap)
        fi
        if [[ "$body_width" -gt 0 ]]; then
            pandoc_args+=(--columns="$body_width")
        fi
        md=$(printf '%s' "$html" | pandoc "${pandoc_args[@]}" 2>/dev/null || true)
    elif command -v python3 >/dev/null 2>&1 && python3 -c "import html2text" 2>/dev/null; then
        md=$(python3 -c "
import html2text, sys
h = html2text.HTML2Text()
h.ignore_links = not $preserve_links
h.ignore_images = True
h.body_width = $body_width
h.ignore_emphasis = False
try:
    h.ignore_tables = False
except:
    pass
html = sys.stdin.read()
md = h.handle(html)
import re
md = re.sub(r'\n{3,}', '\n\n', md).strip()
print(md)
" <<< "$html" 2>/dev/null || true)
    else
        # Very basic fallback: strip tags, keep text
        md=$(printf '%s' "$html" | sed -E 's/<[^>]+>//g' | sed -E 's/[[:space:]]+/ /g' | sed -E 's/^[[:space:]]+|[[:space:]]+$//g')
    fi

    # Normalize excessive newlines
    md=$(printf '%s' "$md" | sed -E ':a;N;$!ba;s/\n{3,}/\n\n/g' | sed -E 's/^[[:space:]]+|[[:space:]]+$//g')
    printf '%s' "$md"
}

load_urls() {
    local url_args=("$@")
    local urls=()
    local url_file=""

    # Parse arguments to find --url-file (simplified: last arg if it's a file)
    # Actually, we'll handle this in main
    printf '%s\n' "${url_args[@]}"
}

validate_url() {
    local url="$1"
    if [[ "$url" =~ ^https?://[^/]+ ]]; then
        return 0
    else
        return 1
    fi
}

main() {
    local urls=()
    local url_file=""
    local selector=""
    local js="false"
    local wait_selector=""
    local preserve_links="false"
    local body_width=0
    local timeout=30
    local output_dir="outputs"
    local automatch_domain=""

    # Parse arguments
    while [[ $# -gt 0 ]]; do
        case $1 in
            --url)
                urls+=("$2")
                shift 2
                ;;
            --url-file)
                url_file="$2"
                shift 2
                ;;
            --selector)
                selector="$2"
                shift 2
                ;;
            --js)
                js="true"
                shift
                ;;
            --wait-selector)
                wait_selector="$2"
                shift 2
                ;;
            --preserve-links)
                preserve_links="true"
                shift
                ;;
            --body-width)
                body_width="$2"
                shift 2
                ;;
            --timeout)
                timeout="$2"
                shift 2
                ;;
            --output-dir)
                output_dir="$2"
                shift 2
                ;;
            --automatch-domain)
                automatch_domain="$2"
                shift 2
                ;;
            *)
                echo "Unknown option: $1" >&2
                exit 1
                ;;
        esac
    done

    # Load URLs from file
    if [[ -n "$url_file" ]]; then
        while IFS= read -r line; do
            line="${line%%#*}"  # Remove comments
            line="${line//[[:space:]]/}"  # Trim whitespace
            if [[ -n "$line" ]]; then
                urls+=("$line")
            fi
        done < "$url_file"
    fi

    # Deduplicate
    local clean_urls=()
    declare -A seen
    for u in "${urls[@]}"; do
        if [[ -z "${seen[$u]:-}" ]]; then
            clean_urls+=("$u")
            seen[$u]=1
        fi
    done
    urls=("${clean_urls[@]}")

    if [[ ${#urls[@]} -eq 0 ]]; then
        jq -n '{ok: false, error: "No URLs provided"}'
        exit 1
    fi

    for u in "${urls[@]}"; do
        if ! validate_url "$u"; then
            jq -n --arg url "$u" '{ok: false, error: "Invalid URL: \($url)"}'
            exit 1
        fi
    done

    mkdir -p "$output_dir"

    local results=()
    local success_count=0
    local failure_count=0

    for url in "${urls[@]}"; do
        local item
        item=$(jq -n \
            --arg url "$url" \
            '{url: $url, ok: false, title: "", status: null, selector_used: null, backend: null, markdown: "", preview: "", output_markdown_file: null, error: null}')

        local html=""
        local backend=""
        local title=""
        local markdown=""
        local selector_used=""
        local status=""
        local md_path=""
        local error=""

        # Fetch page
        local fetch_output
        fetch_output=$(fetch_page "$url" "$js" "$wait_selector" "$timeout" "$automatch_domain")
        html=$(printf '%s' "$fetch_output" | head -n1)
        backend=$(printf '%s' "$fetch_output" | tail -n1)

        if [[ -z "$html" ]]; then
            error="Failed to fetch page"
        else
            # Pick main HTML
            local pick_output
            pick_output=$(pick_main_html "$html" "$selector")
            html=$(printf '%s' "$pick_output" | head -n1)
            selector_used=$(printf '%s' "$pick_output" | tail -n1)

            if [[ -z "$html" ]]; then
                error="No HTML content extracted from page"
            else
                title=$(extract_title "$html")
                if [[ -z "$title" ]]; then
                    title=$(printf '%s' "$url" | sed -E 's|^https?://([^/]+).*|\1|')
                fi

                markdown=$(html_to_markdown "$html" "$preserve_links" "$body_width")

                local filename
                filename=$(slugify "${title}-$(printf '%s' "$url" | sed -E 's|^https?://([^/]+).*|\1|')").md
                md_path="$output_dir/$filename"
                printf '%s' "$markdown" > "$md_path"

                # Try to get status from curl (not available in this simple version)
                status=200  # Assume success if we got HTML

                item=$(jq -n \
                    --arg url "$url" \
                    --arg title "$title" \
                    --argjson status "$status" \
                    --arg selector_used "$selector_used" \
                    --arg backend "$backend" \
                    --arg markdown "$markdown" \
                    --arg preview "${markdown:0:1200}" \
                    --arg output_markdown_file "$md_path" \
                    '{url: $url, ok: true, title: $title, status: $status, selector_used: $selector_used, backend: $backend, markdown: $markdown, preview: $preview, output_markdown_file: $output_markdown_file, error: null}')
                ((success_count++))
            fi
        fi

        if [[ -n "$error" ]]; then
            item=$(jq -n \
                --arg url "$url" \
                --arg error "$error" \
                '{url: $url, ok: false, title: "", status: null, selector_used: null, backend: null, markdown: "", preview: "", output_markdown_file: null, error: $error}')
            ((failure_count++))
        fi

        results+=("$item")
    done

    local ok="false"
    if [[ $success_count -gt 0 ]]; then
        ok="true"
    fi

    local index_path="$output_dir/index.json"
    local results_json
    results_json=$(printf '%s\n' "${results[@]}" | jq -s '.')

    local payload
    payload=$(jq -n \
        --argjson ok "$ok" \
        --argjson count "${#urls[@]}" \
        --argjson success_count "$success_count" \
        --argjson failure_count "$failure_count" \
        --arg output_index_file "$index_path" \
        --argjson results "$results_json" \
        '{ok: $ok, count: $count, success_count: $success_count, failure_count: $failure_count, output_index_file: $output_index_file, results: $results}')

    printf '%s' "$payload" > "$index_path"
    printf '%s' "$payload"
}

main "$@"
