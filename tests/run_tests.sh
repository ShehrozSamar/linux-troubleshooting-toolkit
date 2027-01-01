#!/usr/bin/env bash
# run_tests.sh — smoke tests for the toolkit. No root, no network needed.
# Usage: bash tests/run_tests.sh
set -uo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SCRIPTS=(
    system-health.sh
    disk-report.sh
    memory-report.sh
    network-check.sh
    log-scan.sh
    service-check.sh
)

failures=0
pass() { printf 'ok   - %s\n' "$1"; }
fail() { printf 'FAIL - %s\n' "$1"; failures=$((failures + 1)); }

# 1. Every script parses.
for script in "${SCRIPTS[@]}"; do
    if bash -n "$ROOT/scripts/$script"; then
        pass "bash -n scripts/$script"
    else
        fail "bash -n scripts/$script"
    fi
done
if bash -n "$ROOT/scripts/lib/common.sh"; then
    pass "bash -n scripts/lib/common.sh"
else
    fail "bash -n scripts/lib/common.sh"
fi

# 2. --help exits 0 and prints usage for every script.
for script in "${SCRIPTS[@]}"; do
    if bash "$ROOT/scripts/$script" --help >/dev/null 2>&1; then
        pass "scripts/$script --help exits 0"
    else
        fail "scripts/$script --help exits 0"
    fi
done

# 3. Bad arguments are rejected with exit code 2, not silently ignored.
expect_exit_2() {
    local label="$1"
    shift
    "$@" >/dev/null 2>&1
    if [ $? -eq 2 ]; then
        pass "$label"
    else
        fail "$label"
    fi
}

expect_exit_2 "disk-report rejects --top banana" \
    bash "$ROOT/scripts/disk-report.sh" --top banana
expect_exit_2 "memory-report rejects unknown option" \
    bash "$ROOT/scripts/memory-report.sh" --nope
expect_exit_2 "service-check requires a service name" \
    bash "$ROOT/scripts/service-check.sh"

# 4. Helpers behave.
# shellcheck disable=SC1091
source "$ROOT/scripts/lib/common.sh"
if is_positive_int 5; then pass "is_positive_int 5"; else fail "is_positive_int 5"; fi
if is_positive_int 0; then
    fail "is_positive_int 0 rejected"
else
    pass "is_positive_int 0 rejected"
fi
if is_positive_int -3; then
    fail "is_positive_int -3 rejected"
else
    pass "is_positive_int -3 rejected"
fi
if have_cmd bash; then pass "have_cmd bash"; else fail "have_cmd bash"; fi

# 5. Read-only reports actually run end to end on this host.
if bash "$ROOT/scripts/system-health.sh" >/dev/null 2>&1; then
    pass "system-health.sh runs"
else
    fail "system-health.sh runs"
fi

if bash "$ROOT/scripts/disk-report.sh" --top 3 "$ROOT" >/dev/null 2>&1; then
    pass "disk-report.sh runs"
else
    fail "disk-report.sh runs"
fi

if bash "$ROOT/scripts/memory-report.sh" --top 3 >/dev/null 2>&1; then
    pass "memory-report.sh runs"
else
    fail "memory-report.sh runs"
fi

# 6. log-scan finds errors in a file and stays quiet when there are none.
tmp_log="$(mktemp)"
printf 'INFO started\nERROR disk full\nINFO retrying\nCRITICAL giving up\n' >"$tmp_log"
scan_output="$(bash "$ROOT/scripts/log-scan.sh" "$tmp_log")"
case "$scan_output" in
    *"ERROR disk full"*) pass "log-scan finds ERROR lines" ;;
    *) fail "log-scan finds ERROR lines" ;;
esac
printf 'INFO all good\n' >"$tmp_log"
scan_output="$(bash "$ROOT/scripts/log-scan.sh" "$tmp_log")"
case "$scan_output" in
    *"No error lines"*) pass "log-scan reports a clean log" ;;
    *) fail "log-scan reports a clean log" ;;
esac
rm -f "$tmp_log"

printf '\n%d failure(s)\n' "$failures"
[ "$failures" -eq 0 ]
