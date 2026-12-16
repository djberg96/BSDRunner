#!/bin/sh
# Session-only PF policy controller. A marker remains after a partial failure.
set -eu
PATH="/usr/local/bin:/usr/local/sbin:/usr/bin:/usr/sbin:/bin:/sbin${PATH:+:$PATH}"
profile_dir="${HOME}/.config/bsdrunner/pf"
script_dir="${HOME}/.config/bsdrunner/scripts"
marker=/var/run/bsdrunner-killswitch
pf_config=/etc/pf.conf
manifest=/usr/local/etc/bsdrunner/blackship.toml
if [ "$(id -u)" != 0 ] && [ "${BSDRUNNER_KS_TEST_MODE:-}" = 1 ]; then
    profile_dir="${BSDRUNNER_KS_TEST_PROFILE_DIR:?}"
    script_dir="${BSDRUNNER_KS_TEST_SCRIPT_DIR:?}"
    marker="${BSDRUNNER_KS_TEST_MARKER:?}"
    pf_config="${BSDRUNNER_KS_TEST_PF_CONFIG:?}"
    manifest="${BSDRUNNER_KS_TEST_MANIFEST:?}"
    PATH="${BSDRUNNER_KS_TEST_PATH:?}:$PATH"
fi
export PATH
result() { jq -cn --argjson ok "$1" --arg message "$2" '{ok:$ok,message:$message}'; }
fail() { result false "$1"; exit 1; }
pf_enabled() { pfctl -si 2>/dev/null | grep -q '^Status: Enabled'; }
valid_marker() { [ -d "$marker" ] && [ ! -L "$marker" ] && [ -f "$marker/session" ] && [ ! -L "$marker/session" ]; }

