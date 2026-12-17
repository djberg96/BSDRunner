#!/bin/sh
set -eu

PATH="/usr/local/bin:/usr/local/sbin:/usr/bin:/usr/sbin:/bin:/sbin${PATH:+:$PATH}"
profile_dir=/usr/local/etc/wireguard
if [ "$(id -u)" != 0 ] && [ "${BSDRUNNER_WG_TEST_MODE:-}" = 1 ]; then
    profile_dir="${BSDRUNNER_WG_TEST_DIR:?}"
    PATH="${BSDRUNNER_WG_TEST_PATH:?}:$PATH"
fi

result() {
    jq -cn --argjson ok "$1" --arg message "$2" '{ok:$ok,message:$message}'
}
fail() { result false "$1"; exit 1; }
valid_name() {
    case "$1" in ''|[!A-Za-z0-9]*|*[!A-Za-z0-9_-]*) return 1 ;; esac
    [ "${#1}" -le 15 ]
}
privileged() {
    [ "$(id -u)" = 0 ] || { [ "${BSDRUNNER_WG_TEST_MODE:-}" = 1 ] && [ -n "${BSDRUNNER_WG_TEST_DIR:-}" ]; }
}
# Accept only the wg-quick fields we support. In particular, never run hooks
# or SaveConfig from a downloaded profile. Values are never echoed to logs.
validate_profile() {
    [ -f "$1" ] && [ ! -L "$1" ] || return 1
    [ "$(wc -c < "$1" | tr -d ' ')" -le 65536 ] || return 1
    LC_ALL=C awk '
      BEGIN { section=""; interface=0; peer=0; private=0; public=0; address=0; allowed=0; bad=0 }
      { sub(/\r$/, ""); sub(/#.*/, ""); gsub(/^[[:space:]]+|[[:space:]]+$/, "") }
      /^$/ { next }
      /^\[Interface\]$/ { section="interface"; interface++; next }
      /^\[Peer\]$/ { section="peer"; peer++; next }
      /^\[/ { bad=1; next }
      {
        pos=index($0,"="); if (!pos) {bad=1; next}
        key=substr($0,1,pos-1); value=substr($0,pos+1)
        gsub(/^[[:space:]]+|[[:space:]]+$/, "", key); gsub(/^[[:space:]]+|[[:space:]]+$/, "", value)
        if (!length(value) || value ~ /[[:cntrl:]]/) {bad=1; next}
        if (section == "interface") {
          if (key == "PrivateKey") {private++; if (value !~ /^[A-Za-z0-9+\/]{43}=$/) bad=1}
          else if (key == "Address") {address++; if (value !~ /^[A-Fa-f0-9:.,\/[:space:]]+$/) bad=1}
          else if (key == "DNS") {if (value !~ /^[A-Za-z0-9:.,_\/-]+([[:space:]]*[A-Za-z0-9:.,_\/-]+)*$/) bad=1}
          else if (key == "MTU") {if (value !~ /^[0-9]+$/) bad=1}
          else bad=1
        } else if (section == "peer") {
          if (key == "PublicKey") {public++; if (value !~ /^[A-Za-z0-9+\/]{43}=$/) bad=1}
          else if (key == "PresharedKey") {if (value !~ /^[A-Za-z0-9+\/]{43}=$/) bad=1}
          else if (key == "AllowedIPs") {allowed++; if (value !~ /^[A-Fa-f0-9:.,\/[:space:]]+$/) bad=1}
          else if (key == "Endpoint") {if (value !~ /^[A-Za-z0-9.:[\]_-]+:[0-9]+$/) bad=1}
          else if (key == "PersistentKeepalive") {if (value !~ /^[0-9]+$/ && value != "off") bad=1}
          else bad=1
        } else bad=1
      }
      END { exit !(interface == 1 && peer == 1 && private == 1 && public == 1 && address >= 1 && allowed >= 1 && !bad) }
    ' "$1"
}
secure_profile() {
    valid_name "$1" || return 1
    file="$profile_dir/$1.conf"
    [ -f "$file" ] && [ ! -L "$file" ] || return 1
    if [ "$(id -u)" = 0 ]; then
        [ "$(stat -f '%u:%Lp' "$file" 2>/dev/null)" = '0:600' ] || return 1
    fi
    validate_profile "$file"
}
snapshot() {
    privileged || fail 'Privilege is required to inspect protected profiles.'
    have_wg=false; have_quick=false
    command -v wg >/dev/null 2>&1 && have_wg=true
    command -v wg-quick >/dev/null 2>&1 && have_quick=true
    interfaces="$(wg show interfaces 2>/dev/null || true)"
    tmp="$(mktemp -d "${TMPDIR:-/tmp}/bsdrunner-wg-status.XXXXXXXX")" || fail 'Unable to collect status.'
    trap 'rm -rf "$tmp"' EXIT HUP INT TERM
    : > "$tmp/profiles"
    for file in "$profile_dir"/*.conf; do
        [ -f "$file" ] || continue
        name="${file##*/}"; name="${name%.conf}"
        valid_name "$name" || continue
        safe=false; secure_profile "$name" && safe=true
        active=false
        case " $interfaces " in *" $name "*) active=true ;; esac
        endpoint=''; handshake=0; received=0; sent=0; routes=''; dns=''
        if [ "$safe" = true ]; then
            routes="$(awk -F= 'tolower($1) ~ /^[[:space:]]*allowedips[[:space:]]*$/ {gsub(/^[[:space:]]+|[[:space:]]+$/, "", $2); print $2; exit}' "$file")"
            dns="$(awk -F= 'tolower($1) ~ /^[[:space:]]*dns[[:space:]]*$/ {gsub(/^[[:space:]]+|[[:space:]]+$/, "", $2); print $2; exit}' "$file")"
        fi
        if [ "$active" = true ]; then
            endpoint="$(wg show "$name" endpoints 2>/dev/null | awk 'NR==1 {print $2}')"
            handshake="$(wg show "$name" latest-handshakes 2>/dev/null | awk 'NR==1 && $2 ~ /^[0-9]+$/ {print $2}')"; handshake="${handshake:-0}"
            stats="$(wg show "$name" transfer 2>/dev/null | awk 'NR==1 && $2 ~ /^[0-9]+$/ && $3 ~ /^[0-9]+$/ {print $2, $3}')"
            if [ -n "$stats" ]; then set -- $stats; received="$1"; sent="$2"; fi
        fi
        jq -cn --arg name "$name" --argjson safe "$safe" --argjson active "$active" --arg endpoint "$endpoint" --argjson handshake "$handshake" --argjson received "$received" --argjson sent "$sent" --arg routes "$routes" --arg dns "$dns" '{name:$name,safe:$safe,active:$active,endpoint:$endpoint,handshake:$handshake,received:$received,sent:$sent,routes:$routes,dns:$dns}' >> "$tmp/profiles"
    done
    profiles="$(jq -sc '.' "$tmp/profiles")"
    resolvers="$(awk '$1=="nameserver" {print $2}' /etc/resolv.conf 2>/dev/null | paste -sd ', ' - || true)"
    jq -cn --argjson profiles "$profiles" --argjson wg "$have_wg" --argjson quick "$have_quick" --arg interfaces "$interfaces" --arg resolvers "$resolvers" '{ok:true,profiles:$profiles,wg:$wg,wg_quick:$quick,interfaces:$interfaces,resolvers:$resolvers}'
}
root_import() {
    privileged || fail 'Privilege is required to import a profile.'
    source_file="${1:-}"; name="${2:-}"
    valid_name "$name" || fail 'Use a profile name of 1–15 letters, digits, underscores, or hyphens, starting with a letter or digit.'
    [ -f "$source_file" ] && [ ! -L "$source_file" ] || fail 'Choose a regular configuration file.'
    if [ ! -e "$profile_dir" ] && [ ! -L "$profile_dir" ]; then
        mkdir -m 700 "$profile_dir" || fail 'Could not create the WireGuard profile directory.'
    fi
    [ -d "$profile_dir" ] && [ ! -L "$profile_dir" ] || fail 'WireGuard profile directory is unavailable.'
    if [ "$(id -u)" = 0 ]; then
        dir_owner_mode="$(stat -f '%u:%Lp' "$profile_dir" 2>/dev/null || true)"
        case "$dir_owner_mode" in 0:700|0:750|0:755) ;; *) fail 'WireGuard profile directory must be root-owned and not writable by other users.' ;; esac
    fi
    [ ! -e "$profile_dir/$name.conf" ] && [ ! -L "$profile_dir/$name.conf" ] || fail 'A profile with that name already exists.'
    temp_dir="$(mktemp -d "${TMPDIR:-/tmp}/bsdrunner-wg-import.XXXXXXXX")" || fail 'Unable to create private import staging.'
    trap 'rm -rf "$temp_dir"' EXIT HUP INT TERM
    umask 077
    cp "$source_file" "$temp_dir/profile.conf" || fail 'Unable to read the selected profile.'
    validate_profile "$temp_dir/profile.conf" || fail 'Profile is invalid or contains unsupported fields or executable hooks. Nothing was imported.'
    # Hard-link publication prevents an existing profile from being overwritten.
    staged="$profile_dir/.bsdrunner-import-$$"
    (set -C; cat "$temp_dir/profile.conf" > "$staged") 2>/dev/null || fail 'Unable to stage the profile.'
    trap 'rm -f "$staged"; rm -rf "$temp_dir"' EXIT HUP INT TERM
    chmod 600 "$staged"
    if ! ln "$staged" "$profile_dir/$name.conf" 2>/dev/null; then fail 'Could not import: the destination may already exist.'; fi
    rm -f "$staged"
    result true "Imported $name. The source file was not removed; protect or delete it separately."
}
root_killswitch_params() {
    privileged || fail 'Privilege is required to inspect the protected profile.'
    name="${1:-}"
    secure_profile "$name" || fail 'The profile is missing, insecure, or contains unsupported options.'
    endpoint="$(awk -F= '
      tolower($1) ~ /^[[:space:]]*endpoint[[:space:]]*$/ {
        value=$2; gsub(/^[[:space:]]+|[[:space:]]+$/, "", value); count++
      }
      END { if (count == 1) print value; else exit 1 }
    ' "$profile_dir/$name.conf")" || fail 'The kill switch requires exactly one numeric IPv4 endpoint.'
    case "$endpoint" in *:*) address="${endpoint%:*}"; port="${endpoint##*:}" ;; *) fail 'The kill switch requires a numeric IPv4 endpoint and UDP port.' ;; esac
    jq -cn --arg interface "$name" --arg address "$address" --arg port "$port" '{ok:true,interface:$interface,address:$address,port:$port}'
}
root_action() {
    privileged || fail 'Privilege is required to change a VPN connection.'
    verb="$1"; name="$2"
    secure_profile "$name" || fail 'Profile is missing, insecure, invalid, or contains unsupported fields or hooks.'
    if [ -f /var/run/bsdrunner-killswitch/session ] && { [ "$verb" = connect ] || [ "$verb" = restart ]; }; then
        [ -f /var/run/bsdrunner-killswitch/interface ] && [ "$(cat /var/run/bsdrunner-killswitch/interface)" = "$name" ] || fail 'The kill switch is configured for a different profile or needs recovery.'
        kill_status="$(sh "${HOME}/.config/bsdrunner/scripts/bsdrunner-wireguard-killswitch.sh" _snapshot 2>/dev/null || true)"
        printf '%s\n' "$kill_status" | jq -e '.state == "armed"' >/dev/null 2>&1 || fail 'Kill-switch protection cannot be verified. Recover it before connecting.'
    fi
    interfaces="$(wg show interfaces 2>/dev/null)" || fail 'Unable to read WireGuard interfaces.'
    active=false; case " $interfaces " in *" $name "*) active=true ;; esac
    case "$verb" in
        connect) [ "$active" = false ] || fail 'This profile is already active.'; [ -z "$interfaces" ] || fail 'Another WireGuard interface is active. Disconnect it before connecting this profile.' ;;
        disconnect|restart) [ "$active" = true ] || fail 'This profile is not active.' ;;
    esac
    log_dir="$(mktemp -d "${TMPDIR:-/tmp}/bsdrunner-wg-action.XXXXXXXX")" || fail 'Unable to start action.'
    trap 'rm -rf "$log_dir"' EXIT HUP INT TERM
    if [ "$verb" = disconnect ] || [ "$verb" = restart ]; then
        wg-quick down "$profile_dir/$name.conf" >"$log_dir/output" 2>&1 || fail "Could not disconnect $name. The interface or DNS cleanup may need manual attention."
    fi
    if [ "$verb" = connect ] || [ "$verb" = restart ]; then
        if ! wg-quick up "$profile_dir/$name.conf" >"$log_dir/output" 2>&1; then
            reason='Check the profile, network routes, and DNS configuration.'
            if grep -qi 'file exists' "$log_dir/output"; then reason='An interface or route already exists.'
            elif grep -qi 'operation not permitted\|permission denied' "$log_dir/output"; then reason='A required system operation was denied.'
            elif grep -qi 'unable to resolve\|name or service not known\|temporary failure in name resolution' "$log_dir/output"; then reason='The server address could not be resolved.'
            elif grep -qi 'invalid argument\|configuration parsing error' "$log_dir/output"; then reason='WireGuard rejected a profile value.'
            fi
            fail "Could not connect $name. $reason"
        fi
    fi
    case "$verb" in connect) msg="Interface started. A handshake is still needed to confirm communication." ;; disconnect) msg="Disconnected $name. Check kill-switch status before relying on network protection." ;; restart) msg="Restarted $name. A handshake is still needed to confirm communication." ;; esac
    result true "$msg"
}
root_switch() {
    privileged || fail 'Privilege is required to change a VPN connection.'
    new_name="${1:-}"; old_name="${2:-}"
    secure_profile "$new_name" && secure_profile "$old_name" || fail 'A profile is missing, insecure, or unsupported. Nothing was disconnected.'
    [ "$new_name" != "$old_name" ] || fail 'The selected profile is already active.'
    kill_session=/var/run/bsdrunner-killswitch/session
    if [ "${BSDRUNNER_WG_TEST_MODE:-}" = 1 ] && [ "$(id -u)" != 0 ]; then kill_session="${BSDRUNNER_WG_TEST_DIR:?}/../killswitch-session"; fi
    [ ! -e "$kill_session" ] && [ ! -L "$kill_session" ] || fail 'Disarm or recover the kill switch before switching profiles.'
    interfaces="$(wg show interfaces 2>/dev/null)" || fail 'Unable to read WireGuard interfaces.'
    [ "$interfaces" = "$old_name" ] || fail 'The active WireGuard interface changed. Refresh and try again.'
    log_dir="$(mktemp -d "${TMPDIR:-/tmp}/bsdrunner-wg-switch.XXXXXXXX")" || fail 'Unable to start profile switch.'
    trap 'rm -rf "$log_dir"' EXIT HUP INT TERM
    wg-quick down "$profile_dir/$old_name.conf" >"$log_dir/output" 2>&1 || fail "Could not disconnect $old_name. The new profile was not started."
    wg-quick up "$profile_dir/$new_name.conf" >"$log_dir/output" 2>&1 || fail "Disconnected $old_name, but could not connect $new_name. The VPN may be disconnected; check routes and DNS."
    result true "Switched from $old_name to $new_name. A handshake is still needed to confirm communication."
}
root_random_connect() {
    privileged || fail 'Privilege is required to change a VPN connection.'
    interfaces="$(wg show interfaces 2>/dev/null)" || fail 'Unable to read WireGuard interfaces.'
    [ -z "$interfaces" ] || fail 'A WireGuard interface is already active; no profile was changed.'
    candidates=""
    count=0
    for file in "$profile_dir"/*.conf; do
        [ -f "$file" ] || continue
        candidate="${file##*/}"; candidate="${candidate%.conf}"
        secure_profile "$candidate" || continue
        candidates="${candidates}${candidate}
