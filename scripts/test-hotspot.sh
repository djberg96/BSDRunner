#!/bin/sh
set -eu
root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
backend="$root/dotfiles/.config/bsdrunner/scripts/bsdrunner-hotspot.sh"
watcher="$root/dotfiles/.config/bsdrunner/scripts/bsdrunner-thinkpad-hotspot-watch.sh"
work=$(mktemp -d "${TMPDIR:-/tmp}/bsdrunner-hotspot-test.XXXXXXXX")
trap 'rm -rf "$work"' EXIT HUP INT TERM
mkdir "$work/bin" "$work/state"
cat > "$work/bin/ifconfig" <<'EOF'
#!/bin/sh
printf 'wlan0\n'
EOF
cat > "$work/bin/lockf" <<'EOF'
#!/bin/sh
shift 3
exec "$@"
EOF
cat > "$work/bin/mdo" <<'EOF'
#!/bin/sh
exec "$@"
EOF
cat > "$work/bin/notify-send" <<'EOF'
#!/bin/sh
exit 0
EOF
cat > "$work/bin/service" <<'EOF'
#!/bin/sh
printf 'dhcp %s\n' "$*" >> "$TEST_ROOT/calls"
EOF
cat > "$work/bin/sleep" <<'EOF'
#!/bin/sh
exit 0
EOF
cat > "$work/bin/wpa_cli" <<'EOF'
#!/bin/sh
shift 2
case "$1" in
    list_networks)
        printf 'network id / ssid / bssid / flags\n0\tHome\tany\t[CURRENT]\n1\t%s\tany\t[DISABLED]\n2\tOther\tany\t\n' 'Daniel\xe2\x80\x99s iPhone'
        ;;
    status)
        current=$(cat "$TEST_ROOT/current")
        if [ "${TEST_FAIL_ASSOC:-no}" = yes ] && [ "$current" = 1 ]; then
            printf 'wpa_state=SCANNING\n'
        elif [ "$current" = 0 ] && [ "${TEST_MISSING_AP:-no}" = yes ] && [ "$(cat "$TEST_ROOT/bssid")" != any ]; then
            printf 'wpa_state=SCANNING\n'
        else
            printf 'id=%s\nwpa_state=COMPLETED\nbssid=%s\n' "$current" '86:96:4e:db:84:c3'
        fi
        ;;
    set_network)
        [ "$3" = bssid ] || exit 1
        printf 'bssid %s %s\n' "$2" "$4" >> "$TEST_ROOT/calls"
        printf '%s\n' "$4" > "$TEST_ROOT/bssid"
        printf 'OK\n' ;;
    select_network)
        printf 'select %s\n' "$2" >> "$TEST_ROOT/calls"
        if [ "${TEST_FAIL_TARGET:-no}" = yes ] && [ "$2" = 1 ]; then printf 'FAIL\n'; exit 0; fi
        printf '%s\n' "$2" > "$TEST_ROOT/current"
        printf 'OK\n'
        ;;
    enable_network) printf 'enable %s\n' "$2" >> "$TEST_ROOT/calls"; printf 'OK\n' ;;
esac
EOF
cat > "$work/launcher" <<'EOF'
#!/bin/sh
printf '%s\n' "$1" >> "$TEST_ROOT/events"
EOF
cat > "$work/bin/rofi" <<'EOF'
#!/bin/sh
cat > "$TEST_ROOT/menu"
[ "${TEST_DISMISS:-no}" = no ] || exit 1
printf '%s\n' "${TEST_CHOICE:-Cancel}"
EOF
chmod +x "$work/bin/"* "$work/launcher"
export TEST_ROOT="$work" BSDRUNNER_HOTSPOT_PATH="$work/bin:/usr/local/bin:/usr/bin:/bin" BSDRUNNER_HOTSPOT_STATE_DIR="$work/state" BSDRUNNER_HOTSPOT_CONFIG="$work/config.json" BSDRUNNER_HOTSPOT_WAIT_SECONDS=2
printf '%s\n' '{"ssid":"Daniel’s iPhone"}' > "$work/config.json"
printf '0\n' > "$work/current"
printf 'any\n' > "$work/bssid"
sh "$backend" connect
[ "$(cat "$work/current")" = 1 ]
[ -f "$work/state/restore.json" ]
jq -e '.previous_ap == "86:96:4e:db:84:c3"' "$work/state/restore.json" >/dev/null
sh "$backend" restore
[ "$(cat "$work/current")" = 0 ]
[ ! -f "$work/state/restore.json" ]
grep -Fxq 'enable 2' "$work/calls"
grep -Fxq 'bssid 0 86:96:4e:db:84:c3' "$work/calls"
grep -Fxq 'bssid 0 any' "$work/calls"
if grep -Fxq 'enable 1' "$work/calls"; then printf 'Previously disabled profile was enabled\n' >&2; exit 1; fi
: > "$work/calls"
if TEST_FAIL_TARGET=yes sh "$backend" connect 2>/dev/null; then printf 'Failed hotspot selection succeeded\n' >&2; exit 1; fi
[ "$(cat "$work/current")" = 0 ]
[ ! -f "$work/state/restore.json" ]
: > "$work/calls"
sh "$backend" connect
TEST_MISSING_AP=yes sh "$backend" restore
[ "$(cat "$work/current")" = 0 ]
[ "$(cat "$work/bssid")" = any ]
[ ! -f "$work/state/restore.json" ]
[ "$(grep -c '^select 0$' "$work/calls")" -eq 2 ]
if TEST_FAIL_ASSOC=yes sh "$backend" connect 2>/dev/null; then printf 'Failed association succeeded\n' >&2; exit 1; fi
[ "$(cat "$work/current")" = 0 ]
[ ! -f "$work/state/restore.json" ]
printf '{"ssid":"Missing"}\n' > "$work/config.json"
: > "$work/calls"
if sh "$backend" connect 2>/dev/null; then printf 'Missing profile was accepted\n' >&2; exit 1; fi
[ ! -s "$work/calls" ]
export BSDRUNNER_HOTSPOT_SCRIPT="$work/launcher" BSDRUNNER_HOTSPOT_WATCH_PATH="$work/bin:/usr/local/bin:/usr/bin:/bin"
: > "$work/events"
printf '%s\n' '!system=ACPI subsystem=IBM notify=0x18' '!system=ACPI subsystem=IBM notify=0x19' | sh "$watcher" --events
[ ! -s "$work/events" ]
[ "$(head -n 1 "$work/menu")" = Cancel ]
printf '%s\n' '!system=ACPI subsystem=IBM notify=0x18' | TEST_DISMISS=yes sh "$watcher" --events
[ ! -s "$work/events" ]
printf '%s\n' '!system=ACPI subsystem=IBM notify=0x18' | TEST_CHOICE='Connect to iPhone hotspot' sh "$watcher" --events
printf '%s\n' '!system=ACPI subsystem=IBM notify=0x19' '!system=ACPI subsystem=OTHER notify=0x19' | TEST_CHOICE='Restore previous Wi-Fi' sh "$watcher" --events
[ "$(cat "$work/events")" = "$(printf 'connect\nrestore')" ]
printf 'Hotspot tests passed.\n'