# Save only static kernel rule text, not counters or state entries. Interface
# skip flags are included so a later skip on the uplink cannot look protected.
fingerprint() {
    pfctl -sr 2>/dev/null || return 1
    pfctl -sn 2>/dev/null || return 1
    interfaces=$(pfctl -v -s Interfaces 2>/dev/null) || return 1
    printf '%s\n' "$interfaces" | awk '/\(skip\)/ {print}' | LC_ALL=C sort
}
verify_live() {
    pf_enabled || return 1
    rules=$(pfctl -sr 2>/dev/null) || return 1
    nat=$(pfctl -sn 2>/dev/null) || return 1
    printf '%s\n' "$rules" | grep -q 'label "bsdrunner_killswitch_endpoint"' || return 1
    printf '%s\n' "$rules" | grep -q 'label "bsdrunner_killswitch_block"' || return 1
    printf '%s\n' "$rules" | grep -q 'label "bsdrunner_killswitch_block_in"' || return 1
    printf '%s\n' "$rules" | awk '
      NR == 1 && $0 !~ /label "bsdrunner_killswitch_endpoint"/ {exit 1}
      /label "bsdrunner_killswitch_block"/ {out=NR}
      /label "bsdrunner_killswitch_peer_in"/ {peer=NR}
      /label "bsdrunner_killswitch_block_in"/ {inbound=NR}
      END {if (!out || !peer || !inbound || out >= peer || peer >= inbound) exit 1}
    ' || return 1
    if ! printf '%s\n' "$rules" | awk '
      /^pass / && $0 !~ /keep state \([^)]*if-bound([, )])/ {bad=1}
      END {exit bad ? 1 : 0}
    '; then return 1; fi
    if printf '%s\n' "$rules" | grep -q '^anchor '; then return 1; fi
    if printf '%s\n' "$nat" | grep -Eq '^rdr pass |^rdr-anchor '; then return 1; fi
    interface_info=$(pfctl -v -s Interfaces 2>/dev/null) || return 1
    skips=$(printf '%s\n' "$interface_info" | awk '/\(skip\)/ {print $1}')
    for item in $skips; do
        case "$item" in lo0) ;; *) return 1 ;; esac
    done
    [ -f "$marker/fingerprint" ] || return 1
    current=$(fingerprint) || return 1
    current=$(printf '%s\n' "$current" | cksum)
    [ "$current" = "$(cat "$marker/fingerprint")" ]
}
status() {
    if [ ! -e "$marker/session" ] && [ ! -L "$marker/session" ]; then
        jq -cn '{ok:true,state:"off",message:"Kill switch is off."}'
    elif valid_marker && [ -f "$marker/ready" ] && verify_live; then
        name=$(cat "$marker/interface")
        jq -cn --arg name "$name" '{ok:true,state:"armed",interface:$name,message:"Kill switch rules verified at the last check."}'
    else
        jq -cn '{ok:true,state:"degraded",message:"Kill switch protection cannot be verified. Recover or disable it before relying on the VPN."}'
    fi
}
enable() {
    name="${1:-}"
    [ ! -e "$marker/session" ] && [ ! -L "$marker/session" ] || fail 'A kill-switch session already exists; recover or disable it first.'
    if [ -e "$marker" ] || [ -L "$marker" ]; then
        [ -d "$marker" ] && [ ! -L "$marker" ] && rmdir "$marker" 2>/dev/null || fail 'An unexpected kill-switch session directory exists.'
    fi
    pf_enabled || fail 'PF must already be enabled.'
    [ -f "$profile_dir/profile.conf" ] || fail 'The managed firewall profile is unavailable.'
    params=$(sh "$script_dir/bsdrunner-wireguard-backend.sh" _killswitch-params "$name") || fail 'The WireGuard profile is unavailable or unsupported.'
    address=$(printf '%s\n' "$params" | jq -r '.address')
    port=$(printf '%s\n' "$params" | jq -r '.port')
    interfaces=$(wg show interfaces 2>/dev/null) || fail 'Unable to inspect WireGuard interfaces.'
    for item in $interfaces; do [ "$item" = "$name" ] || fail 'Disconnect other WireGuard interfaces first.'; done
    if ifconfig "$name" >/dev/null 2>&1; then
        case " $interfaces " in *" $name "*) ;; *) fail 'The selected interface name is already in use.' ;; esac
    fi
    temp=$(mktemp -d /tmp/bsdrunner-killswitch.XXXXXXXX) || fail 'Could not stage the firewall policy.'
    trap 'rm -rf "$temp"' EXIT HUP INT TERM
    umask 077
    sh "$script_dir/bsdrunner-pf-profile.sh" "$profile_dir/profile.conf" > "$temp/base" || fail 'Could not render the managed firewall profile.'
    cmp -s "$temp/base" "$pf_config" || fail 'The installed PF configuration does not match the current managed profile. Apply it first.'
    sh "$script_dir/bsdrunner-pf-killswitch-profile.sh" "$temp/base" "$name" "$address" "$port" > "$temp/protected" || fail 'The profile or endpoint is not supported for the kill switch.'
    pfctl -n -f "$temp/protected" >/dev/null 2>&1 || fail 'The generated kill-switch rules did not validate.'
    mkdir -m 755 "$marker" || fail 'Could not reserve the kill-switch session.'
    if ! cp "$temp/base" "$marker/baseline" || ! cp "$temp/protected" "$marker/protected" || ! printf '%s\n' "$name" > "$marker/interface" || ! : > "$marker/session"; then
        rm -rf "$marker"
        fail 'Could not stage recovery information; the firewall was not changed.'
    fi
    if ! pfctl -f "$marker/protected" >/dev/null 2>&1; then fail 'Loading the restricted policy failed. The session needs recovery; protection is not verified.'; fi
    if ! pfctl -F states >/dev/null 2>&1; then fail 'The policy loaded, but existing states could not be cleared. Protection is not verified; recover the session.'; fi
    fingerprint > "$temp/fingerprint-input" || fail 'Unable to inspect loaded rules. The session needs recovery.'
    cksum < "$temp/fingerprint-input" > "$marker/fingerprint"
    if ! verify_live; then fail 'The loaded policy could not be verified. The session needs recovery.'; fi
    : > "$marker/ready"
    result true 'Kill switch armed. Existing connections were cleared; protection remains until explicitly disabled.'
}
disable() {
    valid_marker && [ -f "$marker/baseline" ] || fail 'No recoverable kill-switch session exists.'
    rm -f "$marker/ready"
    pfctl -n -f "$marker/baseline" >/dev/null 2>&1 || fail 'The saved firewall profile no longer validates. Manual recovery is required.'
    pfctl -f "$marker/baseline" >/dev/null 2>&1 || fail 'Could not restore the saved firewall profile. The session remains in recovery.'
    if [ -r "$manifest" ] && command -v blackship >/dev/null 2>&1; then
        blackship --config "$manifest" --non-interactive setup >/dev/null 2>&1 || fail 'Firewall restored, but Blackship anchors could not be restored. Protection is no longer active; retry recovery.'
    fi
    rm -rf "$marker"
    if pf_enabled; then
        result true 'Kill switch disabled and the saved firewall profile restored. Traffic may use the normal network.'
    else
        result true 'Kill switch disabled and the saved profile loaded, but PF is disabled. Traffic may use the normal network.'
    fi
}

action="${1:-snapshot}"; shift || :
case "$action" in
    snapshot|enable|disable)
        mkdir -p "$profile_dir"
        exec lockf -k -t 15 "$profile_dir/firewall.lock" mdo -- sh "$0" "_$action" "$@"
        ;;
    _snapshot) status ;;
    _enable) enable "${1:-}" ;;
    _disable) disable ;;
    *) fail 'Unknown kill-switch action.' ;;
esac
