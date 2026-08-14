# Base image for the 1C:Enterprise Cloud Agent development environment.
#
# The repository itself deploys 1C:Enterprise with Docker Compose (PostgreSQL +
# web server + the proprietary 1C server). To work on and run that stack this
# image ships Docker Engine, the Compose plugin, a Postgres client and
# shellcheck, plus the native system libraries 1C:Enterprise needs on Linux.
#
# The Docker daemon itself is started per-boot by .cursor/start.sh, not here.
FROM ubuntu:24.04

ENV DEBIAN_FRONTEND=noninteractive

# Core tooling the Cloud Agent and this repo rely on.
RUN apt-get update && apt-get install -y --no-install-recommends \
        ca-certificates \
        curl \
        wget \
        gnupg \
        git \
        sudo \
        locales \
        openssh-client \
        procps \
        iproute2 \
        iptables \
        uidmap \
        fuse-overlayfs \
        fuse3 \
        shellcheck \
        postgresql-client \
    && rm -rf /var/lib/apt/lists/*

# Native system libraries used by the 1C:Enterprise platform (see install_1c.sh).
# Kept best-effort so an unavailable package never breaks the image build.
RUN apt-get update && apt-get install -y --no-install-recommends \
        fontconfig \
        libgsf-1-114 \
        libglib2.0-0t64 \
        libodbc2 \
        unixodbc \
        libpq5 \
        libnss3 \
        imagemagick \
    ; rm -rf /var/lib/apt/lists/*

# Generate the ru_RU locale 1C:Enterprise expects.
RUN sed -i 's/^# *\(ru_RU.UTF-8\)/\1/' /etc/locale.gen \
    && sed -i 's/^# *\(en_US.UTF-8\)/\1/' /etc/locale.gen \
    && locale-gen

# Install Docker Engine + Compose plugin from Docker's official apt repository.
RUN install -m 0755 -d /etc/apt/keyrings \
    && curl -fsSL https://download.docker.com/linux/ubuntu/gpg \
        | gpg --dearmor -o /etc/apt/keyrings/docker.gpg \
    && chmod a+r /etc/apt/keyrings/docker.gpg \
    && echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.gpg] https://download.docker.com/linux/ubuntu noble stable" \
        > /etc/apt/sources.list.d/docker.list \
    && apt-get update \
    && apt-get install -y --no-install-recommends \
        docker-ce \
        docker-ce-cli \
        containerd.io \
        docker-buildx-plugin \
        docker-compose-plugin \
    && rm -rf /var/lib/apt/lists/*

# Use fuse-overlayfs: the default overlay2 driver cannot mount inside the
# unprivileged nested container the Cloud Agent runs in.
RUN mkdir -p /etc/docker \
    && printf '{\n  "storage-driver": "fuse-overlayfs"\n}\n' > /etc/docker/daemon.json

# The Cloud Agent runs as the pre-existing "ubuntu" user. Give it passwordless
# sudo and Docker socket access.
RUN groupadd -f docker \
    && usermod -aG docker ubuntu \
    && echo 'ubuntu ALL=(ALL) NOPASSWD:ALL' > /etc/sudoers.d/90-ubuntu \
    && chmod 0440 /etc/sudoers.d/90-ubuntu

ENV LANG=en_US.UTF-8

USER ubuntu
