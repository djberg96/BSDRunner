#!/bin/sh
set -eu
root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
scripts="$root/dotfiles/.config/bsdrunner/scripts"
work=$(mktemp -d "${TMPDIR:-/tmp}/bsdrunner-wifi-test.XXXXXXXX")
trap 'rm -rf "$work"' EXIT HUP INT TERM
cp "$scripts/bsdrunner-wifi-decode.sh" "$work/bsdrunner-wifi-decode.sh"
cat > "$work/test.sh" <<'EOF'
#!/bin/sh
ifconfig() {
    printf '%s\n' '0x44616e69656ce28 4e:4f:5c:d4:43:2a 6 54M -55:-96 100 EP RSN'
}
wpa_cli() {
    printf 'bssid / frequency / signal level / flags / ssid\n'
    printf '%s\t%s\t%s\t%s\t%s\n' '4e:4f:5c:d4:43:2a' 2437 -55 '[WPA2-PSK-CCMP][ESS]' 'Daniel\xe2\x80\x99s iPhone'
}
EOF
sed -n '/^scan_networks() {/,/^emit_log_json() {/p' "$scripts/bsdrunner-network-backend.sh" | sed '$d' >> "$work/test.sh"
cat >> "$work/test.sh" <<'EOF'
emit_scan_json wlan0 | jq -e 'length == 1 and .[0].ssid == "Daniel’s iPhone" and .[0].hotspot == true' >/dev/null
EOF
sh "$work/test.sh"

for source in "$scripts/bsdrunner-network-backend.sh" "$root/dotfiles/.config/waybar/scripts/bsdrunner-network.sh"; do
    cat > "$work/status.sh" <<'EOF'
#!/bin/sh
set -eu
ifconfig() {
    [ "${LC_ALL:-}" = C.UTF-8 ] || { printf 'ifconfig did not receive the UTF-8 locale\n' >&2; return 1; }
    printf '\tssid "Daniel’s iPhone" channel 6\n'
}
EOF
    sed -n '/^iface_config() {/,/^is_wireless_iface() {/p' "$source" | sed '$d' >> "$work/status.sh"
    cat >> "$work/status.sh" <<'EOF'
[ "$(ssid_from_config "$(iface_config wlan0)")" = "Daniel’s iPhone" ]
[ "$(ssid_from_config 'ssid 0x4142 channel 6')" = '0x4142' ]
EOF
    sh "$work/status.sh"
done
printf 'Wi-Fi SSID decoding tests passed.\n'
