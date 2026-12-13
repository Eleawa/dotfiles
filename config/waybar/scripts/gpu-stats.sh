#!/usr/bin/env bash
set -euo pipefail

if ! command -v nvidia-smi >/dev/null 2>&1; then
    printf '{"text":"󰢮","tooltip":"nvidia-smi unavailable","class":"cool"}\n'
    exit 0
fi

line="$(nvidia-smi --query-gpu=utilization.gpu,temperature.gpu,memory.used,memory.total,power.draw --format=csv,noheader,nounits 2>/dev/null | head -n 1 || true)"
if [[ -z "$line" ]]; then
    printf '{"text":"󰢮","tooltip":"GPU unavailable","class":"cool"}\n'
    exit 0
fi

IFS=',' read -r util temp mem_used mem_total power <<< "$line"
util="${util// /}"
temp="${temp// /}"
mem_used="${mem_used// /}"
mem_total="${mem_total// /}"
power="${power// /}"

mem_used_gb="$(awk "BEGIN {printf \"%.1f\", ${mem_used}/1024}")"
mem_total_gb="$(awk "BEGIN {printf \"%.0f\", ${mem_total}/1024}")"

cls="cool"
if (( temp >= 80 )); then
    cls="hot"
fi

tooltip="RTX 3060  ·  ${util}%  ·  ${temp}°C\nVRAM: ${mem_used_gb} / ${mem_total_gb} GiB\nPower: ${power} W\n\nClick to open btop"
printf '{"text":"󰢮","tooltip":"%s","class":"%s"}\n' "$tooltip" "$cls"
