#!/bin/sh
set -eu
PATH="${BSDRUNNER_DISPLAY_PATH:-/usr/local/bin:/usr/local/sbin:/usr/bin:/usr/sbin:/bin:/sbin${PATH:+:$PATH}}"
notify() { notify-send -t 7000 'Display mode' "$1" >/dev/null 2>&1 || true; }
fail() { printf '%s\n' "$1" >&2; notify "$1"; exit 1; }

monitors=$(hyprctl monitors all -j) || fail 'Could not read connected displays.'
internal=$(printf '%s' "$monitors" | jq -r '[.[] | select(.name | test("^(eDP|LVDS|DSI)-")) | .name] | if length == 1 then .[0] else empty end')
external=$(printf '%s' "$monitors" | jq -r '[.[] | select(.name | test("^(eDP|LVDS|DSI)-") | not) | .name] | if length == 1 then .[0] else empty end')
[ -n "$internal" ] || fail 'Could not identify exactly one laptop display.'
[ -n "$external" ] || fail 'Connect one external display to choose a display mode.'
case "$internal$external" in *[!A-Za-z0-9_.:-]*) fail 'Unsupported display name.' ;; esac
mode_overrides="${BSDRUNNER_DISPLAY_MODE_OVERRIDES:-$HOME/.config/bsdrunner/display-mode-overrides.json}"
external_mode=preferred
if [ -f "$mode_overrides" ]; then
    external_mode=$(jq -er --arg output "$external" '.[$output] // "preferred" | select(type == "string")' "$mode_overrides") || fail 'Could not read the display mode override.'
fi
case "$external_mode" in
    preferred|highres|highrr|maxwidth) ;;
    *[!0-9x.@]*|'') fail 'Invalid display mode override.' ;;
esac

case "${1:-}" in
    '')
        choice=$(printf '%s\n' 'Laptop only' 'Duplicate' 'Extend' 'External only' | rofi -dmenu -no-custom -p 'Display mode') || exit 0
        ;;
    --apply) choice=${2:-} ;;
    *) fail 'Unknown display mode request.' ;;
esac

# Enable the target before disabling another display. Clear any old mirror rule.
enable_internal="hl.monitor({ output = \"$internal\", disabled = false, mode = \"preferred\", position = \"auto\", scale = \"auto\", mirror = \"\" })"
enable_external="hl.monitor({ output = \"$external\", disabled = false, mode = \"$external_mode\", position = \"auto\", scale = \"auto\", mirror = \"\" })"
case "$choice" in
    'Laptop only') target=$internal; enable_target=$enable_internal; commands="hl.monitor({ output = \"$external\", disabled = true })" ;;
    'External only') target=$external; enable_target=$enable_external; commands="hl.monitor({ output = \"$internal\", disabled = true })" ;;
    'Extend') commands="$enable_internal; $enable_external" ;;
    'Duplicate') commands="$enable_internal; hl.monitor({ output = \"$external\", disabled = false, mode = \"$external_mode\", position = \"auto\", scale = \"auto\", mirror = \"$internal\" })" ;;
    *) fail 'Unknown display mode.' ;;
esac
case "$choice" in
    'Laptop only'|'External only')
        result=$(hyprctl eval "$enable_target") || fail 'Could not enable the selected display.'
        [ "$result" = ok ] || fail "Could not enable the selected display: $result"
        sleep 1
        hyprctl monitors -j | jq -e --arg target "$target" 'any(.[]; .name == $target and .disabled != true and .width > 0)' >/dev/null || fail 'The selected display did not turn on; the other display was left enabled.'
        ;;
esac
result=$(hyprctl eval "$commands") || fail 'Could not apply the display mode.'
[ "$result" = ok ] || fail "Could not apply the display mode: $result"
case "$choice" in
    'Laptop only'|'External only')
        # If the selected screen is black, restore both without user input.
        confirmation=$(printf '%s\n' 'Keep this display' 'Restore both displays' | timeout 15 rofi -dmenu -no-custom -p 'Keep this display? (15 seconds)') || confirmation=''
        if [ "$confirmation" != 'Keep this display' ]; then
            hyprctl eval "$enable_internal; $enable_external" >/dev/null || fail 'Could not restore both displays.'
            notify 'Both displays restored.'
        fi
        ;;
esac
