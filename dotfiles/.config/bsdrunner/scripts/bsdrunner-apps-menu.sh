#!/bin/sh

set -eu
PATH="/usr/local/bin:/usr/local/sbin:/usr/bin:/usr/sbin:/bin:/sbin${PATH:+:$PATH}"

if command -v qs >/dev/null 2>&1; then
    shell=qs
else
    shell=quickshell
fi

config_name=bsdrunner-apps
export BSDRUNNER_APPS_START_HIDDEN=1
if [ -n "${XDG_RUNTIME_DIR:-}" ] && [ -n "${WAYLAND_DISPLAY:-}" ]; then
    export BSDRUNNER_APPS_SOCKET="$XDG_RUNTIME_DIR/bsdrunner-apps-${WAYLAND_DISPLAY##*/}.sock"
fi

if [ "${1:-}" = "--preload" ]; then
    exec "$shell" -n -c "$config_name"
fi

toggle_menu() {
    # Use the FreeBSD base system client to avoid loading Qt for a single click.
    if [ -S "${BSDRUNNER_APPS_SOCKET:-}" ] && command -v nc >/dev/null 2>&1; then
        printf 'toggle\n' | nc -N -U "$BSDRUNNER_APPS_SOCKET" && return 0
    fi
    "$shell" -c "$config_name" ipc call apps toggle
}

if toggle_menu >/dev/null 2>&1; then
    exit 0
fi

# Also support sessions started without preloading, or after a menu process exits.
"$shell" -n -d -c "$config_name"
toggle_menu
