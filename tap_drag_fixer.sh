#!/bin/bash
#
# Tap-Drag Fixer for Wayland/GNOME
#
# Fixes the annoying libinput tap-to-drag behavior that causes accidental
# menu item clicks when opening context menus via two-finger tap on touchpad.
#
# How it works:
# 1. Watches for two-finger tap release events using evtest
# 2. Immediately toggles touchpad off/on via dconf
# 3. This breaks libinput's tap-to-drag state machine
#
# Usage: sudo ./tap_drag_fixer.sh [/dev/input/eventX]
#
# Author: umang2226
# License: MIT
#

set -euo pipefail

# Configuration
DEVICE="${1:-}"
DELAY_BEFORE_TOGGLE=0.005  # Seconds to wait after tap before toggling (5ms)

# Auto-detect user info when running as root
REAL_USER="${SUDO_USER:-$USER}"
REAL_UID=$(id -u "$REAL_USER")
DBUS_ADDR="unix:path=/run/user/$REAL_UID/bus"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

log() {
    echo -e "[TapDragFixer] $(date +%H:%M:%S.%3N) $1"
}

log_info() {
    echo -e "${GREEN}[TapDragFixer]${NC} $1"
}

log_warn() {
    echo -e "${YELLOW}[TapDragFixer]${NC} $1"
}

log_error() {
    echo -e "${RED}[TapDragFixer]${NC} $1"
}

# Find touchpad device automatically
find_touchpad() {
    for event in /dev/input/event*; do
        if [ -e "$event" ]; then
            name=$(cat "/sys/class/input/$(basename "$event")/device/name" 2>/dev/null || true)
            if echo "$name" | grep -qi "touchpad\|trackpad"; then
                echo "$event"
                return 0
            fi
        fi
    done
    return 1
}

# Validate device
validate_device() {
    if [ ! -e "$DEVICE" ]; then
        log_error "Device not found: $DEVICE"
        exit 1
    fi
    
    if [ ! -r "$DEVICE" ]; then
        log_error "Cannot read device. Are you running as root?"
        exit 1
    fi
}

# Toggle touchpad to break tap-to-drag state
break_tap_drag() {
    sudo -u "$REAL_USER" DBUS_SESSION_BUS_ADDRESS="$DBUS_ADDR" \
        bash -c 'dconf write /org/gnome/desktop/peripherals/touchpad/send-events "'"'"'disabled'"'"'" && \
                 dconf write /org/gnome/desktop/peripherals/touchpad/send-events "'"'"'enabled'"'"'"' &
    log "Touchpad toggled"
}

# Cleanup on exit
cleanup() {
    log_info "Stopped"
    exit 0
}

trap cleanup INT TERM

# Main
main() {
    # Check for evtest
    if ! command -v evtest &>/dev/null; then
        log_error "evtest not found. Install it with: sudo pacman -S evtest"
        exit 1
    fi
    
    # Auto-detect device if not specified
    if [ -z "$DEVICE" ]; then
        log_info "Auto-detecting touchpad..."
        DEVICE=$(find_touchpad) || {
            log_error "Could not auto-detect touchpad device."
            log_error "Please specify device: $0 /dev/input/eventX"
            log_error ""
            log_error "Available devices:"
            evtest --list-devices 2>/dev/null || cat /proc/bus/input/devices
            exit 1
        }
    fi
    
    validate_device
    
    log_info "Device: $DEVICE"
    log_info "User: $REAL_USER (uid=$REAL_UID)"
    log_info "Watching for two-finger taps... (Ctrl+C to stop)"
    echo ""
    
    # Main event loop
    evtest "$DEVICE" 2>/dev/null | while read -r line; do
        # Detect two-finger tap release
        if echo "$line" | grep -q "BTN_TOOL_DOUBLETAP.*value 0"; then
            log ">>> Two-finger tap released <<<"
            sleep "$DELAY_BEFORE_TOGGLE"
            break_tap_drag
        fi
    done
}

main "$@"
