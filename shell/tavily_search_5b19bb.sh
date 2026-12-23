#!/usr/bin/env bash
# abstraction-provenance: {"artifact_sha256": "9a1f36301de343ac6d753715552a0213b52bac16dccf81b19c2d4efb4ebb49a5", "source_sha256": "5b19bba778485b72894d3e7b04adf4782d842ad89c9cb89bd33639183c7b6075", "target_language": "shell"}
# tavily_search.py — portiert nach shell
# Quelle: python, OpenClaw@gateway1:skills/tavily/scripts/tavily_search.py
# auch in: OpenClaw@gateway2:skills/tavily/scripts/tavily_search.py
# Erzeugt: 2026-12-23 durch ABSTRACTIONS_MANAGER.py

set -euo pipefail

usage() {
    cat <<'EOF'
usage: tavily_search.sh [-h] [--api-key API_KEY] [--depth {basic,advanced}]
                        [--topic {general,news}] [--max-results MAX_RESULTS]
                        [--no-answer] [--raw-content] [--images]
                        [--include-domains DOMAIN [DOMAIN ...]]
                        [--exclude-domains DOMAIN [DOMAIN ...]] [--json]
                        query

Tavily AI Search - Optimized search for LLMs

positional arguments:
  query                 Search query

options:
  -h, --help            show this help message and exit
  --api-key API_KEY     Tavily API key (or set TAVILY_API_KEY env var)
  --depth {basic,advanced}
                        Search depth: 'basic' (fast) or 'advanced'
                        (comprehensive)
  --topic {general,news}
                        Search topic: 'general' or 'news' (current events)
  --max-results MAX_RESULTS
                        Maximum number of results (1-10)
  --no-answer           Exclude AI-generated answer summary
  --raw-content         Include raw HTML content of sources
  --images              Include relevant images in results
  --include-domains DOMAIN [DOMAIN ...]
                        List of domains to specifically include
  --exclude-domains DOMAIN [DOMAIN ...]
                        List of domains to exclude
  --json                Output raw JSON response

Examples:
  # Basic search
  tavily_search.sh "What is quantum computing?"

  # Advanced search with more results
  tavily_search.sh "Climate change solutions" --depth advanced --max-results 10

  # News-focused search
  tavily_search.sh "AI developments" --topic news

  # Domain filtering
  tavily_search.sh "Python tutorials" --include-domains python.org --exclude-domains w3schools.com

  # Include images in results
  tavily_search.sh "Eiffel Tower" --images

Environment Variables:
  TAVILY_API_KEY    Your Tavily API key (get one at https://tavily.com)
EOF
}

argument_error() {
    printf 'tavily_search.sh: error: %s\n' "$1" >&2
    exit 2
}

query=""
api_key=""
depth="basic"
topic="general"
max_results=5
include_answer=true
include_raw_content=false
include_images=false
json_output=false
include_domains=()
exclude_domains=()
query_set=false

while (($#)); do
    case "$1" in
        -h|--help)
            usage
            exit 0
            ;;
        --api-key)
            (($# >= 2)) || argument_error "argument --api-key: expected one argument"
            api_key=$2
            shift 2
            ;;
        --depth)
            (($# >= 2)) || argument_error "argument --depth: expected one argument"
            case "$2" in
                basic|advanced) depth=$2 ;;
                *) argument_error "argument --depth: invalid choice: '$2' (choose from 'basic', 'advanced')" ;;
            esac
            shift 2
            ;;
        --topic)
            (($# >= 2)) || argument_error "argument --topic: expected one argument"
            case "$2" in
                general|news) topic=$2 ;;
                *) argument_error "argument --topic: invalid choice: '$2' (choose from 'general', 'news')" ;;
            esac
            shift 2
            ;;
        --max-results)
            (($# >= 2)) || argument_error "argument --max-results: expected one argument"
            [[ $2 =~ ^[+-]?[0-9]+$ ]] || argument_error "argument --max-results: invalid int value: '$2'"
            max_results=$2
            shift 2
            ;;
        --no-answer)
            include_answer=false
            shift
            ;;
        --raw-content)
            include_raw_content=true
            shift
            ;;
        --images)
            include_images=true
            shift
            ;;
        --json)
            json_output=true
            shift
            ;;
        --include-domains|--exclude-domains)
            option=$1
            shift
            domains=()
            while (($#)) && [[ $1 != --* ]]; do
                domains+=("$1")
                shift
            done
            ((${#domains[@]})) || argument_error "argument $option: expected at least one argument"
            if [[ $option == --include-domains ]]; then
                include_domains+=("${domains[@]}")
            else
                exclude_domains+=("${domains[@]}")
            fi
            ;;
        --)
            shift
            while (($#)); do
                if [[ $query_set == false ]]; then
                    query=$1
                    query_set=true
                else
                    argument_error "unrecognized arguments: $1"
                fi
                shift
            done
            ;;
        -*)
            argument_error "unrecognized arguments: $1"
            ;;
        *)
            if [[ $query_set == false ]]; then
                query=$1
                query_set=true
                shift
            else
                argument_error "unrecognized arguments: $1"
            fi
            ;;
    esac
done

[[ $query_set == true ]] || argument_error "the following arguments are required: query"

if [[ -z $api_key ]]; then
    api_key=${TAVILY_API_KEY:-}
fi

result_json=""

make_error_result() {
    local message=$1
    if [[ ${2-} == with_query ]]; then
        result_json=$(jq -n --arg error "$message" --arg query "$query" \
            '{error: $error, query: $query}')
    else
        result_json=$(jq -n --arg error "$message" \
            '{error: $error, install_command: "pip install tavily-python"}')
    fi
}

if ! command -v jq >/dev/null 2>&1; then
    printf 'Error: jq is required to run this script.\n' >&2
    exit 1
fi

if [[ -z $api_key ]]; then
    result_json=$(jq -n \
        '{error: "Tavily API key required. Get one at https://tavily.com",
          setup_instructions: "Set TAVILY_API_KEY environment variable or pass --api-key"}')
else
    if ! command -v curl >/dev/null 2>&1; then
        make_error_result "curl is required to run this script." with_query
    else
        request_json=$(
            jq -n \
                --arg query "$query" \
                --arg depth "$depth" \
                --arg topic "$topic" \
                --argjson max_results "$max_results" \
                --argjson include_answer "$include_answer" \
                --argjson include_raw_content "$include_raw_content" \
                --argjson include_images "$include_images" \
                --args "${include_domains[@]}" \
                '{query: $query,
                  search_depth: $depth,
                  topic: $topic,
                  max_results: $max_results,
                  include_answer: $include_answer,
                  include_raw_content: $include_raw_content,
                  include_images: $include_images}
                 + (if ($ARGS.positional | length) > 0
                    then {include_domains: $ARGS.positional} else {} end)'
        )

        if ((${#exclude_domains[@]})); then
            request_json=$(jq --argjson domains "$(printf '%s\n' "${exclude_domains[@]}" | jq -R . | jq -s .)" \
                '. + {exclude_domains: $domains}' <<<"$request_json")
        fi

        request_json=$(jq --arg api_key "$api_key" '. + {api_key: $api_key}' <<<"$request_json")

        curl_error_file=$(mktemp)
        trap 'rm -f "$curl_error_file"' EXIT

        if response_with_status=$(
            curl -sS -w '\n%{http_code}' \
                -H 'Content-Type: application/json' \
                -X POST \
                --data "$request_json" \
                https://api.tavily.com/search \
                2>"$curl_error_file"
        ); then
            http_status=${response_with_status##*$'\n'}
            response_body=${response_with_status%$'\n'*}

            if [[ $http_status =~ ^2[0-9][0-9]$ ]]; then
                if jq -e 'type == "object"' >/dev/null 2>&1 <<<"$response_body"; then
                    result_json=$(
                        jq -c --arg query "$query" '
                            {
                              success: true,
                              query: $query,
                              answer: (if has("answer") then .answer else null end),
                              results: (if has("results") then .results else [] end),
                              images: (if has("images") then .images else [] end),
                              response_time: (if has("response_time") then .response_time else null end),
                              usage: (if has("usage") then .usage else {} end)
                            }' <<<"$response_body"
                    )
                else
                    make_error_result "Invalid JSON response from Tavily." with_query
                fi
            else
                api_error=$(jq -r '
                    if type == "object" then
                      (.detail // .message // .error // tojson)
                    else
                      tostring
                    end' <<<"$response_body" 2>/dev/null || printf '%s' "$response_body")
                make_error_result "$api_error" with_query
            fi
        else
            curl_error=$(<"$curl_error_file")
            make_error_result "$curl_error" with_query
        fi
    fi
fi

if [[ $json_output == true ]]; then
    jq '.' <<<"$result_json"
else
    if jq -e 'has("error")' >/dev/null <<<"$result_json"; then
        error_message=$(jq -r '.error' <<<"$result_json")
        printf 'Error: %s\n' "$error_message" >&2
        if jq -e 'has("install_command")' >/dev/null <<<"$result_json"; then
            install_command=$(jq -r '.install_command' <<<"$result_json")
            printf '\nTo install: %s\n' "$install_command" >&2
        fi
        if jq -e 'has("setup_instructions")' >/dev/null <<<"$result_json"; then
            setup_instructions=$(jq -r '.setup_instructions' <<<"$result_json")
            printf '\nSetup: %s\n' "$setup_instructions" >&2
        fi
        exit 1
    fi

    printf 'Query: %s\n' "$(jq -r '.query' <<<"$result_json")"
    response_time=$(jq -r 'if .response_time == null then "None" else (.response_time | tostring) end' <<<"$result_json")
    credits=$(jq -r 'if (.usage | has("credits")) then
                        (if .usage.credits == null then "None" else (.usage.credits | tostring) end)
                     else "N/A" end' <<<"$result_json")
    printf 'Response time: %ss\n' "$response_time"
    printf 'Credits used: %s\n\n' "$credits"

    answer=$(jq -r 'if .answer == null then "" else (.answer | tostring) end' <<<"$result_json")
    if [[ -n $answer ]]; then
        printf '=== AI ANSWER ===\n'
        printf '%s\n\n' "$answer"
    fi

    result_count=$(jq '.results | length' <<<"$result_json")
    if ((result_count > 0)); then
        printf '=== RESULTS ===\n'
        for ((i = 0; i < result_count; i++)); do
            title=$(jq -r --argjson i "$i" \
                'if .results[$i] | has("title") then
                   (if .results[$i].title == null then "None" else (.results[$i].title | tostring) end)
                 else "No title" end' <<<"$result_json")
            url=$(jq -r --argjson i "$i" \
                'if .results[$i] | has("url") then
                   (if .results[$i].url == null then "None" else (.results[$i].url | tostring) end)
                 else "N/A" end' <<<"$result_json")
            score=$(jq -r --argjson i "$i" \
                'if .results[$i] | has("score") then
                   .results[$i].score
                 else "N/A" end' <<<"$result_json")
            content=$(jq -r --argjson i "$i" \
                'if .results[$i].content then
                   (if (.results[$i].content | length) > 200
                    then .results[$i].content[0:200] + "..."
                    else .results[$i].content end)
                 else "" end' <<<"$result_json")

            if [[ $score =~ ^-?[0-9]+([.][0-9]+)?([eE][+-]?[0-9]+)?$ ]]; then
                score=$(printf '%.3f' "$score")
            fi
            printf '\n%d. %s\n' "$((i + 1))" "$title"
            printf '   URL: %s\n' "$url"
            printf '   Score: %s\n' "$score"
            if [[ -n $content ]]; then
                printf '   %s\n' "$content"
            fi
        done
    fi

    image_count=$(jq '.images | length' <<<"$result_json")
    if ((image_count > 0)); then
        printf '\n=== IMAGES (%d) ===\n' "$image_count"
        shown=$image_count
        ((shown > 5)) && shown=5
        for ((i = 0; i < shown; i++)); do
            image_url=$(jq -r --argjson i "$i" '.images[$i] | tostring' <<<"$result_json")
            printf '   %s\n' "$image_url"
        done
    fi
fi
