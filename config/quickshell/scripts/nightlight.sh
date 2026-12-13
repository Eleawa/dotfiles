#!/usr/bin/env bash
set -euo pipefail

TEMP="${NIGHTLIGHT_TEMP:-4200}"
ACTION="${1:-status}"

is_on() {
    pgrep -x hyprsunset >/dev/null 2>&1
}

case "$ACTION" in
    status)
        if is_on; then echo "on"; else echo "off"; fi
        ;;
    toggle)
        if is_on; then
            pkill -x hyprsunset 2>/dev/null || true
            echo "off"
        else
            if command -v hyprsunset >/dev/null 2>&1; then
                hyprctl dispatch "hl.dsp.exec_cmd(\"hyprsunset -t ${TEMP}\")" >/dev/null 2>&1 \
                    || nohup hyprsunset -t "$TEMP" >/dev/null 2>&1 &
                echo "on"
            else
                echo "off"
            fi
        fi
        ;;
    on)
        if ! is_on && command -v hyprsunset >/dev/null 2>&1; then
            hyprctl dispatch "hl.dsp.exec_cmd(\"hyprsunset -t ${TEMP}\")" >/dev/null 2>&1 \
                || nohup hyprsunset -t "$TEMP" >/dev/null 2>&1 &
        fi
        echo "on"
        ;;
    off)
        pkill -x hyprsunset 2>/dev/null || true
        echo "off"
        ;;
esac
