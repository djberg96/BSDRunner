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
        list_networks)
            printf 'network id / ssid / bssid / flags\n'
            [ "${TEST_DUPLICATE_CURRENT:-no}" != yes ] || printf '1\tHome\tany\t\n'
            printf '0\tHome\tany\t[CURRENT]\n'
            [ "${TEST_EXTRA_NETWORKS:-no}" != yes ] || printf '5\tOffice\tany\t\n6\tGuest\tany\t[DISABLED]\n'
            [ "${TEST_MULTIPLE_OTHERS:-no}" != yes ] || printf '2\tCafe\tany\t\n3\tCafe\tany\t\n' ;;
        add_network) printf 'add\n' >> "$TEST_ROOT/calls"; printf '4\n' ;;
        scan_results)
            if [ "${TEST_SCAN_NEVER:-no}" != yes ] && { [ "${TEST_SCAN_DELAY:-no}" != yes ] || [ -f "$TEST_ROOT/scanned" ]; }; then
                printf '86:96:4e:db:84:c3\t5240\t-50\t[WPA2-PSK-CCMP][ESS]\tHome\n'
            fi ;;
        scan) printf 'scan\n' >> "$TEST_ROOT/calls"; : > "$TEST_ROOT/scanned"; printf 'OK\n' ;;
        set_network)
            if [ "$3" = bssid ]; then printf 'bssid %s\n' "$4" >> "$TEST_ROOT/calls"; [ "$2" != 0 ] || printf '%s\n' "$4" > "$TEST_ROOT/bssid"; fi
            if [ "$3" = psk ] && [ "${TEST_FAIL_PSK:-no}" = yes ]; then printf 'FAIL\n'; else printf 'OK\n'; fi ;;
        select_network) printf 'select %s\n' "$2" >> "$TEST_ROOT/calls"; printf '%s\n' "$2" > "$TEST_ROOT/current"; printf 'OK\n' ;;
        remove_network) printf 'remove %s\n' "$2" >> "$TEST_ROOT/calls"; printf 'OK\n' ;;
        status)
            current=$(cat "$TEST_ROOT/current")
            if [ "$current" = 0 ] && [ "${TEST_FAIL_RESTORE:-no}" != yes ]; then
                bssid=$(cat "$TEST_ROOT/bssid" 2>/dev/null || printf 'any')
                if [ "$bssid" = 86:96:4e:db:84:c3 ] && [ "${TEST_FAIL_SAVED:-no}" = yes ]; then printf 'wpa_state=SCANNING\n'
                elif [ "$bssid" = 86:96:4e:db:84:c3 ] && [ "${TEST_SUCCESS_SAVED:-no}" = yes ]; then printf 'id=0\nwpa_state=COMPLETED\nbssid=86:96:4e:db:84:c3\n'
                else printf 'id=0\nwpa_state=COMPLETED\nbssid=86:96:4e:db:84:c0\n'; fi
            elif [ "$current" = 4 ] && [ "${TEST_SUCCESS_ASSOC:-no}" = yes ]; then printf 'id=4\nwpa_state=COMPLETED\nbssid=86:96:4e:db:84:c3\n'; else printf 'wpa_state=SCANNING\n'; fi ;;
        save_config) printf 'save\n' >> "$TEST_ROOT/calls"; printf 'OK\n' ;;
        reassociate)
            printf 'reassociate\n' >> "$TEST_ROOT/calls"
            if [ "${TEST_FAIL_REASSOC_ONCE:-no}" = yes ] && [ ! -f "$TEST_ROOT/reassociate-failed" ]; then
                : > "$TEST_ROOT/reassociate-failed"; printf 'FAIL\n'
            else printf 'OK\n'; fi ;;
        enable_network) printf 'enable %s\n' "$2" >> "$TEST_ROOT/calls"; printf 'OK\n' ;;
    esac
}
EOF
sed -n '/^join_network() {/,/^case "$action" in/p' "$scripts/bsdrunner-network-backend.sh" | sed '$d' >> "$work/test.sh"
printf '\njoin_network "${TEST_TARGET_SSID:-Daniel’s iPhone}" "${TEST_PASSWORD-testpassword}" "${TEST_TARGET_BSSID:-}"\n' >> "$work/test.sh"
export TEST_ROOT="$work"
printf '0\n' > "$work/current"
: > "$work/calls"
if TEST_FAIL_PSK=yes sh "$work/test.sh"; then printf 'Rejected password setup was accepted\n' >&2; exit 1; fi
grep -Fxq 'Could not set Wi-Fi password.' "$work/message"
if grep -q '^select ' "$work/calls"; then printf 'Setup failure changed the current network\n' >&2; exit 1; fi
: > "$work/calls"
if sh "$work/test.sh"; then printf 'Association timeout was accepted\n' >&2; exit 1; fi
grep -Fxq 'Wi-Fi join failed; restored previous network.' "$work/message"
rm -f "$work/bssid" "$work/scanned" "$work/reassociate-failed"
: > "$work/calls"
printf '0\n' > "$work/current"
if TEST_TARGET_SSID=Home TEST_PASSWORD='' TEST_TARGET_BSSID=86:96:4e:db:84:c3 TEST_FAIL_REASSOC_ONCE=yes sh "$work/test.sh"; then printf 'Failed reassociation was accepted\n' >&2; exit 1; fi
grep -Fxq 'Wi-Fi reassociation failed; restored previous network.' "$work/message"
grep -Fxq 'bssid 86:96:4e:db:84:c0' "$work/calls"
grep -Fxq 'bssid any' "$work/calls"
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
rm -f "$work/bssid" "$work/scanned"
: > "$work/calls"
printf '0\n' > "$work/current"
TEST_TARGET_SSID=Home TEST_PASSWORD='' TEST_TARGET_BSSID=86:96:4e:db:84:c3 TEST_SUCCESS_SAVED=yes TEST_SCAN_DELAY=yes TEST_DUPLICATE_CURRENT=yes TEST_EXTRA_NETWORKS=yes sh "$work/test.sh"
grep -Fxq 'scan' "$work/calls" || { printf 'Missing refresh for stale access-point scan\n' >&2; exit 1; }
grep -Fxq 'select 0' "$work/calls"
grep -Fxq 'reassociate' "$work/calls" || { printf 'Same-profile access-point switch did not reassociate\n' >&2; exit 1; }
grep -Fxq 'bssid any' "$work/calls"
grep -Fxq 'enable 5' "$work/calls" || { printf 'Previously enabled network was not restored\n' >&2; exit 1; }
if grep -Fxq 'enable 6' "$work/calls"; then printf 'A previously disabled network was enabled\n' >&2; exit 1; fi
if grep -Fxq 'add' "$work/calls"; then printf 'Saved credentials created a duplicate profile\n' >&2; exit 1; fi
if grep -Fxq 'save' "$work/calls"; then printf 'An unchanged saved profile was unnecessarily rewritten\n' >&2; exit 1; fi
rm -f "$work/bssid" "$work/scanned"
: > "$work/calls"
printf '0\n' > "$work/current"
if TEST_TARGET_SSID=Home TEST_PASSWORD='' TEST_TARGET_BSSID=86:96:4e:db:84:c3 TEST_FAIL_SAVED=yes sh "$work/test.sh"; then printf 'Failed same-profile switch was accepted\n' >&2; exit 1; fi
grep -Fxq 'bssid 86:96:4e:db:84:c0' "$work/calls" || { printf 'Previous access point was not restored\n' >&2; exit 1; }
grep -Fxq 'reassociate' "$work/calls"
grep -Fxq 'bssid any' "$work/calls"
grep -Fxq 'Wi-Fi join failed; restored previous network.' "$work/message"
rm -f "$work/bssid" "$work/scanned"
: > "$work/calls"
printf '0\n' > "$work/current"
if TEST_TARGET_SSID=Home TEST_PASSWORD='' TEST_TARGET_BSSID=86:96:4e:db:84:c3 TEST_SCAN_NEVER=yes sh "$work/test.sh"; then printf 'Missing access point was accepted\n' >&2; exit 1; fi
if grep -q '^select ' "$work/calls"; then printf 'Missing access point changed the current network\n' >&2; exit 1; fi
grep -Fq 'not found in the refreshed Wi-Fi scan' "$work/message"
: > "$work/calls"
if TEST_TARGET_SSID=Cafe TEST_PASSWORD='' TEST_MULTIPLE_OTHERS=yes sh "$work/test.sh"; then printf 'Ambiguous saved profiles were accepted\n' >&2; exit 1; fi
grep -Fq 'Multiple saved Wi-Fi profiles' "$work/message"
if grep -Eq '^(add|select )' "$work/calls"; then printf 'Ambiguous saved profiles changed the network\n' >&2; exit 1; fi
rm -f "$work/bssid" "$work/scanned"
: > "$work/calls"
printf '0\n' > "$work/current"
TEST_TARGET_SSID=Home TEST_PASSWORD=testpassword TEST_TARGET_BSSID=86:96:4e:db:84:c3 TEST_SUCCESS_ASSOC=yes sh "$work/test.sh"
grep -Fxq 'add' "$work/calls"
grep -Fxq 'bssid 86:96:4e:db:84:c3' "$work/calls"
if grep -Fxq 'bssid any' "$work/calls"; then printf 'Different credentials were not scoped to the selected access point\n' >&2; exit 1; fi
grep -Fq 'new profile is tied to this access point' "$work/message"
printf 'Wi-Fi join recovery tests passed.\n'
