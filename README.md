# Linux Troubleshooting Toolkit

[![CI](https://github.com/ShehrozSamar/linux-troubleshooting-toolkit/actions/workflows/ci.yml/badge.svg)](https://github.com/ShehrozSamar/linux-troubleshooting-toolkit/actions/workflows/ci.yml)

A small set of **read-only** Bash scripts for the first five minutes of
troubleshooting a Linux server: is the host healthy, is the disk full, what
is eating memory, what is listening on the network, what errors just
happened, and is a service actually running?

Every script only reads state — nothing is started, stopped, deleted, or
reconfigured — so they are safe to run on a production host while you are
still figuring out what is wrong. Each script degrades gracefully when a
tool is missing (for example `ss` or `systemctl`) instead of crashing
halfway through the report.

## Scripts

| Script | What it shows |
| --- | --- |
| `scripts/system-health.sh` | Hostname, OS, kernel, uptime/load, CPU count, memory, root filesystem, failed systemd units |
| `scripts/disk-report.sh` | Filesystem and inode usage (fullest first), largest subdirectories of a path |
| `scripts/memory-report.sh` | RAM/swap usage, top processes by memory and by CPU |
| `scripts/network-check.sh` | IP addresses, routes, listening TCP/UDP ports, optional DNS lookup and ping |
| `scripts/log-scan.sh` | Recent error-or-worse journal entries, or error lines from a log file |
| `scripts/service-check.sh` | Active/enabled state and recent status for one or more systemd services |

Shared helpers (section headings, command checks, argument validation)
live in `scripts/lib/common.sh`.

## Usage

```bash
git clone https://github.com/ShehrozSamar/linux-troubleshooting-toolkit.git
cd linux-troubleshooting-toolkit
chmod +x scripts/*.sh

# One-screen health summary
./scripts/system-health.sh

# Why is the disk full? Largest directories under /var
./scripts/disk-report.sh --top 15 /var

# What is using all the memory?
./scripts/memory-report.sh --top 10

# Network state, plus a DNS check
./scripts/network-check.sh --dns example.com

# Errors from the last hour, or from a specific log file
./scripts/log-scan.sh --since "1 hour ago"
./scripts/log-scan.sh /var/log/nginx/error.log

# Is nginx actually up? (exit code 0 only if every service is active)
./scripts/service-check.sh nginx sshd
```

Every script supports `--help`, and invalid arguments exit with code 2
instead of being silently ignored — useful when calling these from cron
or a monitoring wrapper.

## Design choices

- **Read-only by construction.** No `rm`, no `systemctl restart`, no config
  edits. `du` runs with `-x` so a report never wanders across filesystems.
- **No dependencies beyond a stock install.** Bash plus the usual
  coreutils/procps/iproute2 tools, each checked before use with a clear
  "skipping" message when absent.
- **Works without systemd.** Container and minimal hosts still get the
  host, disk, memory, and network reports; systemd-only sections say so
  and move on.
- **Honest exit codes.** `service-check.sh` fails if any named service is
  not active, so it can gate a deploy script or a health check.

## Testing and CI

```bash
bash tests/run_tests.sh
```

The smoke tests check that every script parses, `--help` works, bad
arguments are rejected, the shared helpers behave, the read-only reports
run end to end, and `log-scan.sh` finds errors in a sample log. GitHub
Actions additionally runs [ShellCheck](https://www.shellcheck.net/) over
every script and smoke-runs the reports on each push and pull request.

## Requirements

- Bash 4+
- Optional, used when present: `free`, `ps`, `df`, `du`, `ip`, `ss`,
  `systemctl`, `journalctl`, `getent`, `ping`

## License

MIT — see [LICENSE](LICENSE).
