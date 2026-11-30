#!/bin/sh
# Select a saved hotspot temporarily and restore the previous network on F11.
set -efu
PATH="${BSDRUNNER_HOTSPOT_PATH:-/usr/local/bin:/usr/local/sbin:/usr/bin:/usr/sbin:/bin:/sbin${PATH:+:$PATH}}"
config="${BSDRUNNER_HOTSPOT_CONFIG:-$HOME/.config/bsdrunner/hotspot.json}"
state_dir="${BSDRUNNER_HOTSPOT_STATE_DIR:-${XDG_STATE_HOME:-$HOME/.local/state}/bsdrunner/hotspot}"
state="$state_dir/restore.json"
umask 077
notify() { notify-send -t 7000 'iPhone hotspot' "$1" >/dev/null 2>&1 || true; }
fail() { printf '%s\n' "$1" >&2; notify "$1"; exit 1; }
privileged() { if [ "$(id -u)" -eq 0 ]; then "$@"; else mdo "$@"; fi; }
action=${1:-}
case "$action" in connect|restore) ;; *) fail 'Unknown hotspot action.' ;; esac
mkdir -p "$state_dir"
if [ "${2:-}" != --locked ]; then
    exec lockf -t 0 "$state_dir/lock" sh "$0" "$action" --locked
