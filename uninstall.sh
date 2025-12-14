#!/bin/bash
#
# Uninstall script for wayland-tap-fix
#

set -e

INSTALL_DIR="/opt/wayland-tap-fix"
SERVICE_FILE="/etc/systemd/system/wayland-tap-fix.service"

echo "Uninstalling wayland-tap-fix..."

# Check for root
if [ "$EUID" -ne 0 ]; then
    echo "❌ Please run as root: sudo ./uninstall.sh"
    exit 1
fi

# Stop and disable service
if systemctl is-active --quiet wayland-tap-fix 2>/dev/null; then
    echo "Stopping service..."
    systemctl stop wayland-tap-fix
fi

if systemctl is-enabled --quiet wayland-tap-fix 2>/dev/null; then
    echo "Disabling service..."
    systemctl disable wayland-tap-fix
fi

# Remove files
if [ -f "$SERVICE_FILE" ]; then
    echo "Removing service file..."
    rm "$SERVICE_FILE"
    systemctl daemon-reload
fi

if [ -d "$INSTALL_DIR" ]; then
    echo "Removing install directory..."
    rm -rf "$INSTALL_DIR"
fi

echo ""
echo "✅ Uninstall complete!"
