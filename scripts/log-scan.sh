#!/usr/bin/env bash
# log-scan.sh — recent errors from the systemd journal or a log file.
# Usage: log-scan.sh [--lines N] [--since TIME] [LOGFILE]
set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck disable=SC1091
source "$SCRIPT_DIR/lib/common.sh"

usage() {
    cat <<'EOF'
Usage: log-scan.sh [--lines N] [--since TIME] [LOGFILE]

Without LOGFILE: show the last N error-or-worse journal entries
(priority err and above) since TIME (default: "1 hour ago").
With LOGFILE: show the last N lines matching ERROR, CRITICAL, FATAL,
or "failed" (case-insensitive). Default N=50. Read-only.
EOF
}

lines=50
since="1 hour ago"
logfile=""
while [ $# -gt 0 ]; do
    case "$1" in
        -h | --help) usage; exit 0 ;;
        --lines)
            [ $# -ge 2 ] || die_usage "$(usage)"
            is_positive_int "$2" || die_usage "--lines needs a positive integer, got: $2"
            lines="$2"; shift 2 ;;
        --since)
            [ $# -ge 2 ] || die_usage "$(usage)"
            since="$2"; shift 2 ;;
        -*) die_usage "$(usage)" ;;
        *) logfile="$1"; shift ;;
    esac
done

if [ -n "$logfile" ]; then
    [ -f "$logfile" ] || { warn "not a file: $logfile"; exit 1; }
    section "Errors in $logfile (last $lines matches)"
    # grep exits 1 when nothing matches; that is a valid, quiet result.
    grep -iE 'error|critical|fatal|failed' "$logfile" | tail -n "$lines" \
        || info "No error lines found."
else
    section "Journal errors since: $since (last $lines)"
    if require_cmd journalctl; then
        journalctl -p err --since "$since" -n "$lines" --no-pager 2>/dev/null \
            || warn "journalctl failed (no systemd journal on this host?)"
    fi
fi