fi
iface=$(ifconfig -g wlan -l 2>/dev/null | awk '{print $1}')
case "$iface" in ''|*[!A-Za-z0-9_.:-]*) fail 'No valid Wi-Fi interface found.' ;; esac
network_list() {
    wpa_cli -i "$iface" list_networks | sh "$(dirname "$0")/bsdrunner-wifi-decode.sh" | jq -Rn '[inputs | split("\t") | select(length >= 4 and (.[0] | test("^[0-9]+$"))) | {id:.[0], ssid:.[1], bssid:.[2], flags:.[3]}]'
}
current_id() { wpa_cli -i "$iface" status | awk -F= '$1 == "id" {print $2; exit}'; }
current_bssid() { wpa_cli -i "$iface" status | awk -F= '$1 == "bssid" {print tolower($2); exit}'; }
valid_bssid() { printf '%s\n' "$1" | awk '/^([[:xdigit:]][[:xdigit:]]:){5}[[:xdigit:]][[:xdigit:]]$/ { valid=1 } END { exit !valid }'; }
set_bssid() { [ "$(privileged wpa_cli -i "$iface" set_network "$1" bssid "$2" 2>/dev/null)" = OK ]; }
selected() { [ "$(privileged wpa_cli -i "$iface" select_network "$1" 2>/dev/null)" = OK ]; }
wait_for() {
    attempts=0
    while [ "$attempts" -lt "${BSDRUNNER_HOTSPOT_WAIT_SECONDS:-25}" ]; do
        status=$(wpa_cli -i "$iface" status 2>/dev/null || true)
        id=$(printf '%s\n' "$status" | awk -F= '$1 == "id" {print $2; exit}')
        phase=$(printf '%s\n' "$status" | awk -F= '$1 == "wpa_state" {print $2; exit}')
        bssid=$(printf '%s\n' "$status" | awk -F= '$1 == "bssid" {print tolower($2); exit}')
        [ "$id" = "$1" ] && [ "$phase" = COMPLETED ] && { [ -z "${2:-}" ] || [ "$bssid" = "$2" ]; } && return 0
        attempts=$((attempts + 1))
        sleep 1
    done
    return 1
}
refresh_dhcp() { privileged service dhclient restart "$iface" >/dev/null 2>&1; }
restore_previous() {
    previous_id=$(jq -er '.previous.id' "$state") || return 1
    previous_ssid=$(jq -er '.previous.ssid' "$state") || return 1
    snapshot_iface=$(jq -er '.iface' "$state") || return 1
    [ "$snapshot_iface" = "$iface" ] || return 1
    networks=$(network_list) || return 1
    printf '%s' "$networks" | jq -e --arg id "$previous_id" --arg ssid "$previous_ssid" 'any(.[]; .id == $id and .ssid == $ssid)' >/dev/null || return 1
    previous_ap=$(jq -r '.previous_ap // ""' "$state") || return 1
    original_bssid=$(jq -r '.previous.bssid // "any"' "$state") || return 1
    case "$original_bssid" in any|'') original_bssid=any ;; *) valid_bssid "$original_bssid" || return 1 ;; esac
    restored=no
    if valid_bssid "$previous_ap" && set_bssid "$previous_id" "$previous_ap"; then
        if selected "$previous_id" && wait_for "$previous_id" "$previous_ap"; then
            restored=yes
        fi
        set_bssid "$previous_id" "$original_bssid" || return 1
    fi
    if [ "$restored" = no ]; then
        selected "$previous_id" || return 1
        wait_for "$previous_id" || return 1
    fi
    refresh_dhcp || return 1
    # Restore only profiles that were enabled before select_network disabled them.
    jq -c '.enabled[]' "$state" | while IFS= read -r entry; do
        id=$(printf '%s' "$entry" | jq -r '.id')
        saved_ssid=$(printf '%s' "$entry" | jq -r '.ssid')
        case "$id" in ''|*[!0-9]*) continue ;; esac
        if [ "$id" != "$previous_id" ] && printf '%s' "$networks" | jq -e --arg id "$id" --arg ssid "$saved_ssid" 'any(.[]; .id == $id and .ssid == $ssid)' >/dev/null; then
            privileged wpa_cli -i "$iface" enable_network "$id" >/dev/null 2>&1 || true
        fi
    done
    rm -f "$state"
}
if [ "$action" = connect ]; then
    [ -f "$config" ] || fail 'Set a hotspot network name first.'
    ssid=$(jq -er '.ssid | select(type == "string" and length > 0)' "$config") || fail 'The hotspot network name is invalid.'
    networks=$(network_list) || fail 'Could not read saved Wi-Fi networks.'
    target=$(printf '%s' "$networks" | jq -r --arg ssid "$ssid" '[.[] | select(.ssid == $ssid) | .id] | first // empty')
    [ -n "$target" ] || fail 'Save the iPhone hotspot in Wi-Fi settings first.'
    current=$(current_id)
    [ "$current" != "$target" ] || { notify 'Already connected to the hotspot.'; exit 0; }
    [ ! -f "$state" ] || fail 'A previous hotspot session is pending; press F11 first.'
    previous=$(printf '%s' "$networks" | jq -c --arg id "$current" '[.[] | select(.id == $id)] | first // empty')
    [ -n "$previous" ] || fail 'Connect to your usual Wi-Fi before switching to the hotspot.'
    previous_ap=$(current_bssid || true)
    valid_bssid "$previous_ap" || previous_ap=''
    tmp=$(mktemp "$state_dir/restore.XXXXXXXX")
    trap 'rm -f "$tmp"' EXIT HUP INT TERM
    printf '%s' "$networks" | jq --arg iface "$iface" --arg target "$target" --arg previous_ap "$previous_ap" --argjson previous "$previous" '{iface:$iface,target:$target,previous:$previous,previous_ap:$previous_ap,enabled:[.[] | select(.flags | contains("[DISABLED]") | not) | {id,ssid}]}' > "$tmp"
    mv "$tmp" "$state"
    trap - EXIT HUP INT TERM
    notify 'Connecting to the iPhone hotspot; your network will briefly disconnect.'
    if ! selected "$target" || ! wait_for "$target" || ! refresh_dhcp; then
        if restore_previous; then fail 'Could not connect to the hotspot; the previous network was restored.'; fi
        fail 'Could not connect or restore the previous network. Press F11 to retry.'
    fi
    notify 'Connected to the iPhone hotspot. Press F11 to restore the previous network.'
else
    [ -f "$state" ] || { notify 'There is no previous hotspot session to restore.'; exit 0; }
    target=$(jq -er '.target' "$state") || fail 'The saved network state is invalid.'
    previous_id=$(jq -er '.previous.id' "$state") || fail 'The saved network state is invalid.'
    current=$(current_id)
    if [ -n "$current" ] && [ "$current" != "$target" ] && [ "$current" != "$previous_id" ]; then
        fail 'Wi-Fi has changed since the hotspot was selected; no network was changed.'
    fi
    notify 'Restoring the previous Wi-Fi network.'
    restore_previous || fail 'Could not restore the previous network. Press F11 to retry.'
    notify 'Previous Wi-Fi network restored.'
fi
