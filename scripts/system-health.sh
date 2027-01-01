#!/usr/bin/env bash
# system-health.sh — one-screen, read-only health summary of a Linux host.
# Usage: system-health.sh [--help]
set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck disable=SC1091
source "$SCRIPT_DIR/lib/common.sh"

usage() {
    cat <<'EOF'
Usage: system-health.sh [--help]

Print a read-only summary: hostname, uptime/load, CPU count, memory,
root filesystem usage, and failed systemd units (when systemd is present).
EOF
}

case "${1:-}" in
    -h | --help) usage; exit 0 ;;
    '') ;;
    *) die_usage "$(usage)" ;;
esac

section "Host"
info "Hostname : $(hostname 2>/dev/null || echo unknown)"
if [ -r /etc/os-release ]; then
    # shellcheck disable=SC1091
    info "OS       : $(. /etc/os-release && echo "${PRETTY_NAME:-unknown}")"
fi
info "Kernel   : $(uname -r 2>/dev/null || echo unknown)"

section "Uptime and load"
if have_cmd uptime; then
    uptime
elif [ -r /proc/loadavg ]; then
    info "Load average (1/5/15 min): $(cut -d' ' -f1-3 /proc/loadavg)"
fi
if have_cmd nproc; then
    info "CPU cores: $(nproc)"
fi

section "Memory"
if have_cmd free; then
    free -h
elif [ -r /proc/meminfo ]; then
    grep -E '^(MemTotal|MemAvailable|SwapTotal|SwapFree):' /proc/meminfo
fi

section "Root filesystem"
if have_cmd df; then
    df -h / 2>/dev/null || df -h
fi

section "Failed systemd units"
if have_cmd systemctl && systemctl is-system-running >/dev/null 2>&1; then
    failed="$(systemctl --failed --no-legend --plain 2>/dev/null)"
    if [ -n "$failed" ]; then
        printf '%s\n' "$failed"
    else
        info "None."
    fi
else
    info "systemd not available or not running — skipped."
fi
