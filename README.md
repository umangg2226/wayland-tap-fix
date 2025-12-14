# Wayland Tap-Drag Fixer

**Fixes the annoying accidental menu item clicks when opening context menus via two-finger tap on Wayland/GNOME.**

## The Problem

When you two-finger tap on a touchpad to open a context menu:
1. libinput's **tap-to-drag** feature remains active
2. If you lift your finger while hovering over a menu item → **accidental click!**
3. This causes frustrating unintended actions

## The Solution

This script watches for two-finger taps and immediately toggles the touchpad off/on via dconf, which breaks libinput's tap-to-drag state machine. The result: you can safely lift your finger after opening a context menu.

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

```bash
# Run the install script
sudo ./install.sh

# Enable and start the service
sudo systemctl enable wayland-tap-fix
sudo systemctl start wayland-tap-fix

# Check status
sudo systemctl status wayland-tap-fix
```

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
│  2. evtest sees: BTN_TOOL_DOUBLETAP value=1                 │
│                    ↓                                         │
│  3. User lifts fingers                                       │
│                    ↓                                         │
│  4. evtest sees: BTN_TOOL_DOUBLETAP value=0  ← We trigger   │
│                    ↓                                         │
│  5. libinput sends right-click → Context menu opens         │
│                    ↓                                         │
│  6. Script toggles touchpad OFF/ON via dconf                │
│                    ↓                                         │
│  7. Tap-to-drag state machine is BROKEN                     │
│                    ↓                                         │
│  8. User can safely lift finger without accidental click!   │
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

### Service not starting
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

Developed with the help of Claude (Anthropic) during a late-night debugging session. 🌙
