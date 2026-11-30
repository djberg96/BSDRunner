#!/bin/sh
# Opt in only where F10 and F11 are confirmed as IBM events 0x18 and 0x19.
set -efu
PATH="${BSDRUNNER_HOTSPOT_WATCH_PATH:-/usr/local/bin:/usr/local/sbin:/usr/bin:/usr/sbin:/bin:/sbin${PATH:+:$PATH}}"
case "${1:-}" in
    --events)
        while IFS= read -r event; do
            system=no subsystem=no action=''
            for field in $event; do
                case "$field" in
                    '!system=ACPI') system=yes ;;
                    'subsystem=IBM') subsystem=yes ;;
                    'notify=0x18') action=connect ;;
                    'notify=0x19') action=restore ;;
                esac
            done
            if [ "$system" = yes ] && [ "$subsystem" = yes ] && [ -n "$action" ]; then
                if ps ax -o stat= -o comm= | awk '$1 !~ /^Z/ && $2 == "hyprlock" {found=1} END {exit found ? 0 : 1}'; then
                    continue
                fi
                case "$action" in
                    connect) prompt='Switch to iPhone hotspot?'; confirm='Connect to iPhone hotspot' ;;
                    restore) prompt='Restore previous Wi-Fi network?'; confirm='Restore previous Wi-Fi' ;;
                esac
                choice=$(printf '%s\n' 'Cancel' "$confirm" | rofi -dmenu -no-custom -p "$prompt") || choice=''
                if [ "$choice" = "$confirm" ]; then
                    sh "${BSDRUNNER_HOTSPOT_SCRIPT:-$HOME/.config/bsdrunner/scripts/bsdrunner-hotspot.sh}" "$action" || true
                fi
            fi
        done
        ;;
    --watch)
        while :; do
            nc -U /var/run/devd.pipe | sh "$0" --events || true
            sleep 2
        done
        ;;
    '') exec lockf -t 0 "${TMPDIR:-/tmp}/bsdrunner-thinkpad-hotspot-$(id -u).lock" sh "$0" --watch ;;
    *) exit 2 ;;
esac
