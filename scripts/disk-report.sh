#!/usr/bin/env bash
# disk-report.sh — filesystem usage, inode usage, and largest directories.
# Usage: disk-report.sh [--top N] [PATH]
set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck disable=SC1091
source "$SCRIPT_DIR/lib/common.sh"

usage() {
    cat <<'EOF'
Usage: disk-report.sh [--top N] [PATH]

Show filesystem and inode usage (fullest first), then the N largest
immediate subdirectories of PATH (default: current directory, N=10).
Read-only: du is run with -x so it never crosses filesystem boundaries.
EOF
}

top=10
target="."
while [ $# -gt 0 ]; do
    case "$1" in
        -h | --help) usage; exit 0 ;;
        --top)
            [ $# -ge 2 ] || die_usage "$(usage)"
            is_positive_int "$2" || die_usage "--top needs a positive integer, got: $2"
            top="$2"
            shift 2
            ;;
        --) shift; break ;;
        -*) die_usage "$(usage)" ;;
        *) target="$1"; shift ;;
    esac
done
[ $# -eq 0 ] || target="$1"

[ -d "$target" ] || { warn "not a directory: $target"; exit 1; }

section "Filesystem usage (fullest first)"
if require_cmd df; then
    df -h -x tmpfs -x devtmpfs 2>/dev/null | sort -k5 -r || df -h
    section "Inode usage"
    df -i -x tmpfs -x devtmpfs 2>/dev/null || df -i
fi

section "Largest subdirectories of $target (top $top)"
if require_cmd du; then
    # -x: stay on one filesystem; errors (permission denied) go to /dev/null
    # so one unreadable directory does not hide the rest of the report.
    du -h -x -d 1 "$target" 2>/dev/null | sort -hr | head -n "$top"
fi
