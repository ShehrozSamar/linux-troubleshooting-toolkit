#!/usr/bin/env bash
# network-check.sh — interfaces, routes, listening ports, optional DNS/ping.
# Usage: network-check.sh [--dns HOST] [--ping HOST]
set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck disable=SC1091
source "$SCRIPT_DIR/lib/common.sh"

usage() {
    cat <<'EOF'
Usage: network-check.sh [--dns HOST] [--ping HOST]

Show IP addresses, the routing table, and listening TCP/UDP ports.
With --dns HOST, resolve HOST; with --ping HOST, send 3 ICMP echo
requests. No changes are made to any network configuration.
EOF
}

dns_host=""
ping_host=""
while [ $# -gt 0 ]; do
    case "$1" in
        -h | --help) usage; exit 0 ;;
        --dns)
            [ $# -ge 2 ] || die_usage "$(usage)"
            dns_host="$2"; shift 2 ;;
        --ping)
            [ $# -ge 2 ] || die_usage "$(usage)"
            ping_host="$2"; shift 2 ;;
        *) die_usage "$(usage)" ;;
    esac
done

section "IP addresses"
if have_cmd ip; then
    ip -brief address 2>/dev/null || ip address
else
    warn "ip not found, skipping addresses"
fi

section "Routes"
if have_cmd ip; then
    ip route 2>/dev/null || warn "could not read routes"
fi

section "Listening ports"
if have_cmd ss; then
    ss -tuln 2>/dev/null || warn "ss failed"
elif have_cmd netstat; then
    netstat -tuln 2>/dev/null || warn "netstat failed"
else
    warn "neither ss nor netstat found, skipping ports"
fi

if [ -n "$dns_host" ]; then
    section "DNS lookup: $dns_host"
    if have_cmd getent; then
        getent hosts "$dns_host" || warn "no DNS result for $dns_host"
    elif have_cmd nslookup; then
        nslookup "$dns_host" || warn "nslookup failed for $dns_host"
    else
        warn "no DNS lookup tool found"
    fi
fi

if [ -n "$ping_host" ]; then
    section "Ping: $ping_host (3 packets)"
    if require_cmd ping; then
        ping -c 3 -W 2 "$ping_host" || warn "ping to $ping_host failed"
    fi
fi
