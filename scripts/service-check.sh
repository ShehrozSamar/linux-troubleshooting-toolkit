#!/usr/bin/env bash
# service-check.sh — is a systemd service active, enabled, and healthy?
# Usage: service-check.sh SERVICE [SERVICE...]
set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck disable=SC1091
source "$SCRIPT_DIR/lib/common.sh"

usage() {
    cat <<'EOF'
Usage: service-check.sh SERVICE [SERVICE...]

For each service, report whether it is active and enabled, and show
its most recent status lines. Read-only: nothing is started or stopped.
Exit code is 0 only if every named service is active.
EOF
}

case "${1:-}" in
    -h | --help) usage; exit 0 ;;
    '') die_usage "$(usage)" ;;
esac

if ! have_cmd systemctl; then
    warn "systemctl not found — this host does not use systemd"
    exit 1
fi

status=0
for service in "$@"; do
    section "$service"
    active="$(systemctl is-active "$service" 2>/dev/null || true)"
    enabled="$(systemctl is-enabled "$service" 2>/dev/null || true)"
    info "Active : ${active:-unknown}"
    info "Enabled: ${enabled:-unknown}"
    [ "$active" = "active" ] || status=1
    # systemctl status exits non-zero for inactive units; the Active line
    # above already reports that, so do not treat it as an error here.
    systemctl status "$service" --no-pager --lines=5 2>/dev/null \
        | tail -n 8 || true
done

exit "$status"
