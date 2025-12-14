#!/bin/bash
#
# Install script for wayland-tap-fix
#

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
INSTALL_DIR="/opt/wayland-tap-fix"
SERVICE_FILE="/etc/systemd/system/wayland-tap-fix.service"

echo "╔══════════════════════════════════════════╗"
echo "║     Wayland Tap-Drag Fixer Installer     ║"
echo "╚══════════════════════════════════════════╝"
echo ""

# Check for root
if [ "$EUID" -ne 0 ]; then
    echo "❌ Please run as root: sudo ./install.sh"
    exit 1
fi

# Check for evtest
if ! command -v evtest &>/dev/null; then
    echo "📦 Installing evtest..."
    if command -v pacman &>/dev/null; then
        pacman -S --noconfirm evtest
    elif command -v apt &>/dev/null; then
        apt install -y evtest
    elif command -v dnf &>/dev/null; then
        dnf install -y evtest
    else
        echo "❌ Please install evtest manually"
        exit 1
    fi
fi

# Install files
echo "📁 Installing to $INSTALL_DIR..."
mkdir -p "$INSTALL_DIR"
cp "$SCRIPT_DIR/tap_drag_fixer.sh" "$INSTALL_DIR/"
chmod +x "$INSTALL_DIR/tap_drag_fixer.sh"

# Get the real user who called sudo
REAL_USER="${SUDO_USER:-$USER}"

# Create service file with correct user
echo "⚙️  Installing systemd service..."
cat > "$SERVICE_FILE" << EOF
[Unit]
Description=Wayland Tap-Drag Fixer (prevents accidental context menu clicks)
After=graphical-session.target
Wants=graphical-session.target

[Service]
Type=simple
ExecStart=$INSTALL_DIR/tap_drag_fixer.sh
Restart=on-failure
RestartSec=5
User=root
Group=root
Environment="SUDO_USER=$REAL_USER"

[Install]
WantedBy=graphical-session.target
EOF

systemctl daemon-reload

echo ""
echo "✅ Installation complete!"
echo ""
echo "╭─────────────────────────────────────────────╮"
echo "│  NEXT STEPS:                                │"
echo "├─────────────────────────────────────────────┤"
echo "│  Test manually first:                       │"
echo "│    sudo $INSTALL_DIR/tap_drag_fixer.sh      │"
echo "│                                             │"
echo "│  Enable as service:                         │"
echo "│    sudo systemctl enable wayland-tap-fix    │"
echo "│    sudo systemctl start wayland-tap-fix     │"
echo "│                                             │"
echo "│  Check status:                              │"
echo "│    sudo systemctl status wayland-tap-fix    │"
echo "│                                             │"
echo "│  View logs:                                 │"
echo "│    journalctl -u wayland-tap-fix -f         │"
echo "╰─────────────────────────────────────────────╯"
echo ""
