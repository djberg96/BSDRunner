#!/bin/sh
# Opt-in desktop-session autostart; this does not protect traffic before login.
set -eu
PATH="/usr/local/bin:/usr/local/sbin:/usr/bin:/usr/sbin:/bin:/sbin${PATH:+:$PATH}"
export PATH
state_dir="${HOME}/.config/bsdrunner"
mode_file="$state_dir/wireguard-random-login"
backend="$state_dir/scripts/bsdrunner-wireguard-backend.sh"
if [ "${BSDRUNNER_WG_AUTOSTART_TEST_MODE:-}" = 1 ] && [ "$(id -u)" != 0 ]; then
    state_dir="${BSDRUNNER_WG_AUTOSTART_TEST_DIR:?}"
    mode_file="$state_dir/wireguard-random-login"
    backend="${BSDRUNNER_WG_AUTOSTART_TEST_BACKEND:?}"
    PATH="${BSDRUNNER_WG_AUTOSTART_TEST_PATH:?}:$PATH"
    export PATH
fi
enabled() { [ -f "$mode_file" ] && [ "$(cat "$mode_file" 2>/dev/null)" = on ]; }
report() { if command -v notify-send >/dev/null 2>&1; then notify-send -t 8000 'WireGuard' "$1" >/dev/null 2>&1 || :; fi; }
case "${1:-status}" in
    status) if enabled; then printf '{"ok":true,"enabled":true}\n'; else printf '{"ok":true,"enabled":false}\n'; fi ;;
    enable) mkdir -p "$state_dir"; umask 077; printf 'on\n' > "$mode_file"; printf '{"ok":true,"enabled":true}\n' ;;
    disable) rm -f "$mode_file"; printf '{"ok":true,"enabled":false}\n' ;;
    startup)
        enabled || exit 0
        snapshot="$(sh "$backend" snapshot 2>/dev/null)" || { report 'Automatic connection failed: could not read WireGuard status.'; exit 1; }
        if ! printf '%s\n' "$snapshot" | jq -e '.ok and (.interfaces | type == "string")' >/dev/null 2>&1; then report 'Automatic connection failed: WireGuard status is unavailable.'; exit 1; fi
        [ "$(printf '%s\n' "$snapshot" | jq -r '.interfaces')" = '' ] || exit 0
        tries=0
        until route -n get default >/dev/null 2>&1; do
            tries=$((tries + 1))
            if [ "$tries" -ge 30 ]; then report 'Automatic connection failed: no default network route.'; exit 1; fi
            sleep 2
        done
        enabled || exit 0
        if result="$(sh "$backend" random-connect 2>/dev/null)"; then
            profile="$(printf '%s\n' "$result" | jq -r '.profile // "profile"')"
            report "Started $profile. Check its handshake to confirm the VPN connection."
        else
            message="$(printf '%s\n' "$result" | jq -r '.message // "Unable to start a profile."' 2>/dev/null || printf 'Unable to start a profile.')"
            report "Automatic connection failed: $message"
            exit 1
        fi ;;
    *) exit 1 ;;
esac
