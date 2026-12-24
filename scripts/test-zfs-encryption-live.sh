#!/bin/sh
set -eu
# Creates an isolated file-backed pool and destroys it on exit. Requires mdo
# access to mdconfig, zpool and zfs; it never uses an existing pool.
repo_root="$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)"
test_root="$(mktemp -d /tmp/bsdrunner-zfs-live.XXXXXX)"
pool="bsdrunnertest$$"
md=""
created=no
cleanup() {
    if [ "$created" = yes ]; then mdo zpool destroy "$pool" || exit 1; fi
    if [ -n "$md" ]; then mdo mdconfig -d -u "$md" || exit 1; fi
    rm -rf "$test_root"
}
trap cleanup EXIT
truncate -s 512m "$test_root/disk"
md="$(mdo mdconfig -a -t vnode -f "$test_root/disk")"
mdo zpool create -m "$test_root/mount" "$pool" "/dev/$md"
created=yes
export HOME="$test_root/home"
mkdir -p "$HOME"
backend="$repo_root/dotfiles/.config/bsdrunner/scripts/bsdrunner-zfs-backend.sh"
if printf 'testing-passphrase-123\n' | sh "$backend" create-encrypted-dataset "$pool" badquota '0G' >"$test_root/badquota"; then exit 1; fi
jq -e '.ok == false and .message == "Invalid maximum size."' "$test_root/badquota" >/dev/null
if zfs list -H -o name "$pool/badquota" >/dev/null 2>&1; then exit 1; fi
printf 'testing-passphrase-123\n' | sh "$backend" create-encrypted-dataset "$pool" secrets 32M | jq -e '.ok == true' >/dev/null
[ "$(zfs get -H -o value encryption "$pool/secrets")" = aes-256-gcm ]
[ "$(zfs get -H -p -o value quota "$pool/secrets")" = 33554432 ]
[ "$(zfs get -H -o value mounted "$pool/secrets")" = yes ]
printf 'testing-passphrase-123\n' | sh "$backend" create-encrypted-dataset "$pool" unlimited | jq -e '.ok == true' >/dev/null
[ "$(zfs get -H -p -o value quota "$pool/unlimited")" = 0 ]
mdo zfs create "$pool/secrets/child"
if sh "$backend" lock-dataset "$pool/secrets" >"$test_root/child-error"; then exit 1; fi
jq -e '.ok == false and .message == "A child dataset is still mounted."' "$test_root/child-error" >/dev/null
[ "$(zfs get -H -o value mounted "$pool/secrets")" = yes ]
[ "$(zfs get -H -o value keystatus "$pool/secrets")" = available ]
mdo zfs unmount "$pool/secrets/child"
sh "$backend" lock-dataset "$pool/secrets" | jq -e '.ok == true' >/dev/null
[ "$(zfs get -H -o value keystatus "$pool/secrets")" = unavailable ]
if printf 'incorrect-passphrase\n' | sh "$backend" unlock-dataset "$pool/secrets" >"$test_root/wrong"; then exit 1; fi
jq -e '.ok == false' "$test_root/wrong" >/dev/null
if grep -q 'incorrect-passphrase' "$test_root/wrong"; then exit 1; fi
printf 'testing-passphrase-123\n' | sh "$backend" unlock-dataset "$pool/secrets" | jq -e '.ok == true' >/dev/null
[ "$(zfs get -H -o value keystatus "$pool/secrets")" = available ]
[ "$(zfs get -H -o value mounted "$pool/secrets")" = yes ]
if sh "$backend" destroy-dataset "$pool/secrets" wrong >"$test_root/confirmation"; then exit 1; fi
jq -e '.ok == false and .message == "Dataset confirmation did not match."' "$test_root/confirmation" >/dev/null
if sh "$backend" destroy-dataset "$pool" "$pool" >"$test_root/pool-error"; then exit 1; fi
jq -e '.ok == false' "$test_root/pool-error" >/dev/null
mdo zfs create "$pool/boot"
mdo zpool set "bootfs=$pool/boot" "$pool"
if sh "$backend" destroy-dataset "$pool/boot" "$pool/boot" >"$test_root/boot-error"; then exit 1; fi
jq -e '.ok == false and .message == "The pool\u0027s boot dataset cannot be deleted here."' "$test_root/boot-error" >/dev/null
if sh "$backend" destroy-dataset "$pool/secrets" "$pool/secrets" >"$test_root/child-delete-error"; then exit 1; fi
jq -e '.ok == false and .message == "Dataset has children or snapshots."' "$test_root/child-delete-error" >/dev/null
sh "$backend" destroy-dataset "$pool/secrets/child" "$pool/secrets/child" | jq -e '.ok == true' >/dev/null
mdo zfs snapshot "$pool/secrets@keep"
if sh "$backend" destroy-dataset "$pool/secrets" "$pool/secrets" >"$test_root/snapshot-error"; then exit 1; fi
jq -e '.ok == false and .message == "Dataset has children or snapshots."' "$test_root/snapshot-error" >/dev/null
mdo zfs destroy "$pool/secrets@keep"
sh "$backend" destroy-dataset "$pool/secrets" "$pool/secrets" | jq -e '.ok == true' >/dev/null
if zfs list -H -o name "$pool/secrets" >/dev/null 2>&1; then exit 1; fi
mdo zfs create -V 16M "$pool/testvolume"
sh "$backend" destroy-dataset "$pool/testvolume" "$pool/testvolume" | jq -e '.ok == true' >/dev/null
if zfs list -H -o name "$pool/testvolume" >/dev/null 2>&1; then exit 1; fi
printf '%s\n' 'Disposable ZFS encryption and dataset deletion tests passed.'
