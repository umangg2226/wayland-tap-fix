# Wayland Tap-Drag Fixer

**Fixes the annoying accidental menu item clicks when opening context menus via two-finger tap on Wayland/GNOME.**

## The Problem

When you two-finger tap on a touchpad to open a context menu:
1. libinput's **tap-to-drag** feature remains active
2. If you lift your finger while hovering over a menu item → **accidental click!**
3. This causes frustrating unintended actions

## The Solution

This script watches for two-finger taps and immediately toggles the **tap-and-drag** setting off/on via dconf, which breaks libinput's tap-to-drag state machine. The result: you can safely lift your finger after opening a context menu without accidentally clicking a menu item.

## Requirements

- **GNOME** on **Wayland** (tested on GNOME 47-49)
- **libinput** touchpad driver
- **evtest** for reading touchpad events
- **dconf** (included with GNOME)

## Quick Start

```bash
# Install evtest
sudo pacman -S evtest        # Arch/Manjaro
# sudo apt install evtest    # Ubuntu/Debian
# sudo dnf install evtest    # Fedora

# Clone and test
git clone https://github.com/umang2226/wayland-tap-fix.git
cd wayland-tap-fix
sudo ./tap_drag_fixer.sh

# If auto-detection fails, specify your touchpad device:
sudo ./tap_drag_fixer.sh /dev/input/event12
```

## Installation (as systemd service)

### Step 1: Install Prerequisites

```bash
# For Arch/Manjaro:
sudo pacman -S evtest

# For Ubuntu/Debian:
sudo apt install evtest

# For Fedora:
sudo dnf install evtest
```

### Step 2: Clone the Repository

```bash
git clone https://github.com/umang2226/wayland-tap-fix.git
cd wayland-tap-fix
```

### Step 3: Test Manually (Recommended)

Before installing as a service, verify it works:

```bash
sudo ./tap_drag_fixer.sh
```

Try a two-finger tap to open a context menu. If it works, press `Ctrl+C` to stop.

### Step 4: Run the Install Script

```bash
sudo ./install.sh
```

This copies files to `/opt/wayland-tap-fix/` and creates the systemd service.

### Step 5: Enable on Boot & Start

```bash
# Enable to start automatically on boot
sudo systemctl enable wayland-tap-fix

# Start the service now
sudo systemctl start wayland-tap-fix

# Verify it's running
sudo systemctl status wayland-tap-fix
```

You should see `Active: active (running)` in the output.

## Finding Your Touchpad Device

If auto-detection doesn't work, find your touchpad manually:

```bash
# Method 1: List all input devices
sudo evtest --list-devices

# Method 2: Check /proc
cat /proc/bus/input/devices | grep -A5 -i touchpad

# Method 3: Test each device
sudo evtest /dev/input/event12  # Try different numbers
```

Your touchpad will show `BTN_TOOL_FINGER`, `BTN_TOOL_DOUBLETAP` events when you touch it.

## Configuration

Edit `tap_drag_fixer.sh` to adjust:

```bash
DELAY_BEFORE_TOGGLE=0.005  # Seconds to wait after tap (default: 5ms)
```

Increase the delay if context menus aren't opening; decrease if accidental clicks still happen.

## How It Works

```
┌─────────────────────────────────────────────────────────────┐
│                    Two-Finger Tap Flow                       │
├─────────────────────────────────────────────────────────────┤
│                                                              │
│  1. User does two-finger tap on touchpad                    │
│                    ↓                                         │
│  2. evtest sees: BTN_TOOL_DOUBLETAP value=1  ← We trigger   │
│                    ↓                                         │
│  3. Script disables tap-and-drag via dconf                  │
│                    ↓                                         │
│  4. libinput sends right-click → Context menu opens         │
│                    ↓                                         │
│  5. After 250ms, script re-enables tap-and-drag             │
│                    ↓                                         │
│  6. User can safely lift finger without accidental click!   │
│                                                              │
└─────────────────────────────────────────────────────────────┘
```

## Uninstall

```bash
sudo ./uninstall.sh
```

Or manually:

```bash
sudo systemctl stop wayland-tap-fix
sudo systemctl disable wayland-tap-fix
sudo rm /etc/systemd/system/wayland-tap-fix.service
sudo rm -rf /opt/wayland-tap-fix
sudo systemctl daemon-reload
```

## Troubleshooting

### Service not starting after reboot

If the service shows `inactive (dead)` after reboot, check your service file is using the correct target:

```bash
# Check the current configuration
cat /etc/systemd/system/wayland-tap-fix.service | grep -E "After|WantedBy"
```

It should show:
```
After=graphical.target
WantedBy=graphical.target
```

**Not** `graphical-session.target` or `multi-user.target`. If incorrect, reinstall:

```bash
sudo ./install.sh
sudo systemctl daemon-reload
sudo systemctl reenable wayland-tap-fix
sudo systemctl start wayland-tap-fix
```

### Service not starting (general)
```bash
# Check logs
journalctl -u wayland-tap-fix -f

# Test manually first
sudo /opt/wayland-tap-fix/tap_drag_fixer.sh
```

### Permission denied
Make sure you're running with `sudo`. The script needs root to read `/dev/input/event*`.

### Context menu not opening
Increase the delay in the script:
```bash
DELAY_BEFORE_TOGGLE=0.02  # Try 20ms
```

### Wrong device detected
Specify the device manually:
```bash
sudo ./tap_drag_fixer.sh /dev/input/eventX
```

### Device path changes after reboot
The `/dev/input/event*` numbers can change. Use auto-detection (default) or create a udev rule for a stable path.

## Why not just disable tap-to-drag?

You could, but tap-to-drag is actually useful for dragging files, selecting text, etc. This solution keeps tap-to-drag working normally while only disabling it momentarily after a right-click gesture.

## Alternative Approaches Tried

| Approach | Result |
|----------|--------|
| GNOME Shell extension + GSettings | ❌ Too slow, settings don't apply instantly |
| Python evdev device grab | ❌ Works at wrong level, libinput still processes |
| **Bash + evtest + dconf toggle** | ✅ **Works!** Fast enough to break state machine |

## License

MIT License - Do whatever you want with it!

## Credits

Developed with the help of Claude (Anthropic) and Gemini (Google) during late-night debugging sessions. 🌙
