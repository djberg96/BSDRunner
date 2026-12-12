#!/bin/sh
set -eu
repo_root="$(CDPATH= cd -- "$(dirname "$0")/.." && pwd)"
helper="$repo_root/dotfiles/.config/waybar/scripts/bsdrunner-workspace-bank.sh"
test_dir="$(mktemp -d)"
trap 'rm -rf "$test_dir"' EXIT HUP INT TERM
mkdir -p "$test_dir/bin" "$test_dir/runtime"
cat >"$test_dir/bin/hyprctl" <<'EOF'
#!/bin/sh
if [ "$1" = -j ]; then
    printf '{"id":%s}\n' "${TEST_ACTIVE:-1}"
else
    printf '%s\n' "$*" > "$TEST_COMMAND_LOG"
fi
EOF
chmod +x "$test_dir/bin/hyprctl"
export XDG_RUNTIME_DIR="$test_dir/runtime" BSDRUNNER_WORKSPACE_TEST_PATH="$test_dir/bin" TEST_COMMAND_LOG="$test_dir/command"

sh "$helper" status 1 | jq -e '.text == "1" and .class == "active"' >/dev/null
sh "$helper" status 4 | jq -e '.text == "4" and .class == "inactive"' >/dev/null
export TEST_ACTIVE=6
sh "$helper" status 1 | jq -e '.text == "5" and .class == "inactive"' >/dev/null
sh "$helper" status 2 | jq -e '.text == "6" and .class == "active"' >/dev/null
sh "$helper" activate 4
grep -Fx 'dispatch hl.dsp.focus({ workspace = 8 })' "$TEST_COMMAND_LOG" >/dev/null
TEST_ACTIVE=9 sh "$helper" status 1 | jq -e '.text == "5" and .class == "inactive"' >/dev/null
export TEST_ACTIVE=3
sh "$helper" status 1 | jq -e '.text == "1" and .class == "inactive"' >/dev/null
sh "$helper" status 3 | jq -e '.text == "3" and .class == "active"' >/dev/null
sh "$helper" status 4 | jq -e '.text == "4"' >/dev/null
if sh "$helper" activate 5; then echo 'invalid slot accepted' >&2; exit 1; fi
export HYPRLAND_INSTANCE_SIGNATURE=fixture
mkdir -p "$XDG_RUNTIME_DIR/hypr/$HYPRLAND_INSTANCE_SIGNATURE"
event_socket="$XDG_RUNTIME_DIR/hypr/$HYPRLAND_INSTANCE_SIGNATURE/.socket2.sock"
(printf 'workspacev2>>3,3\nfocusedmon>>eDP-1,3\nwindowtitle>>ignored\n' | nc -N -l -U "$event_socket") &
socket_pid=$!
attempt=0
while [ ! -S "$event_socket" ] && [ "$attempt" -lt 50 ]; do
    sleep 0.1
    attempt=$((attempt + 1))
done
[ -S "$event_socket" ] || { kill "$socket_pid" 2>/dev/null || true; echo 'test event socket did not start' >&2; exit 1; }
timeout 5 sh "$helper" watch 3 > "$test_dir/events.jsonl"
wait "$socket_pid"
[ "$(wc -l < "$test_dir/events.jsonl" | tr -d ' ')" = 3 ] || { echo 'workspace events did not refresh the display' >&2; exit 1; }
jq -s -e 'length == 3 and all(.[]; .text == "3" and .class == "active")' "$test_dir/events.jsonl" >/dev/null
printf 'Workspace bank tests passed.\n'
