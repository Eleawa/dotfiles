#!/usr/bin/env bash
set -euo pipefail

choice="$(printf '󰌾  Lock\n󰤄  Suspend\n󰍃  Logout\n󰜉  Reboot\n⏻  Shutdown\n' | hyprlauncher -m || true)"

case "$choice" in
    *"Lock")
        hyprlock
        ;;
    *"Suspend")
        systemctl suspend
        ;;
    *"Logout")
        hyprshutdown -t "Logging out..."
        ;;
    *"Reboot")
        hyprshutdown -t "Rebooting..." -p "systemctl reboot"
        ;;
    *"Shutdown")
        hyprshutdown -t "Shutting down..." -p "systemctl poweroff"
        ;;
esac
