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
