#!/bin/sh
set -eu

repo_root="$(CDPATH= cd -- "$(dirname "$0")/.." && pwd)"
backend="$repo_root/dotfiles/.config/bsdrunner/scripts/bsdrunner-files-backend.sh"
test_dir="$(mktemp -d)"
trap 'rm -rf "$test_dir"' EXIT HUP INT TERM
export HOME="$test_dir/home"
mkdir -p "$HOME/files/folder"
printf 'hello' > "$HOME/files/a\"b"
printf 'data' > "$HOME/files/a\\b"
non_ascii="$(printf 'caf\303\251')"
touch "$HOME/files/$non_ascii"

snapshot="$(sh "$backend" snapshot "$HOME/files")"
printf '%s\n' "$snapshot" | jq -e '
    .ok and (.entries | length == 4) and
    ([.entries[] | select(.name == "a\"b" and .size_bytes == 5 and .size_label == "5 B")] | length == 1) and
    ([.entries[] | select(.name == "a\\x5cb" and .size_bytes == 4)] | length == 1) and
    ([.entries[] | select(.name == "caf\\xc3\\xa9")] | length == 1) and
    ([.entries[] | select(.name == "folder" and .kind == "directory" and .size_label == "Folder")] | length == 1)
' >/dev/null

token="$(printf '%s' "$snapshot" | jq -r '.entries[] | select(.name == "folder") | .path_token')"
sh "$backend" snapshot "$token" | jq -e '.ok and (.entries | length == 0)' >/dev/null
printf 'File backend snapshot tests passed.\n'

# A slow media scan must not delay a local folder snapshot.
sed 's/^add_media_shortcuts() {$/add_media_shortcuts() { sleep 3;/' "$backend" > "$test_dir/slow-backend.sh"
timeout 2 sh "$test_dir/slow-backend.sh" snapshot "$HOME/files" | jq -e '.ok' >/dev/null
mkdir -p "$HOME/custom-place"
printf '%s\n' "$HOME/custom-place" > "$test_dir/places"
BSDRUNNER_FILES_PLACES="$test_dir/places" sh "$backend" shortcuts | jq -e \
    --arg path "$HOME/custom-place" '.ok and any(.shortcuts[]; .path == $path)' >/dev/null
printf 'File shortcut isolation tests passed.\n'

mkdir -p "$HOME/destination" "$HOME/other"
printf 'original' > "$HOME/files/source"
printf 'nested' > "$HOME/files/folder/child"
sh "$backend" copy "$HOME/files/source" "$HOME/destination" | jq -e '.ok' >/dev/null
[ "$(cat "$HOME/destination/source")" = original ]
[ -f "$HOME/files/source" ]
if sh "$backend" copy "$HOME/files/source" "$HOME/destination" >"$test_dir/collision.json"; then
    echo 'Copy must reject existing destinations' >&2; exit 1
fi
jq -e '.ok == false' "$test_dir/collision.json" >/dev/null
[ "$(cat "$HOME/destination/source")" = original ]
sh "$backend" move "$HOME/files/source" "$HOME/other" | jq -e '.ok' >/dev/null
[ ! -e "$HOME/files/source" ] && [ -f "$HOME/other/source" ]
sh "$backend" copy "$HOME/files/folder" "$HOME/destination" | jq -e '.ok' >/dev/null
[ "$(cat "$HOME/destination/folder/child")" = nested ]
if sh "$backend" copy "$HOME/files/folder" "$HOME/files/folder" >"$test_dir/nested.json"; then
    echo 'Copy must reject a folder inside itself' >&2; exit 1
fi
jq -e '.ok == false' "$test_dir/nested.json" >/dev/null
sh "$backend" rename "$HOME/other/source" 'renamed' | jq -e '.ok' >/dev/null
[ -f "$HOME/other/renamed" ]
touch "$HOME/other/existing"
if sh "$backend" rename "$HOME/other/renamed" existing >"$test_dir/rename-collision.json"; then
    echo 'Rename must reject existing destinations' >&2; exit 1
fi
[ -f "$HOME/other/renamed" ] && [ -f "$HOME/other/existing" ]
ln -s nowhere "$HOME/files/link"
sh "$backend" copy "$HOME/files/link" "$HOME/other" | jq -e '.ok' >/dev/null
[ -L "$HOME/other/link" ]
unicode_token="$(printf '%s\n' "$snapshot" | jq -r '.entries[] | select(.name == "caf\\xc3\\xa9") | .path_token')"
sh "$backend" move "$unicode_token" "$HOME/other" | jq -e '.ok' >/dev/null
[ -f "$HOME/other/$non_ascii" ]
ln -s "$HOME/files/folder" "$HOME/folder-link"
if sh "$backend" move "$HOME/files/folder" "$HOME/folder-link" >"$test_dir/self-move.json"; then
    echo 'Move must reject a folder inside itself through a symlink' >&2; exit 1
fi
[ -f "$HOME/files/folder/child" ]
export XDG_DATA_HOME="$HOME/.local/share" GIO_USE_VFS=local
printf 'trash content' > "$HOME/files/trash me"
sh "$backend" trash "$HOME/files/trash me" | jq -e '.ok' >/dev/null
[ ! -e "$HOME/files/trash me" ] && [ -f "$HOME/.local/share/Trash/files/trash me" ]
[ -f "$HOME/.local/share/Trash/info/trash me.trashinfo" ]
sh "$backend" move "$HOME/.local/share/Trash/files/trash me" "$HOME/other" | jq -e '.ok' >/dev/null
[ -f "$HOME/other/trash me" ] && [ ! -e "$HOME/.local/share/Trash/info/trash me.trashinfo" ]
printf 'File operation tests passed.\n'
