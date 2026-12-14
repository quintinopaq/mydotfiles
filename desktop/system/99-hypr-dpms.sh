#!/bin/bash
if [ "$1" = "post" ]; then
    (
        sleep 2
        UID_USER=$(id -u paqarch)
        export XDG_RUNTIME_DIR="/run/user/$UID_USER"
        SIG=$(ls -1t "$XDG_RUNTIME_DIR/hypr/" 2>/dev/null | head -n1)
        if [ -n "$SIG" ]; then
            export HYPRLAND_INSTANCE_SIGNATURE="$SIG"
            su -s /bin/bash paqarch -c "XDG_RUNTIME_DIR=$XDG_RUNTIME_DIR HYPRLAND_INSTANCE_SIGNATURE=$SIG hyprctl dispatch 'hl.dsp.dpms(\"off\")'; sleep 1; XDG_RUNTIME_DIR=$XDG_RUNTIME_DIR HYPRLAND_INSTANCE_SIGNATURE=$SIG hyprctl dispatch 'hl.dsp.dpms(\"on\")'"
        fi
    ) &
fi
