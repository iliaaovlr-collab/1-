# Dockerfile for 1C:Enterprise Server
# This is a template - you need to add actual 1C:Enterprise distribution files

FROM ubuntu:24.04

LABEL maintainer="1C Enterprise Setup"
LABEL description="1C:Enterprise Server on Ubuntu 24.04"

# Set environment variables
ENV DEBIAN_FRONTEND=noninteractive
ENV LANG=ru_RU.UTF-8
ENV LANGUAGE=ru_RU:ru
ENV LC_ALL=ru_RU.UTF-8

# Install dependencies
RUN apt-get update && apt-get install -y \
    wget \
    gnupg2 \
    software-properties-common \
    locales \
    fontconfig \
    libgsf-1-114 \
    libglib2.0-0 \
    libodbc1 \
    unixodbc \
    libpq5 \
    postgresql-client \
    imagemagick \
    ttf-mscorefonts-installer \
    ca-certificates \
    && rm -rf /var/lib/apt/lists/*

# Configure locales
RUN locale-gen ru_RU.UTF-8 && \
    update-locale LANG=ru_RU.UTF-8

# Create 1C directories
RUN mkdir -p /opt/1cv8 \
    /var/1cv8 \
    /etc/1cv8 \
    /home/usr1cv8

# Copy 1C:Enterprise installation files
# You need to place the .deb files in the ./packages directory
# COPY ./packages/*.deb /tmp/

# Install 1C:Enterprise
# RUN dpkg -i /tmp/*.deb || true && \
#     apt-get install -f -y && \
#     rm -rf /tmp/*.deb

# Create user for 1C
RUN useradd -m -d /home/usr1cv8 -s /bin/bash usr1cv8

# Expose ports
# 1540-1541: Server and agent
# 1560-1591: Working processes
EXPOSE 1540 1541 1560-1591

# Set working directory
WORKDIR /opt/1cv8

# Health check
HEALTHCHECK --interval=30s --timeout=10s --start-period=40s --retries=3 \
    CMD pgrep -f "ragent" || exit 1

# Start command (adjust based on actual 1C installation)
# CMD ["/opt/1cv8/x86_64/8.3.*/ragent", "-d", "/var/1cv8"]

# Note: This is a template. To use it:
# 1. Download 1C:Enterprise .deb packages
# 2. Place them in ./packages/ directory
# 3. Uncomment the COPY and RUN commands above
# 4. Update the CMD with correct path to ragent
# 5. Build: docker build -t 1c-enterprise:latest .
