#!/bin/sh
set -eu
root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
scripts="$root/dotfiles/.config/bsdrunner/scripts"
work=$(mktemp -d "${TMPDIR:-/tmp}/bsdrunner-network-join-test.XXXXXXXX")
trap 'rm -rf "$work"' EXIT HUP INT TERM
cp "$scripts/bsdrunner-wifi-decode.sh" "$work/bsdrunner-wifi-decode.sh"
cat > "$work/test.sh" <<'EOF'
#!/bin/sh
set -eu
wireless_iface() { printf 'wlan0\n'; }
active_iface() { printf 'wlan0\n'; }
valid_join_value() { return 0; }
write_last_result() { printf '%s\n' "$2" > "$TEST_ROOT/message"; }
emit_action_result() { :; }
run_privileged() { "$@"; }
sleep() { :; }
service() { :; }
wpa_cli() {
    shift 2
    case "$1" in
        list_networks) printf 'network id / ssid / bssid / flags\n0\tHome\tany\t[CURRENT]\n' ;;
        add_network) printf '4\n' ;;
        set_network)
            [ "$3" != bssid ] || printf 'bssid %s\n' "$4" >> "$TEST_ROOT/calls"
            if [ "$3" = psk ] && [ "${TEST_FAIL_PSK:-no}" = yes ]; then printf 'FAIL\n'; else printf 'OK\n'; fi ;;
        select_network) printf 'select %s\n' "$2" >> "$TEST_ROOT/calls"; printf '%s\n' "$2" > "$TEST_ROOT/current"; printf 'OK\n' ;;
        remove_network) printf 'remove %s\n' "$2" >> "$TEST_ROOT/calls"; printf 'OK\n' ;;
        status)
            current=$(cat "$TEST_ROOT/current")
            if [ "$current" = 0 ] && [ "${TEST_FAIL_RESTORE:-no}" != yes ]; then printf 'id=0\nwpa_state=COMPLETED\n'; elif [ "$current" = 4 ] && [ "${TEST_SUCCESS_ASSOC:-no}" = yes ]; then printf 'id=4\nwpa_state=COMPLETED\nbssid=86:96:4e:db:84:c3\n'; else printf 'wpa_state=SCANNING\n'; fi ;;
        save_config) printf 'OK\n' ;;
        enable_network|reassociate|scan) printf 'unexpected %s\n' "$1" >> "$TEST_ROOT/calls"; printf 'OK\n' ;;
    esac
}
EOF
sed -n '/^join_network() {/,/^case "$action" in/p' "$scripts/bsdrunner-network-backend.sh" | sed '$d' >> "$work/test.sh"
printf '\njoin_network "Daniel’s iPhone" "testpassword" "${TEST_TARGET_BSSID:-}"\n' >> "$work/test.sh"
export TEST_ROOT="$work"
printf '0\n' > "$work/current"
: > "$work/calls"
if TEST_FAIL_PSK=yes sh "$work/test.sh"; then printf 'Rejected password setup was accepted\n' >&2; exit 1; fi
grep -Fxq 'Could not set Wi-Fi password.' "$work/message"
if grep -q '^select ' "$work/calls"; then printf 'Setup failure changed the current network\n' >&2; exit 1; fi
: > "$work/calls"
if sh "$work/test.sh"; then printf 'Association timeout was accepted\n' >&2; exit 1; fi
grep -Fxq 'Wi-Fi join failed; restored previous network.' "$work/message"
grep -Fxq 'select 0' "$work/calls"
if grep -q '^unexpected ' "$work/calls"; then printf 'Recovery enabled unrelated networks or started extra scans\n' >&2; exit 1; fi
: > "$work/calls"
printf '0\n' > "$work/current"
if TEST_FAIL_RESTORE=yes sh "$work/test.sh"; then printf 'Unconfirmed recovery was accepted\n' >&2; exit 1; fi
grep -Fq 'could not confirm the previous connection' "$work/message"
: > "$work/calls"
printf '0\n' > "$work/current"
TEST_SUCCESS_ASSOC=yes TEST_TARGET_BSSID=86:96:4e:db:84:c3 sh "$work/test.sh"
grep -Fxq 'bssid 86:96:4e:db:84:c3' "$work/calls"
grep -Fxq 'bssid any' "$work/calls"
grep -Fxq 'Joined Daniel’s iPhone.' "$work/message"
printf 'Wi-Fi join recovery tests passed.\n'
