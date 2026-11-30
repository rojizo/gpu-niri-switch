#!/usr/bin/env bash
set -euo pipefail

GPU_CONF="$HOME/.config/niri/includes/gpu.conf"
POWER_STATE="/sys/bus/pci/devices/0000:01:00.0/power_state"

get_mode() {
    if grep -qE 'nvidia|renderD129' "$GPU_CONF" 2>/dev/null; then
        echo "nvidia"
    else
        echo "integrated"
    fi
}

case "${1:-status}" in
    status)
        MODE=$(get_mode)
        PSTATE=$(cat "$POWER_STATE" 2>/dev/null || echo "unknown")
        echo "{\"mode\":\"$MODE\",\"power_state\":\"$PSTATE\"}"
        ;;
    integrated)
        cardwire set integrated >/dev/null
        mkdir -p "$(dirname "$GPU_CONF")"
        : > "$GPU_CONF"
        echo "integrated"
        ;;
    nvidia)
        cardwire set hybrid >/dev/null
        mkdir -p "$(dirname "$GPU_CONF")"
        cat << 'KDL' > "$GPU_CONF"
debug {
    render-drm-device "/dev/dri/by-gpu/nvidia"
}
KDL
        echo "nvidia"
        ;;
    toggle)
        if [ "$(get_mode)" = "nvidia" ]; then
            "$0" integrated
        else
            "$0" nvidia
        fi
        ;;
esac
