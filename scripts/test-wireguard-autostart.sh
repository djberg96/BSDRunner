#!/bin/sh
set -eu
root=$(CDPATH= cd -- "$(dirname "$0")/.." && pwd)
work=$(mktemp -d "${TMPDIR:-/tmp}/bsdrunner-wg-auto-test.XXXXXX")
trap 'rm -rf "$work"' EXIT HUP INT TERM
mkdir -p "$work/bin" "$work/state"
cat > "$work/backend" <<'EOF'
#!/bin/sh
printf '%s\n' "$1" >> "$BSDRUNNER_WG_AUTOSTART_TEST_LOG"
case "$1" in
    snapshot) printf '{"ok":true,"interfaces":"%s"}\n' "${WG_TEST_INTERFACES:-}" ;;
    random-connect) if [ "${WG_TEST_FAIL:-}" = 1 ]; then printf '{"ok":false,"message":"fixture failure"}\n'; exit 1; fi; printf '{"ok":true,"profile":"demo"}\n' ;;
esac
EOF
cat > "$work/bin/route" <<'EOF'
#!/bin/sh
exit 0
EOF
cat > "$work/bin/notify-send" <<'EOF'
#!/bin/sh
printf '%s\n' "$*" >> "$BSDRUNNER_WG_AUTOSTART_TEST_NOTIFY"
EOF
chmod 755 "$work/bin/route" "$work/bin/notify-send"
export BSDRUNNER_WG_AUTOSTART_TEST_MODE=1 BSDRUNNER_WG_AUTOSTART_TEST_DIR="$work/state" BSDRUNNER_WG_AUTOSTART_TEST_BACKEND="$work/backend" BSDRUNNER_WG_AUTOSTART_TEST_PATH="$work/bin" BSDRUNNER_WG_AUTOSTART_TEST_LOG="$work/log" BSDRUNNER_WG_AUTOSTART_TEST_NOTIFY="$work/notify"
script="$root/dotfiles/.config/bsdrunner/scripts/bsdrunner-wireguard-autostart.sh"
sh "$script" status | jq -e '.ok and (.enabled | not)' >/dev/null
sh "$script" startup
[ ! -e "$work/log" ]
sh "$script" enable | jq -e '.enabled' >/dev/null
WG_TEST_INTERFACES=existing sh "$script" startup
[ "$(cat "$work/log")" = snapshot ]
: > "$work/log"
sh "$script" startup
[ "$(cat "$work/log")" = "$(printf 'snapshot\nrandom-connect')" ]
grep -q 'Started demo' "$work/notify"
if WG_TEST_FAIL=1 sh "$script" startup; then echo 'Autostart failure reported success' >&2; exit 1; fi
grep -q 'fixture failure' "$work/notify"
sh "$script" disable | jq -e '.enabled | not' >/dev/null
printf 'WireGuard autostart tests passed.\n'
