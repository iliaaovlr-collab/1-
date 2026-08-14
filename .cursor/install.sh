#!/usr/bin/env bash
# Repository bootstrap for the 1C:Enterprise dev environment.
#
# Idempotent: prepares the local .env file and pre-pulls the freely available
# Compose images (PostgreSQL + web server) so the stack starts quickly. The
# proprietary 1C server image is intentionally not pulled - it requires a
# licensed distribution from https://releases.1c.ru/.
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$REPO_ROOT"

log() { echo "[install] $*"; }

# 1. Seed the .env file the Compose stack and scripts expect.
if [ ! -f .env ] && [ -f .env.example ]; then
    log "Creating .env from .env.example"
    cp .env.example .env
else
    log ".env already present (or no .env.example); leaving it unchanged"
fi

# 2. Make sure the Docker daemon is up so we can pre-pull images.
if [ -x .cursor/start.sh ]; then
    bash .cursor/start.sh || log "WARNING: could not start Docker daemon during install; images will be pulled on first use"
fi

# 3. Pre-pull the images that can actually run here. Best-effort so the install
#    (and environment builds) never fail on a transient registry/network issue.
#    Use sudo for the daemon calls: right after the daemon starts the ubuntu
#    user's socket access can briefly lag, whereas root access is immediate.
if sudo docker info >/dev/null 2>&1; then
    for image in postgres:14 httpd:2.4; do
        log "Pulling $image"
        sudo docker pull "$image" || log "WARNING: failed to pull $image (will retry at runtime)"
    done
else
    log "Docker daemon unavailable; skipping image pre-pull"
fi

log "Install complete."
