#!/usr/bin/env bash
# start-dind - start dockerd inside a privileged container and exec a command
# (or an interactive login shell) once the daemon is ready.
#
# Usage:
#   docker run --privileged homelab_compose:devbox start-dind [command] [args...]
#
# Environment:
#   DIND_STORAGE_DRIVER  Storage driver (default: auto-detect - overlay2 when
#                        available, vfs otherwise)
#   DIND_DOCKERD_ARGS    Extra arguments appended to dockerd
#   DIND_USER            User for the final command when sudo escalation was
#                        used (default: node)
set -euo pipefail

log() { printf 'start-dind: %s\n' "$*" >&2; }

if [[ "$(id -u)" -ne 0 ]]; then
  if ! command -v sudo >/dev/null 2>&1 || ! sudo -n true 2>/dev/null; then
    log "root is required and passwordless sudo is unavailable"
    exit 1
  fi
  log "escalating to root via sudo"
  exec sudo -E env AGENT_DEVBOX_DIND_ESCALATED=1 "$0" "$@"
fi

args=(--host=unix:///var/run/docker.sock)

if [[ -n "${DIND_STORAGE_DRIVER:-}" ]]; then
  args+=(--storage-driver="${DIND_STORAGE_DRIVER}")
elif ! grep -qw overlay /proc/filesystems; then
  log "overlayfs unavailable, falling back to vfs storage driver"
  args+=(--storage-driver=vfs)
fi

if [[ -n "${DIND_DOCKERD_ARGS:-}" ]]; then
  read -r -a extra_args <<< "${DIND_DOCKERD_ARGS}"
  args+=("${extra_args[@]}")
fi

mkdir -p /var/run /var/lib/docker /var/log
rm -f /var/run/docker.pid /var/run/docker.sock

dockerd "${args[@]}" >/var/log/dockerd.log 2>&1 &
dockerd_pid=$!

for _ in $(seq 1 60); do
  if docker info >/dev/null 2>&1; then
    log "dockerd is ready"
    if [[ "${AGENT_DEVBOX_DIND_ESCALATED:-}" == "1" ]]; then
      if [[ $# -gt 0 ]]; then
        exec sudo -H -u "${DIND_USER:-node}" -E "$@"
      fi
      exec sudo -H -u "${DIND_USER:-node}" -E bash -l
    fi
    if [[ $# -gt 0 ]]; then
      exec "$@"
    fi
    exec bash -l
  fi
  if ! kill -0 "${dockerd_pid}" 2>/dev/null; then
    log "dockerd exited early; log follows"
    tail -n 50 /var/log/dockerd.log >&2 || true
    exit 1
  fi
  sleep 0.5
done

log "timed out waiting for dockerd; log follows"
tail -n 50 /var/log/dockerd.log >&2 || true
exit 1
