#!/bin/sh
set -eu

repo_root="$(CDPATH= cd -- "$(dirname "$0")/.." && pwd)"
backend="$repo_root/dotfiles/.config/bsdrunner/scripts/bsdrunner-files-backend.sh"
test_dir="$(mktemp -d)"
trap 'gpgconf --kill gpg-agent >/dev/null 2>&1 || true; rm -rf "$test_dir"' EXIT HUP INT TERM
export HOME="$test_dir/home" GNUPGHOME="$test_dir/gnupg"
mkdir -p "$HOME/files" "$GNUPGHOME"
chmod 700 "$GNUPGHOME"
gpg --batch --pinentry-mode loopback --passphrase '' --quick-generate-key 'Files Test <files-test@example.invalid>' ed25519 sign 0 >/dev/null 2>&1
fingerprint="$(gpg --batch --with-colons --list-secret-keys | awk -F: '$1 == "fpr" { print $10; exit }')"
gpg --batch --pinentry-mode loopback --passphrase '' --quick-add-key "$fingerprint" cv25519 encrypt 0 >/dev/null 2>&1
printf 'private test content\n' >"$HOME/files/message.txt"

sh "$backend" gpg-encrypt "$HOME/files/message.txt" "$fingerprint" | jq -e '.ok' >/dev/null
[ -f "$HOME/files/message.txt.gpg" ]
sh "$backend" gpg-decrypt "$HOME/files/message.txt.gpg" decrypted.txt | jq -e '.ok' >/dev/null
cmp "$HOME/files/message.txt" "$HOME/files/decrypted.txt"
if sh "$backend" gpg-decrypt "$HOME/files/message.txt.gpg" message.txt >"$test_dir/collision.json"; then
    echo 'GPG must not overwrite an existing output' >&2; exit 1
fi
jq -e '.ok == false' "$test_dir/collision.json" >/dev/null
sh "$backend" gpg-sign "$HOME/files/message.txt" | jq -e '.ok' >/dev/null
sh "$backend" gpg-verify "$HOME/files/message.txt.sig" >"$test_dir/verify.json"
jq -e '.ok and (.message | contains("Valid signature")) and (.message | contains("Key trust:"))' "$test_dir/verify.json" >/dev/null
printf 'tampered\n' >>"$HOME/files/message.txt"
if sh "$backend" gpg-verify "$HOME/files/message.txt.sig" >"$test_dir/bad.json"; then
    echo 'GPG must reject a tampered file' >&2; exit 1
fi
jq -e '.ok == false' "$test_dir/bad.json" >/dev/null
if sh "$backend" gpg-encrypt "$HOME/files/decrypted.txt" nobody@example.invalid >"$test_dir/key-error.json"; then
    echo 'GPG must reject a missing recipient' >&2; exit 1
fi
[ ! -e "$HOME/files/decrypted.txt.gpg" ]
jq -e '.ok == false' "$test_dir/key-error.json" >/dev/null
gpg --batch --export "$fingerprint" >"$test_dir/public-key.gpg"
mkdir -m 700 "$test_dir/untrusted-gnupg"
GNUPGHOME="$test_dir/untrusted-gnupg" gpg --batch --import "$test_dir/public-key.gpg" >/dev/null 2>&1
if GNUPGHOME="$test_dir/untrusted-gnupg" sh "$backend" gpg-encrypt "$HOME/files/decrypted.txt" "$fingerprint" >"$test_dir/untrusted.json"; then
    echo 'GPG must reject an untrusted recipient without confirmation' >&2; exit 1
fi
jq -e --arg fpr "$fingerprint" '.ok == false and (.message | contains("does not yet trust")) and (.message | contains($fpr))' "$test_dir/untrusted.json" >/dev/null
GNUPGHOME="$test_dir/untrusted-gnupg" gpgconf --kill gpg-agent >/dev/null 2>&1 || true
printf 'GPG file action tests passed.\n'
