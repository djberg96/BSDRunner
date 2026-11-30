#!/bin/sh
# Opt in only where the display key is confirmed as IBM event 0x07.
set -efu
PATH="${BSDRUNNER_DISPLAY_WATCH_PATH:-/usr/local/bin:/usr/local/sbin:/usr/bin:/usr/sbin:/bin:/sbin${PATH:+:$PATH}}"
case "${1:-}" in
    --events)
        while IFS= read -r event; do
            system=no subsystem=no notify=no
            for field in $event; do
                case "$field" in
                    '!system=ACPI') system=yes ;;
                    'subsystem=IBM') subsystem=yes ;;
                    'notify=0x07') notify=yes ;;
                esac
            done
            if [ "$system" = yes ] && [ "$subsystem" = yes ] && [ "$notify" = yes ]; then
                if ps ax -o stat= -o comm= | awk '$1 !~ /^Z/ && $2 == "hyprlock" {found=1} END {exit found ? 0 : 1}'; then
                    continue
                fi
                sh "${BSDRUNNER_DISPLAY_LAUNCHER:-$HOME/.config/bsdrunner/scripts/bsdrunner-display-mode.sh}" || true
            fi
        done
        ;;
    --watch)
        while :; do
            nc -U /var/run/devd.pipe | sh "$0" --events || true
            sleep 2
        done
        ;;
    '') exec lockf -t 0 "${TMPDIR:-/tmp}/bsdrunner-thinkpad-display-$(id -u).lock" sh "$0" --watch ;;
    *) exit 2 ;;
esac
