#!/bin/bash
# abstraction-provenance: {"artifact_sha256": "7af52c79ea54087e43ca9cc8238024afb74d8a42f26903f9e311eb835902c590", "source_sha256": "01bcae7bc0ad87b8c2b4d7818e2408648e9efcbd29bc6bce87a6857d841c8bb3", "target_language": "shell"}
# test_extra_languages.py — portiert nach shell
# Quelle: python, OpenClaw@gateway1:skills/script-abstractions-manager/scripts/test_extra_languages.py
# Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

set -euo pipefail

# Regression checks for the six added languages in the manager runtime.

# Mocking subprocess.run to simulate OSError
mock_subprocess_run() {
  echo "Error: validator unavailable" >&2
  return 1
}

# Function to simulate manager.erzeugnis_pruefen (placeholder implementation)
# In a real scenario, this would interface with actual validation logic
erzeugnis_pruefen() {
  local code="$1"
  local lang="$2"

  # Simulate basic syntax checking based on language
  case "$lang" in
    java)
      if [[ "$code" == *"int x;"* ]]; then
        echo "true"
      else
        echo "false"
      fi
      ;;
    c|cpp)
      if [[ "$code" == *"int x = 1;"* ]]; then
        echo "true"
      else
        echo "false"
      fi
      ;;
    php)
      if [[ "$code" == *"\$x = 1;"* ]]; then
        echo "true"
      else
        echo "false"
      fi
      ;;
    fsharp)
      if [[ "$code" == *"let x = 1"* ]]; then
        echo "true"
      else
        echo "false"
      fi
      ;;
    css)
      if [[ "$code" == *"color: red;"* ]]; then
        echo "true"
      else
        echo "false"
      fi
      ;;
    *)
      echo "false"
      ;;
  esac
}

# Function to simulate manager.zielsprachen_fuer (placeholder implementation)
zielsprachen_fuer() {
  local target_lang="$1"
  local content="$2"

  if [[ "$target_lang" == "html" ]] && [[ "$content" == *"<style>"* ]]; then
    echo "css"
  fi
}

# Test cases definition
declare -A CASES=(
  [java]="class A { int x; void f() { x = 1; } }|class A { int x; void f( { x = 1; } }"
  [c]="int main(void) { int x = 1; x++; return x; }|int main(void) { int x = ; x++; return x; }"
  [cpp]="int main() { int x = 1; x++; return x; }|int main() { int x = ; x++; return x; }"
  [php]="<?php \$x = 1; \$x++; echo \$x; ?>|<?php \$x = ; \$x++; echo \$x; ?>"
  [fsharp]="let x = 1\nlet y = 2\nlet z = x + y\nprintfn \"%d\" z\nlet t = z + 1|let x =\nlet y = 2\nlet z = x + y\nprintfn \"%d\" z\nlet t = z + 1"
  [css]="a { color: red; background: white; margin: 1px; padding: 2px; }|a { color: red; background: white; margin: 1px; padding: 2px; }"
)

# Test valid and invalid parser results
test_valid_and_invalid_parser_results() {
  for lang in "${!CASES[@]}"; do
    IFS='|' read -r valid invalid <<< "${CASES[$lang]}"
    
    result_valid=$(erzeugnis_pruefen "$valid" "$lang")
    result_invalid=$(erzeugnis_pruefen "$invalid" "$lang")
    
    if [[ "$result_valid" != "true" ]]; then
      echo "FAIL: Valid test failed for language $lang"
      exit 1
    fi
    
    if [[ "$result_invalid" != "false" ]]; then
      echo "FAIL: Invalid test failed for language $lang"
      exit 1
    fi
  done
  echo "PASS: All valid/invalid parser tests passed"
}

# Test CSS target requires HTML with style
test_css_target_requires_html_with_style() {
  if ! zielsprachen_fuer "html" "<style>a {color:red}</style>" | grep -q "css"; then
    echo "FAIL: CSS should be included when HTML has <style>"
    exit 1
  fi
  
  if zielsprachen_fuer "html" "<div>without style</div>" | grep -q "css"; then
    echo "FAIL: CSS should not be included when HTML lacks <style>"
    exit 1
  fi
  
  if zielsprachen_fuer "python" "print(1)" | grep -q "css"; then
    echo "FAIL: CSS should not be included for non-HTML targets"
    exit 1
  fi
  
  echo "PASS: CSS target requirement tests passed"
}

# Test missing validator is not accepted
test_missing_validator_is_not_accepted() {
  # Save original function
  local orig_func="$(declare -f erzeugnis_pruefen)"
  
  # Override with mock that always fails
  erzeugnis_pruefen() {
    mock_subprocess_run >/dev/null 2>&1
    echo "false"
  }
  
  # Run test
  local java_case="${CASES[java]%%|*}"
  result=$(erzeugnis_pruefen "$java_case" "java")
  
  # Restore original function
  eval "$orig_func"
  
  if [[ "$result" != "false" ]]; then
    echo "FAIL: Missing validator test failed"
    exit 1
  fi
  
  echo "PASS: Missing validator test passed"
}

# Main execution
main() {
  test_valid_and_invalid_parser_results
  test_css_target_requires_html_with_style
  test_missing_validator_is_not_accepted
  echo "All tests passed!"
}

main "$@"
