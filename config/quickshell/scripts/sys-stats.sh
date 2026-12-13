#!/usr/bin/env bash
set -euo pipefail

# CPU usage via brief /proc/stat delta
read -r _ u1 n1 s1 i1 w1 q1 sq1 st1 _ < /proc/stat
t1=$((u1 + n1 + s1 + i1 + w1 + q1 + sq1 + st1))
id1=$((i1 + w1))
sleep 0.15
read -r _ u2 n2 s2 i2 w2 q2 sq2 st2 _ < /proc/stat
t2=$((u2 + n2 + s2 + i2 + w2 + q2 + sq2 + st2))
id2=$((i2 + w2))
dt=$((t2 - t1))
did=$((id2 - id1))
cpu_pct=$(( dt > 0 ? (100 * (dt - did)) / dt : 0 ))

# CPU package temperature
cpu_temp=0
if [[ -r /sys/class/thermal/thermal_zone0/temp ]]; then
    raw_t="$(cat /sys/class/thermal/thermal_zone0/temp)"
    cpu_temp=$(( raw_t / 1000 ))
fi

# Memory (GiB)
read -r mem_used mem_total mem_pct <<< "$(awk '
    /^MemTotal:/     { total = $2 }
    /^MemAvailable:/ { avail = $2 }
    END {
        used = total - avail
        printf "%.1f %.1f %d", used/1048576, total/1048576, (total > 0 ? (100*used)/total : 0)
    }
' /proc/meminfo)"

# Disk / (GiB)
read -r disk_used disk_total disk_free disk_pct <<< "$(df -B1 / | awk 'NR==2 {
    printf "%.0f %.0f %.1f %d", $3/1073741824, $2/1073741824, $4/1073741824, ($2 > 0 ? (100*$3)/$2 : 0)
}')"

# NVIDIA RTX 3060
gpu_pct=0
gpu_temp=0
gpu_vram_used="0.0"
gpu_vram_total="12"
gpu_vram_pct=0
gpu_power="0"
if command -v nvidia-smi >/dev/null 2>&1; then
    line="$(nvidia-smi --query-gpu=utilization.gpu,temperature.gpu,memory.used,memory.total,power.draw --format=csv,noheader,nounits 2>/dev/null | head -n 1 || true)"
    if [[ -n "$line" ]]; then
        IFS=',' read -r g_u g_t g_mu g_mt g_p <<< "$line"
        gpu_pct="${g_u// /}"
        gpu_temp="${g_t// /}"
        mu="${g_mu// /}"
        mt="${g_mt// /}"
        gpu_power="$(awk "BEGIN {printf \"%.0f\", ${g_p// /}}")"
        gpu_vram_used="$(awk "BEGIN {printf \"%.1f\", ${mu}/1024}")"
        gpu_vram_total="$(awk "BEGIN {printf \"%.0f\", ${mt}/1024}")"
        gpu_vram_pct=$(( mt > 0 ? (100 * mu) / mt : 0 ))
    fi
fi

printf '{"cpu_pct":%d,"cpu_temp":%d,"mem_used":"%s","mem_total":"%s","mem_pct":%d,"gpu_pct":%d,"gpu_temp":%d,"gpu_vram_used":"%s","gpu_vram_total":"%s","gpu_vram_pct":%d,"gpu_power":"%s","disk_used":"%s","disk_total":"%s","disk_free":"%s","disk_pct":%d}\n' \
    "$cpu_pct" "$cpu_temp" \
    "$mem_used" "$mem_total" "$mem_pct" \
    "$gpu_pct" "$gpu_temp" "$gpu_vram_used" "$gpu_vram_total" "$gpu_vram_pct" "$gpu_power" \
    "$disk_used" "$disk_total" "$disk_free" "$disk_pct"
