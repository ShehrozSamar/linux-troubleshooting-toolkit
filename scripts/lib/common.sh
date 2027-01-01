# shellcheck shell=bash
# Shared helpers for the Linux troubleshooting toolkit.
# Source this file; do not execute it directly.
# Everything here is read-only: helpers only print or test for commands.

section() {
    printf '\n== %s ==\n' "$1"
}

info() {
    printf '%s\n' "$*"
}

warn() {
    printf 'WARN: %s\n' "$*" >&2
}

# have_cmd <name> — true if the command exists on PATH.
have_cmd() {
    command -v "$1" >/dev/null 2>&1
}

# require_cmd <name> — print a clear message and return 1 if missing,
# so callers can skip that check instead of crashing mid-report.
require_cmd() {
    if have_cmd "$1"; then
        return 0
    fi
    warn "command not found, skipping: $1"
    return 1
}

# is_positive_int <value> — true for 1, 2, 3, ... (no sign, no decimals).
is_positive_int() {
    case "$1" in
        '' | *[!0-9]*) return 1 ;;
        *) [ "$1" -gt 0 ] ;;
    esac
}

# die_usage <usage-text> — print usage to stderr and exit 2 (bad arguments).
die_usage() {
    printf '%s\n' "$1" >&2
    exit 2
}
