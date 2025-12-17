#!/bin/bash

# 1C:Enterprise Installation Script for Ubuntu 24.04
# This script installs 1C:Enterprise platform on Linux

set -e

echo "========================================="
echo "1C:Enterprise Installation Script"
echo "========================================="
echo ""

# Check if running as root
if [ "$EUID" -ne 0 ]; then
    echo "Please run as root (use sudo)"
    exit 1
fi

# Update system packages
echo "Updating system packages..."
apt-get update

# Install required dependencies
echo "Installing dependencies..."
apt-get install -y \
    wget \
    gnupg2 \
    software-properties-common \
    apt-transport-https \
    ca-certificates \
    fontconfig \
    libgsf-1-114 \
    libglib2.0-0 \
    libodbc1 \
    unixodbc \
    libpq5 \
    postgresql-client \
    ttf-mscorefonts-installer \
    imagemagick \
    libwebkitgtk-6.0-4 || libwebkit2gtk-4.0-37 \
    libnss3

echo ""
echo "========================================="
echo "Adding 1C:Enterprise repository..."
echo "========================================="

# Add 1C repository key and source
# Note: You may need to obtain the actual repository URL from 1C
# This is a template for the standard 1C repository structure

# Create directory for 1C repository keys
mkdir -p /etc/apt/keyrings

# Download and add 1C GPG key
# For actual installation, you would need the official 1C repository URL
echo "Note: To complete the installation, you need:"
echo "1. Official 1C:Enterprise distribution packages"
echo "2. Or access to 1C repository"
echo ""
echo "You can download 1C:Enterprise from:"
echo "- https://releases.1c.ru/ (official site)"
echo "- Or use partner distribution channels"
echo ""

# Create installation directory
mkdir -p /opt/1c/downloads
cd /opt/1c/downloads

echo ""
echo "========================================="
echo "Installation preparation complete!"
echo "========================================="
echo ""
echo "Next steps:"
echo "1. Download 1C:Enterprise packages (.deb) to /opt/1c/downloads/"
echo "2. Run: dpkg -i /opt/1c/downloads/*.deb"
echo "3. Fix dependencies: apt-get install -f"
echo ""
echo "Alternative: If you have repository access, add it to /etc/apt/sources.list.d/"
echo "Then run: apt-get update && apt-get install 1c-enterprise-server 1c-enterprise-client"
echo ""
