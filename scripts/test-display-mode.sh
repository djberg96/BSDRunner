#!/bin/sh
set -eu
root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
backend="$root/dotfiles/.config/bsdrunner/scripts/bsdrunner-display-mode.sh"
watcher="$root/dotfiles/.config/bsdrunner/scripts/bsdrunner-thinkpad-display-watch.sh"
work=$(mktemp -d "${TMPDIR:-/tmp}/bsdrunner-display-test.XXXXXXXX")
trap 'rm -rf "$work"' EXIT HUP INT TERM
mkdir "$work/bin"
cat > "$work/bin/hyprctl" <<'EOF'
#!/bin/sh
case "$1" in
    monitors) cat "$TEST_ROOT/monitors" ;;
    eval) printf '%s\n' "$2" >> "$TEST_ROOT/calls"; printf 'ok\n' ;;
esac
EOF
cat > "$work/bin/notify-send" <<'EOF'
#!/bin/sh
exit 0
EOF
cat > "$work/bin/sleep" <<'EOF'
#!/bin/sh
exit 0
EOF
cat > "$work/bin/rofi" <<'EOF'
#!/bin/sh
printf '%s\n' "${TEST_CONFIRMATION:-Keep this display}"
EOF
cat > "$work/launcher" <<'EOF'
#!/bin/sh
printf 'launch\n' >> "$TEST_ROOT/launched"
EOF
chmod +x "$work/bin/"* "$work/launcher"
export TEST_ROOT="$work" BSDRUNNER_DISPLAY_PATH="$work/bin:/usr/local/bin:/usr/bin:/bin" BSDRUNNER_DISPLAY_MODE_OVERRIDES="$work/overrides.json"
printf '%s\n' '{"DP-3":"1920x1080@59.94"}' > "$work/overrides.json"
printf '%s\n' '[{"name":"eDP-1","width":1920,"disabled":false},{"name":"DP-3","width":1920,"disabled":false}]' > "$work/monitors"
sh "$backend" --apply 'Laptop only'
[ "$(wc -l < "$work/calls" | tr -d ' ')" = 2 ]
tail -1 "$work/calls" | grep -Fq 'output = "DP-3", disabled = true'
: > "$work/calls"
TEST_CONFIRMATION='Restore both displays' sh "$backend" --apply 'Laptop only'
tail -1 "$work/calls" | grep -Fq 'output = "DP-3", disabled = false'
: > "$work/calls"
sh "$backend" --apply Duplicate
grep -Fq 'mirror = "eDP-1"' "$work/calls"
grep -Fq 'mode = "1920x1080@59.94"' "$work/calls"
: > "$work/calls"
sh "$backend" --apply Extend
grep -Fq 'mirror = ""' "$work/calls"
printf '%s\n' '[{"name":"eDP-1","width":1920,"disabled":false},{"name":"DP-3","width":0,"disabled":true}]' > "$work/monitors"
: > "$work/calls"
if sh "$backend" --apply 'External only' 2>/dev/null; then exit 1; fi
[ "$(wc -l < "$work/calls" | tr -d ' ')" = 1 ]
if grep -Fq 'disabled = true' "$work/calls"; then exit 1; fi
printf '%s\n' '[{"name":"eDP-1","width":1920,"disabled":false}]' > "$work/monitors"
: > "$work/calls"
if sh "$backend" --apply 'External only' 2>/dev/null; then exit 1; fi
[ ! -s "$work/calls" ]
printf '%s\n' '!system=ACPI subsystem=IBM notify=0x07' '!system=ACPI subsystem=IBM notify=0x05' '!system=ACPI subsystem=OTHER notify=0x07' | BSDRUNNER_DISPLAY_LAUNCHER="$work/launcher" sh "$watcher" --events
[ "$(wc -l < "$work/launched" | tr -d ' ')" = 1 ]
printf 'Display mode tests passed.\n'
