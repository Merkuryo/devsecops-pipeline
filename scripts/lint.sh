#!/usr/bin/env bash
# Run all linters locally (mirrors CI behavior)
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(dirname "$SCRIPT_DIR")"

log() { echo "[$1] $2"; }

cd "$ROOT_DIR"

errors=0

log "INFO" "Running Hadolint on sample-app/Dockerfile..."
if command -v hadolint &>/dev/null; then
    hadolint sample-app/Dockerfile && log "PASS" "Hadolint" || { log "FAIL" "Hadolint"; ((errors++)); }
else
    log "SKIP" "Hadolint not installed (brew install hadolint)"
fi

log "INFO" "Running yamllint..."
if command -v yamllint &>/dev/null; then
    yamllint -c .yamllint.yml . && log "PASS" "yamllint" || { log "WARN" "yamllint found issues"; }
else
    log "SKIP" "yamllint not installed (pip install yamllint)"
fi

log "INFO" "Running ShellCheck..."
if command -v shellcheck &>/dev/null; then
    find scripts/ -name "*.sh" -exec shellcheck {} + && log "PASS" "ShellCheck" || { log "FAIL" "ShellCheck"; ((errors++)); }
else
    log "SKIP" "ShellCheck not installed (brew install shellcheck)"
fi

if [[ $errors -gt 0 ]]; then
    log "FAIL" "$errors linter(s) failed"
    exit 1
fi

log "PASS" "All linters passed"
