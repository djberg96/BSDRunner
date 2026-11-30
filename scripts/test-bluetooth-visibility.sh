#!/bin/sh
set -eu
root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
backend="$root/dotfiles/.config/bsdrunner/scripts/bsdrunner-network-backend.sh"
work=$(mktemp -d "${TMPDIR:-/tmp}/bsdrunner-bluetooth-test.XXXXXXXX")
trap 'rm -rf "$work"' EXIT HUP INT TERM
export TEST_ROOT="$work"

cat > "$work/harness.sh" <<'EOF'
#!/bin/sh
set -eu
json_string() { printf '"%s"' "$1"; }
emit_action_result() { printf '%s\n' "$1" > "$TEST_ROOT/result"; }
write_last_result() { :; }
run_privileged() { "$@"; }
hccontrol() {
    case "$*" in
        read_node_list)
            [ "${TEST_UNAVAILABLE:-no}" = no ] || return 1
            printf 'Name ID Num hooks\nubt0hci 1 3\n' ;;
        '-n ubt0hci read_scan_enable')
            printf 'Scan enable: test [0x%s]\n' "$(cat "$TEST_ROOT/flags")" ;;
        '-n ubt0hci write_scan_enable '*)
            [ "${TEST_WRITE_FAIL:-no}" = no ] || return 1
            printf '%s\n' "$4" > "$TEST_ROOT/flags" ;;
        *) return 1 ;;
    esac
}
EOF
sed -n '/^bluetooth_node() {/,/^emit_snapshot() {/p' "$backend" | sed '$d' >> "$work/harness.sh"
cat >> "$work/harness.sh" <<'EOF'
set_bluetooth_visibility "$1"
EOF

for initial in 0 1 2 3; do
    printf '%s\n' "$initial" > "$work/flags"
    sh "$work/harness.sh" show
    [ "$(cat "$work/flags")" -eq "$(( (initial & 2) | 1 ))" ]
    sh "$work/harness.sh" hide
    [ "$(cat "$work/flags")" -eq "$(( initial & 2 ))" ]
done
printf '2\n' > "$work/flags"
if TEST_WRITE_FAIL=yes sh "$work/harness.sh" show; then
    printf 'A failed controller write was accepted.\n' >&2; exit 1
fi
[ "$(cat "$work/flags")" = 2 ]
if TEST_UNAVAILABLE=yes sh "$work/harness.sh" show; then
    printf 'An unavailable controller was accepted.\n' >&2; exit 1
fi
[ "$(cat "$work/flags")" = 2 ]
printf 'Bluetooth visibility tests passed.\n'
