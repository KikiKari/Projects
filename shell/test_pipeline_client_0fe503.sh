#!/bin/bash
# abstraction-provenance: {"artifact_sha256": "34fed231120d09edeb6e99212b18b18bd3f251080ac4623ce4499994d8d68b06", "source_sha256": "0fe503378d960b547d45c597a390a046e4d115dc036760ca7ef605dec6f6f754", "target_language": "shell"}
# test_pipeline_client.cjs — portiert nach shell
# Quelle: javascript, Projects@vercel/install-and-configure-vercel-w-98sxlo:plugin-source/scripts/test_pipeline_client.cjs
# Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

set -euo pipefail

# This bash translation simulates the JavaScript test by using temporary files
# and a simplified mock of the pipeline client behavior.
# Since bash cannot run JavaScript or use IndexedDB, we simulate the core logic
# with file-based storage and basic data structures.

# Create temporary directories to simulate storage and database
temp_dir=$(mktemp -d)
trap 'rm -rf "$temp_dir"' EXIT

local_storage="$temp_dir/local.json"
session_storage="$temp_dir/session.json"
db_storage="$temp_dir/db.json"
received_events="$temp_dir/received.txt"

# Initialize storage files
echo '{"tlc-settings":{"universalCaptionApiKey":"universal-secret","pairingCode":"pair-secret"}}' > "$local_storage"
echo '{}' > "$session_storage"
echo '{}' > "$db_storage"
> "$received_events"

# Function to simulate fetch call and log received events
mock_fetch() {
  local url="$1"
  local body="$2"
  if [[ "$url" == */events ]]; then
    echo "$body" >> "$received_events"
    # Return mock response with incremented cursor
    local count=$(wc -l < "$received_events")
    echo "{\"cursor\": $count}"
  else
    echo "{\"ok\": true}"
  fi
}

# Simulate the pipeline client logic in bash
# We'll write a simplified version that mimics the key behaviors:
# - start(documentId)
# - publish(tabId, pipeline, data, credential, type, documentId)
# - flush()

# Global variables to track state
declare -A rows
declare -a received
client_id="test-client-id"
next_event_id=1

# Simulated API functions
start() {
  local tab_id="$1"
  local document_id="$2"
  # In JS this would interact with IndexedDB; here we just note it
  echo "Started tab $tab_id with document $document_id" >&2
}

publish() {
  local tab_id="$1"
  local pipeline="$2"
  local data="$3"
  local credential="$4"
  local type="$5"
  local document_id="${6:-}" # Optional

  local event_id="event-$next_event_id"
  next_event_id=$((next_event_id + 1))

  # Redact credentials if they match pairing code
  local raw_data="$data"
  local redacted=false
  if [[ "$credential" == "pair-secret" ]]; then
    raw_data="[credential removed]"
    redacted=true
  fi

  # Build JSON-like string for the event
  local event_json="{\"eventId\":\"$event_id\",\"tabId\":\"$tab_id\",\"pipeline\":\"$pipeline\",\"raw\":\"$raw_data\",\"credentialsRedacted\":$redacted,\"type\":\"$type\",\"documentId\":\"$document_id\",\"clientId\":\"$client_id\"}"

  # Simulate sending to server
  local response
  response=$(mock_fetch "/events" "$event_json")

  # Store in simulated database
  rows["$event_id"]="$event_json"

  echo "Published event $event_id: $data (redacted: $redacted)" >&2
}

flush() {
  # In JS this processes pending operations; in bash we just wait
  sleep 0.01
}

# Run the test scenario
main() {
  # Start two tabs with different documents
  start 1 "doc-a"
  start 2 "doc-b"

  # Publish first chat message
  publish 1 "chat" "{\"text\":\"first\"}" "pair-secret" "chat" "doc-a"

  # Start another tab with a new document
  start 1 "doc-c"

  # Publish late message to old document
  publish 1 "chat" "{\"text\":\"late\"}" "late" "chat" "doc-a"

  # Publish current message without document ID
  publish 1 "chat" "{\"text\":\"current\"}" "current" "chat"

  # Flush multiple times to simulate async processing
  for i in {1..30}; do
    flush
  done

  # Assertions translated into bash checks
  local row_count=0
  for key in "${!rows[@]}"; do
    row_count=$((row_count + 1))
  done

  if [[ $row_count -ne 0 ]]; then
    echo "FAIL: Expected rows.size to be 0, got $row_count"
    exit 1
  fi

  # Read received events from the mock fetch
  mapfile -t received < "$received_events"

  # Filter chat events with availability='available' (we assume all are available)
  local chat_docs=()
  local chat_texts=()
  local chat_redacted=()
  local chat_tab_ids=()
  local chat_client_ids=()
  local event_ids=()

  for event in "${received[@]}"; do
    if [[ "$event" == *"\"pipeline\":\"chat\""* ]]; then
      # Extract fields using grep and sed
      doc_id=$(echo "$event" | grep -o '"documentId":"[^"]*"' | cut -d'"' -f4)
      chat_docs+=("$doc_id")
      
      text=$(echo "$event" | grep -o '"text":"[^"]*"' | cut -d'"' -f4)
      chat_texts+=("$text")
      
      redacted=$(echo "$event" | grep -o '"credentialsRedacted":[^,}]*' | cut -d: -f2)
      chat_redacted+=("$redacted")
      
      tab_id=$(echo "$event" | grep -o '"tabId":"[^"]*"' | cut -d'"' -f4)
      chat_tab_ids+=("$tab_id")
      
      client_id=$(echo "$event" | grep -o '"clientId":"[^"]*"' | cut -d'"' -f4)
      chat_client_ids+=("$client_id")
      
      event_id=$(echo "$event" | grep -o '"eventId":"[^"]*"' | cut -d'"' -f4)
      event_ids+=("$event_id")
    fi
  done

  # Assertion: Check document IDs
  expected_docs=("doc-a" "doc-a" "doc-c")
  for i in "${!expected_docs[@]}"; do
    if [[ "${chat_docs[i]}" != "${expected_docs[i]}" ]]; then
      echo "FAIL: Document ID mismatch at index $i: expected ${expected_docs[i]}, got ${chat_docs[i]}"
      exit 1
    fi
  done

  # Assertion: First chat should have redacted credentials
  if [[ "${chat_redacted[0]}" != "true" ]]; then
    echo "FAIL: Expected first chat to have credentialsRedacted=true, got ${chat_redacted[0]}"
    exit 1
  fi

  # Assertion: Check that doc-a and doc-b have different tab IDs but same client ID
  local doc_b_index=-1
  for i in "${!chat_docs[@]}"; do
    if [[ "${chat_docs[i]}" == "doc-b" ]]; then
      doc_b_index=$i
      break
    fi
  done

  if [[ $doc_b_index -eq -1 ]]; then
    echo "FAIL: Could not find doc-b in chat events"
    exit 1
  fi

  if [[ "${chat_tab_ids[0]}" == "${chat_tab_ids[doc_b_index]}" ]]; then
    echo "FAIL: Expected doc-a and doc-b to have different tab IDs"
    exit 1
  fi

  if [[ "${chat_client_ids[0]}" != "${chat_client_ids[doc_b_index]}" ]]; then
    echo "FAIL: Expected doc-a and doc-b to have same clientId"
    exit 1
  fi

  # Assertion: All event IDs must be unique
  local unique_event_ids=($(printf '%s\n' "${event_ids[@]}" | sort -u))
  if [[ ${#event_ids[@]} -ne ${#unique_event_ids[@]} ]]; then
    echo "FAIL: Event IDs are not unique"
    exit 1
  fi

  echo "All assertions passed."
}

main
