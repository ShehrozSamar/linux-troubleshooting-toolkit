#!/usr/bin/env bash
# memory-report.sh — memory/swap usage and the heaviest processes.
# Usage: memory-report.sh [--top N]
set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck disable=SC1091
source "$SCRIPT_DIR/lib/common.sh"

usage() {
    cat <<'EOF'
Usage: memory-report.sh [--top N]

Show RAM and swap usage, then the top N processes by memory and by CPU
(default N=10). Read-only.
EOF
}

top=10
while [ $# -gt 0 ]; do
    case "$1" in
        -h | --help) usage; exit 0 ;;
        --top)
            [ $# -ge 2 ] || die_usage "$(usage)"
            is_positive_int "$2" || die_usage "--top needs a positive integer, got: $2"
            top="$2"
            shift 2
            ;;
        *) die_usage "$(usage)" ;;
    esac
done

section "Memory and swap"
if have_cmd free; then
    free -h
elif [ -r /proc/meminfo ]; then
    grep -E '^(MemTotal|MemFree|MemAvailable|Buffers|Cached|SwapTotal|SwapFree):' /proc/meminfo
else
    warn "neither free nor /proc/meminfo available"
fi

if require_cmd ps; then
    section "Top $top processes by memory"
    ps -eo pid,user,%mem,%cpu,rss,comm --sort=-%mem 2>/dev/null | head -n "$((top + 1))"
    section "Top $top processes by CPU"
    ps -eo pid,user,%cpu,%mem,comm --sort=-%cpu 2>/dev/null | head -n "$((top + 1))"
fi
