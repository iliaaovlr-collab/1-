#!/usr/bin/env bash
# Per-boot startup for the 1C:Enterprise dev environment.
#
# Brings up the Docker daemon inside the Cloud Agent's nested container. This is
# idempotent: it is safe to run repeatedly and exits 0 once the daemon is ready.
set -euo pipefail

log() { echo "[start] $*"; }

# Same-bridge container-to-container traffic must not be pushed through the
# host filter chains, otherwise Docker's isolation rules drop it (breaking
# Compose service-to-service networking such as web -> 1c-server -> postgres).
if [ -e /proc/sys/net/bridge/bridge-nf-call-iptables ]; then
    sudo sysctl -w net.bridge.bridge-nf-call-iptables=0 >/dev/null 2>&1 || true
    sudo sysctl -w net.bridge.bridge-nf-call-ip6tables=0 >/dev/null 2>&1 || true
fi

if sudo docker info >/dev/null 2>&1; then
    log "Docker daemon already running."
else
    log "Starting Docker daemon (fuse-overlayfs)..."
    sudo mkdir -p /var/log
    # Run the redirect as root (sudo does not apply to the caller's redirect).
    sudo sh -c 'nohup dockerd >/var/log/dockerd.log 2>&1 &'

    log "Waiting for the Docker daemon to become ready..."
    for _ in $(seq 1 30); do
        if sudo docker info >/dev/null 2>&1; then
            break
        fi
        sleep 1
    done

    if ! sudo docker info >/dev/null 2>&1; then
        log "ERROR: Docker daemon did not become ready. Recent log:"
        sudo tail -n 30 /var/log/dockerd.log || true
        exit 1
    fi
fi

# Let the ubuntu user talk to Docker without sudo.
sudo chmod 666 /var/run/docker.sock 2>/dev/null || true

log "Docker daemon is ready: $(docker version --format '{{.Server.Version}}' 2>/dev/null || sudo docker version --format '{{.Server.Version}}')"