"
        count=$((count + 1))
    done
    [ "$count" -gt 0 ] || fail 'No valid WireGuard profiles are available.'
    choice="$(jot -r 1 1 "$count")" || fail 'Unable to select a random profile.'
    name="$(printf '%s' "$candidates" | sed -n "${choice}p")"
    payload="$(root_action connect "$name")" || { printf '%s\n' "$payload"; return 1; }
    printf '%s\n' "$payload" | jq -c --arg profile "$name" '. + {profile:$profile}'
}
action="${1:-snapshot}"; shift || true
case "$action" in
    snapshot|import|connect|disconnect|restart|switch|random-connect)
        command -v jq >/dev/null 2>&1 || { printf '{"ok":false,"message":"jq is required."}\n'; exit 1; }
        command -v mdo >/dev/null 2>&1 || fail 'mdo is required for protected profile and interface access.'
        case "$action" in
            connect|disconnect|restart|switch|random-connect)
                lock_dir="${HOME}/.config/bsdrunner/pf"
                if [ "${BSDRUNNER_WG_TEST_MODE:-}" = 1 ] && [ "$(id -u)" != 0 ]; then lock_dir="${BSDRUNNER_WG_TEST_DIR:?}/.."; fi
                mkdir -p "$lock_dir"
                exec lockf -k -t 15 "$lock_dir/firewall.lock" mdo -- sh "$0" "_$action" "$@"
                ;;
        esac
        exec mdo -- sh "$0" "_$action" "$@"
        ;;
    _snapshot) snapshot ;;
    _killswitch-params) root_killswitch_params "${1:-}" ;;
    _import) root_import "${1:-}" "${2:-}" ;;
    _switch) root_switch "${1:-}" "${2:-}" ;;
    _random-connect) root_random_connect ;;
    _connect|_disconnect|_restart) root_action "${action#_}" "${1:-}" ;;
    *) fail 'Unknown WireGuard action.' ;;
esac
