#!/bin/sh

set -eu
PATH="/usr/local/bin:/usr/local/sbin:/usr/bin:/usr/sbin:/bin:/sbin${PATH:+:$PATH}"

action="${1:-snapshot}"
state_dir="${HOME}/.config/bsdrunner/zfs"
state_file="$state_dir/last-result.conf"

json_escape() {
    awk '
        BEGIN { first = 1 }
        {
            gsub(/\\/, "\\\\")
            gsub(/"/, "\\\"")
            gsub(/\t/, "\\t")
            gsub(/\r/, "")
            if (!first)
                printf "\\n"
            printf "%s", $0
            first = 0
        }
    '
}

run_privileged() {
    if command -v mdo >/dev/null 2>&1; then
        mdo "$@"
    else
        "$@"
    fi
}

valid_dataset() {
    case "${1:-}" in
        ""|*" "*|*@*|*";"*|*"|"*|*"&"*|*">"*|*"<"*|*"\\"*)
            return 1
            ;;
        *)
            return 0
            ;;
    esac
}

valid_snapshot() {
    case "${1:-}" in
        ""|*" "*|*@|@*|*@*@*|*";"*|*"|"*|*"&"*|*">"*|*"<"*|*"\\"*)
            return 1
            ;;
        *@*)
            return 0
            ;;
        *)
            return 1
            ;;
    esac
}

valid_snapshot_label() {
    case "${1:-}" in
        ""|*[!A-Za-z0-9_.-]*)
            return 1
            ;;
        *)
            return 0
            ;;
    esac
}

valid_dataset_child() {
    case "${1:-}" in
        ""|/*|*/|*//*|*[!A-Za-z0-9_./:-]*)
            return 1
            ;;
    esac

    old_ifs="$IFS"
    IFS='/'
    set -- $1
    IFS="$old_ifs"

    for segment do
        case "$segment" in
            ""|"."|"..")
                return 1
                ;;
        esac
    done

    return 0
}

valid_mountpoint() {
    case "${1:-}" in
        ""|inherit)
            return 0
            ;;
        none|legacy)
            return 0
            ;;
        /*)
            case "$1" in
                *" "*|*";"*|*"|"*|*"&"*|*">"*|*"<"*|*"\\"*|*'"'*)
                    return 1
                    ;;
                *)
                    return 0
                    ;;
            esac
            ;;
        *)
            return 1
            ;;
    esac
}

valid_size_value() {
    case "${1:-}" in
        ""|inherit|none)
            return 0
            ;;
        *[!0-9KkMmGgTtPpBb.]*|.*|*.*.*)
            return 1
            ;;
        *)
            return 0
            ;;
    esac
}

valid_compression_value() {
    case "${1:-}" in
        ""|inherit|on|off|lz4|zstd)
            return 0
            ;;
        *)
            return 1
            ;;
    esac
}

valid_on_off_inherit() {
    case "${1:-}" in
        ""|inherit|on|off)
            return 0
            ;;
        *)
            return 1
            ;;
    esac
}

valid_recordsize_value() {
    case "${1:-}" in
        ""|inherit|16K|32K|64K|128K|1M)
            return 0
            ;;
        *)
            return 1
            ;;
    esac
}

write_last_result() {
    tone="$1"
    message="$2"
    mkdir -p "$state_dir"
    {
        printf 'tone=%s\n' "$tone"
        printf 'message=%s\n' "$message"
        printf 'timestamp=%s\n' "$(date '+%Y-%m-%d %H:%M:%S %Z')"
    } >"$state_file"
}

last_result_value() {
    key="$1"
    [ -f "$state_file" ] || return 0
    awk -F '=' -v key="$key" '$1 == key { print substr($0, length(key) + 2); exit }' "$state_file"
}

emit_action_result() {
    ok="$1"
    message="$2"
    details="${3:-}"
    printf '{"ok":%s,"message":"%s","details":"%s"}\n' \
        "$ok" \
        "$(printf '%s' "$message" | json_escape)" \
        "$(printf '%s' "$details" | json_escape)"
}

emit_pool_json() {
    if ! command -v zpool >/dev/null 2>&1; then
        printf '[]'
        return
    fi

    zpool list -H -o name,size,alloc,free,cap,health 2>/dev/null |
    awk -F '\t' '
        function esc(value) {
            gsub(/\\/, "\\\\", value)
            gsub(/"/, "\\\"", value)
            return value
        }
        BEGIN { printf "["; first = 1 }
        NF >= 6 {
            if (!first) printf ","
            first = 0
            printf "{\"name\":\"%s\",\"size\":\"%s\",\"alloc\":\"%s\",\"free\":\"%s\",\"cap\":\"%s\",\"health\":\"%s\"}", esc($1), esc($2), esc($3), esc($4), esc($5), esc($6)
        }
        END { printf "]" }
    '
}

emit_dataset_json() {
    if ! command -v zfs >/dev/null 2>&1; then
        printf '[]'
        return
    fi

    zfs list -H -t filesystem,volume -o name,used,avail,refer,mountpoint,type,encryption,keystatus,keyformat,keylocation,encryptionroot,pbkdf2iters 2>/dev/null |
    awk -F '\t' '
        function esc(value) {
            gsub(/\\/, "\\\\", value)
            gsub(/"/, "\\\"", value)
            return value
        }
        BEGIN { printf "["; first = 1 }
        NF >= 12 {
            if (!first) printf ","
            first = 0
            printf "{\"name\":\"%s\",\"used\":\"%s\",\"avail\":\"%s\",\"refer\":\"%s\",\"mountpoint\":\"%s\",\"type\":\"%s\",\"encryption\":\"%s\",\"keystatus\":\"%s\",\"keyformat\":\"%s\",\"keylocation\":\"%s\",\"encryptionroot\":\"%s\",\"pbkdf2iters\":\"%s\"}", esc($1), esc($2), esc($3), esc($4), esc($5), esc($6), esc($7), esc($8), esc($9), esc($10), esc($11), esc($12)
        }
        END { printf "]" }
    '
}

emit_snapshot_json() {
    if ! command -v zfs >/dev/null 2>&1; then
        printf '[]'
        return
    fi

    zfs list -H -t snapshot -o name,used,refer,creation -s creation 2>/dev/null |
    tail -n 100 |
    awk -F '\t' '
        function esc(value) {
            gsub(/\\/, "\\\\", value)
            gsub(/"/, "\\\"", value)
            return value
        }
        BEGIN { printf "["; first = 1 }
        NF >= 4 {
            dataset = $1
            label = $1
            sub(/@.*/, "", dataset)
            sub(/.*@/, "", label)
            if (!first) printf ","
            first = 0
            printf "{\"name\":\"%s\",\"dataset\":\"%s\",\"snapshot\":\"%s\",\"used\":\"%s\",\"refer\":\"%s\",\"created\":\"%s\"}", esc($1), esc(dataset), esc(label), esc($2), esc($3), esc($4)
        }
        END { printf "]" }
    '
}

emit_snapshot() {
    last_tone="$(last_result_value tone)"
    last_message="$(last_result_value message)"
    last_timestamp="$(last_result_value timestamp)"

    [ -n "$last_tone" ] || last_tone="info"
    [ -n "$last_message" ] || last_message="Loaded ZFS status."

    printf '{'
    printf '"ok":true,'
    printf '"message":"%s",' "$(printf '%s' "$last_message" | json_escape)"
    printf '"tools":{"zfs":%s,"zpool":%s},' \
        "$(if command -v zfs >/dev/null 2>&1; then printf true; else printf false; fi)" \
        "$(if command -v zpool >/dev/null 2>&1; then printf true; else printf false; fi)"
    printf '"pools":'
    emit_pool_json
    printf ',"datasets":'
    emit_dataset_json
    printf ',"snapshots":'
    emit_snapshot_json
    printf ',"last_result":{"tone":"%s","message":"%s","timestamp":"%s"}' \
        "$(printf '%s' "$last_tone" | json_escape)" \
        "$(printf '%s' "$last_message" | json_escape)" \
        "$(printf '%s' "$last_timestamp" | json_escape)"
    printf '}\n'
}

do_create_snapshot() {
    dataset="$1"
    label="${2:-}"
    recursive="${3:-}"

    valid_dataset "$dataset" || {
        emit_action_result false "Invalid dataset name." "Select a filesystem or volume from the list."
        exit 1
    }

    if [ -z "$label" ]; then
        label="bsdrunner-$(date '+%Y%m%d-%H%M%S')"
    fi

    valid_snapshot_label "$label" || {
        emit_action_result false "Invalid snapshot label." "Use only letters, numbers, dot, underscore, or hyphen."
        exit 1
    }

    snapshot_name="${dataset}@${label}"

    case "$recursive" in
        ""|recursive)
            ;;
        *)
            emit_action_result false "Invalid recursive option." "Use the confirmation checkbox to create recursive snapshots."
            exit 1
            ;;
    esac

    if [ "$recursive" = "recursive" ]; then
        if output="$(run_privileged zfs snapshot -r "$snapshot_name" 2>&1)"; then
            write_last_result "success" "Created recursive snapshot ${snapshot_name}."
            emit_action_result true "Created recursive snapshot ${snapshot_name}." "$output"
        else
            write_last_result "error" "Unable to create recursive snapshot."
            emit_action_result false "Unable to create recursive snapshot." "$output"
            exit 1
        fi
    elif output="$(run_privileged zfs snapshot "$snapshot_name" 2>&1)"; then
        write_last_result "success" "Created snapshot ${snapshot_name}."
        emit_action_result true "Created snapshot ${snapshot_name}." "$output"
    else
        write_last_result "error" "Unable to create snapshot."
        emit_action_result false "Unable to create snapshot." "$output"
        exit 1
    fi
}

do_create_dataset() {
    parent_dataset="$1"
    child_name="$2"
    mountpoint="${3:-}"
    quota="${4:-}"
    reservation="${5:-}"
    compression="${6:-}"
    atime="${7:-}"
    recordsize="${8:-}"

    valid_dataset "$parent_dataset" || {
        emit_action_result false "Invalid parent dataset." "Select an existing filesystem dataset from the list."
        exit 1
    }

    valid_dataset_child "$child_name" || {
        emit_action_result false "Invalid dataset name." "Use a relative dataset name or path, such as jails/dan."
        exit 1
    }

    valid_mountpoint "$mountpoint" || {
        emit_action_result false "Invalid mountpoint." "Use an absolute path, none, legacy, or leave it blank."
        exit 1
    }

    valid_size_value "$quota" || {
        emit_action_result false "Invalid quota." "Use values like 10G, 500M, none, or leave it blank."
        exit 1
    }

    valid_size_value "$reservation" || {
        emit_action_result false "Invalid reservation." "Use values like 10G, 500M, none, or leave it blank."
        exit 1
    }

    valid_compression_value "$compression" || {
        emit_action_result false "Invalid compression option." "Use inherit, on, off, lz4, or zstd."
        exit 1
    }

    valid_on_off_inherit "$atime" || {
        emit_action_result false "Invalid atime option." "Use inherit, on, or off."
        exit 1
    }

    valid_recordsize_value "$recordsize" || {
        emit_action_result false "Invalid recordsize option." "Use inherit, 16K, 32K, 64K, 128K, or 1M."
        exit 1
    }

    if ! zfs list -H -o name "$parent_dataset" >/dev/null 2>&1; then
        emit_action_result false "Parent dataset was not found." "$parent_dataset"
        exit 1
    fi

    parent_type="$(zfs get -H -o value type "$parent_dataset" 2>/dev/null || true)"
    if [ "$parent_type" != "filesystem" ]; then
        emit_action_result false "Parent must be a filesystem dataset." "Volumes cannot contain child datasets."
        exit 1
    fi

    dataset_name="${parent_dataset}/${child_name}"
    if zfs list -H -o name "$dataset_name" >/dev/null 2>&1; then
        emit_action_result false "Dataset already exists." "$dataset_name"
        exit 1
    fi

    set -- zfs create -p
    [ -z "$mountpoint" ] || [ "$mountpoint" = "inherit" ] || set -- "$@" -o "mountpoint=$mountpoint"
    [ -z "$quota" ] || [ "$quota" = "inherit" ] || set -- "$@" -o "quota=$quota"
    [ -z "$reservation" ] || [ "$reservation" = "inherit" ] || set -- "$@" -o "reservation=$reservation"
    [ -z "$compression" ] || [ "$compression" = "inherit" ] || set -- "$@" -o "compression=$compression"
    [ -z "$atime" ] || [ "$atime" = "inherit" ] || set -- "$@" -o "atime=$atime"
    [ -z "$recordsize" ] || [ "$recordsize" = "inherit" ] || set -- "$@" -o "recordsize=$recordsize"

    if output="$(run_privileged "$@" "$dataset_name" 2>&1)"; then
        write_last_result "success" "Created dataset ${dataset_name}."
        emit_action_result true "Created dataset ${dataset_name}." "$output"
    else
        write_last_result "error" "Unable to create dataset."
        emit_action_result false "Unable to create dataset." "$output"
        exit 1
    fi
}

# Secrets arrive on stdin, which ZFS accepts for keylocation=prompt. Do not
# capture or echo command output from these operations: it may contain input.
do_create_encrypted_dataset() {
    parent="$1" child="$2" quota="${3:-}"
    valid_dataset "$parent" && valid_dataset_child "$child" || {
        emit_action_result false "Invalid dataset name." "Choose an existing parent and a single child name."
        exit 1
    }
    case "$child" in */*) emit_action_result false "Invalid dataset name." "Use a single child name."; exit 1 ;; esac
    if [ -n "$quota" ] && { ! printf '%s\n' "$quota" | LC_ALL=C grep -Eq '^[0-9]+([.][0-9]+)?[KkMmGgTtPp]?[Bb]?$' || ! printf '%s\n' "$quota" | awk '{ exit !($0 + 0 > 0) }'; }; then
        emit_action_result false "Invalid maximum size." "Use a positive size such as 50G, or leave it blank."
        exit 1
    fi
    [ "$(zfs get -H -o value type "$parent" 2>/dev/null || true)" = filesystem ] || {
        emit_action_result false "Parent must be an existing filesystem dataset." ""; exit 1
    }
    dataset="${parent}/${child}"
    if zfs list -H -o name "$dataset" >/dev/null 2>&1; then
        emit_action_result false "Dataset already exists." "$dataset"; exit 1
    fi
    set -- zfs create -o encryption=aes-256-gcm -o keyformat=passphrase -o keylocation=prompt
    [ -z "$quota" ] || set -- "$@" -o "quota=$quota"
    if run_privileged "$@" "$dataset" >/dev/null 2>&1; then
        write_last_result success "Created encrypted dataset ${dataset}."
        emit_action_result true "Created encrypted dataset ${dataset}." "The key is loaded. Check mountpoint and filesystem permissions before use."
    else
        if zfs list -H -o name "$dataset" >/dev/null 2>&1; then
            write_last_result warning "Dataset ${dataset} exists, but creation did not complete successfully."
            emit_action_result false "Dataset exists, but creation did not complete successfully." "Inspect its encryption properties and mount status before retrying."
        else
            write_last_result error "Unable to create encrypted dataset."
            emit_action_result false "Unable to create encrypted dataset." "Check the passphrase, permissions, parent, and pool status."
        fi
        exit 1
    fi
}

check_encryption_root() {
    dataset="$1"
    valid_dataset "$dataset" || return 1
    [ "$(zfs get -H -o value type "$dataset" 2>/dev/null || true)" = filesystem ] || return 1
    [ "$(zfs get -H -o value encryptionroot "$dataset" 2>/dev/null || true)" = "$dataset" ] || return 1
    [ "$(zfs get -H -o value keyformat "$dataset" 2>/dev/null || true)" = passphrase ] || return 1
    [ "$(zfs get -H -o value keylocation "$dataset" 2>/dev/null || true)" = prompt ] || return 1
}

do_unlock_dataset() {
    check_encryption_root "$1" || { emit_action_result false "Select a passphrase-based encryption root." "Only datasets with a prompt key location are supported."; exit 1; }
    [ "$(zfs get -H -o value keystatus "$dataset" 2>/dev/null || true)" = unavailable ] || {
        emit_action_result false "The encryption key is already loaded." ""; exit 1
    }
    if ! run_privileged zfs load-key "$dataset" >/dev/null 2>&1; then
        emit_action_result false "Unable to unlock dataset." "Check the passphrase and permissions."; exit 1
    fi
    mountpoint="$(zfs get -H -o value mountpoint "$dataset" 2>/dev/null || true)"
    canmount="$(zfs get -H -o value canmount "$dataset" 2>/dev/null || true)"
    case "$mountpoint:$canmount" in
        none:*|legacy:*|*:off) ;;
        *) if ! run_privileged zfs mount "$dataset" >/dev/null 2>&1; then
            write_last_result warning "Key loaded for ${dataset}, but mounting failed."
            emit_action_result false "Key loaded, but mounting failed." "The key remains loaded; check the mountpoint and permissions."
            exit 1
        fi ;;
    esac
    write_last_result success "Unlocked ${dataset}."
    emit_action_result true "Unlocked ${dataset}." "The key is loaded. Separately mounted child datasets may need to be mounted."
}

do_lock_dataset() {
    check_encryption_root "$1" || { emit_action_result false "Select a passphrase-based encryption root." "Only datasets with a prompt key location are supported."; exit 1; }
    [ "$(zfs get -H -o value keystatus "$dataset" 2>/dev/null || true)" = available ] || {
        emit_action_result false "The encryption key is already unloaded." ""; exit 1
    }
    mountpoint="$(zfs get -H -o value mountpoint "$dataset" 2>/dev/null || true)"
    case "$mountpoint" in
        /|/usr|/var|/home|"$HOME") emit_action_result false "Cannot lock a system or current home dataset here." "Use a recovery environment for system datasets."; exit 1 ;;
    esac
    case "$HOME/" in "$mountpoint"/*) emit_action_result false "Cannot lock a dataset containing the current home." "Use a recovery environment."; exit 1 ;; esac
    descendants="$(zfs list -H -r -t filesystem -o name,mounted "$dataset" 2>/dev/null)" || {
        emit_action_result false "Unable to inspect child datasets." "No datasets were unmounted."
        exit 1
    }
    if printf '%s\n' "$descendants" | awk -F '\t' -v root="$dataset" '$1 != root && $2 == "yes" { found=1 } END { exit !found }'; then
        emit_action_result false "A child dataset is still mounted." "Unmount child datasets before locking this encryption root."
        exit 1
    fi
    was_mounted="$(zfs get -H -o value mounted "$dataset" 2>/dev/null || true)"
    if [ "$was_mounted" = yes ] && ! run_privileged zfs unmount "$dataset" >/dev/null 2>&1; then
        emit_action_result false "Unable to unmount dataset." "Close files and applications using it; no forced unmount was attempted."
        exit 1
    fi
    if ! run_privileged zfs unload-key "$dataset" >/dev/null 2>&1; then
        if [ "$was_mounted" = yes ] && ! run_privileged zfs mount "$dataset" >/dev/null 2>&1; then
            emit_action_result false "Key remains loaded and remount failed." "The dataset is unmounted; check its mountpoint and any dependent datasets."
        else
            emit_action_result false "Unable to unload the key." "The key remains loaded; check dependent datasets and open volumes."
        fi
        exit 1
    fi
    write_last_result success "Locked ${dataset}."
    emit_action_result true "Locked ${dataset}." "The encryption key is unloaded."
}

do_destroy_dataset() {
    dataset="$1" confirmation="$2"
    if ! printf '%s\n' "$dataset" | LC_ALL=C grep -Eq '^[A-Za-z0-9][A-Za-z0-9_.:-]*(/[A-Za-z0-9_.:%-]+)+$'; then
        emit_action_result false "Invalid dataset name." "Select a child dataset; pool roots cannot be deleted here."
        exit 1
    fi
    [ "$confirmation" = "$dataset" ] || {
        emit_action_result false "Dataset confirmation did not match." "Type the full dataset name exactly."
        exit 1
    }
    case "$dataset" in */ROOT|*/ROOT/*) emit_action_result false "Boot environment datasets cannot be deleted here." "Use the boot environment manager."; exit 1 ;; esac
    bootfs="$(zpool get -H -o value bootfs "${dataset%%/*}" 2>/dev/null)" || {
        emit_action_result false "Unable to inspect the pool's boot dataset." "Nothing was deleted."; exit 1
    }
    case "$bootfs" in "$dataset"|"$dataset"/*) emit_action_result false "The pool's boot dataset cannot be deleted here." "Nothing was deleted."; exit 1 ;; esac
    type="$(zfs get -H -o value type "$dataset" 2>/dev/null || true)"
    case "$type" in filesystem|volume) ;; *) emit_action_result false "Dataset was not found." "$dataset"; exit 1 ;; esac
    mounts="$(mount -p 2>/dev/null)" || { emit_action_result false "Unable to inspect mounted filesystems." "Nothing was deleted."; exit 1; }
    if [ "$type" = filesystem ]; then
        mountpoint="$(zfs get -H -o value mountpoint "$dataset" 2>/dev/null || true)"
        [ -n "$mountpoint" ] || { emit_action_result false "Unable to inspect dataset mountpoint." "Nothing was deleted."; exit 1; }
        case "$mountpoint" in /|/usr|/var|/home|/boot|"$HOME") emit_action_result false "System or current home datasets cannot be deleted here." "Nothing was deleted."; exit 1 ;; esac
        case "$HOME/" in "$mountpoint"/*) emit_action_result false "A dataset containing the current home cannot be deleted here." "Nothing was deleted."; exit 1 ;; esac
        active_mount="$(printf '%s\n' "$mounts" | awk -v name="$dataset" '$1 == name {print $2; exit}')"
        case "$active_mount" in /|/usr|/var|/home|/boot|"$HOME") emit_action_result false "System or current home datasets cannot be deleted here." "Nothing was deleted."; exit 1 ;; esac
        if [ -n "$active_mount" ]; then
            case "$HOME/" in "$active_mount"/*) emit_action_result false "A dataset containing the current home cannot be deleted here." "Nothing was deleted."; exit 1 ;; esac
        fi
    else
        swaps="$(swapinfo -k 2>/dev/null)" || { emit_action_result false "Unable to inspect swap devices." "Nothing was deleted."; exit 1; }
        if printf '%s\n' "$swaps" | awk -v device="/dev/zvol/$dataset" '$1 == device { found=1 } END { exit !found }' ||
           printf '%s\n' "$mounts" | awk -v device="/dev/zvol/$dataset" '$1 == device { found=1 } END { exit !found }'; then
            emit_action_result false "This volume is in use." "Unmount it or disable swap before deleting it."
            exit 1
        fi
    fi
    dependents="$(zfs list -H -r -t filesystem,volume,snapshot -o name "$dataset" 2>/dev/null)" || {
        emit_action_result false "Unable to inspect dataset dependencies." "Nothing was deleted."
        exit 1
    }
    if printf '%s\n' "$dependents" | awk -v root="$dataset" 'NF && $0 != root { found=1 } END { exit !found }'; then
        emit_action_result false "Dataset has children or snapshots." "Remove or move its dependents separately before deleting it. Nothing was deleted."
        exit 1
    fi
    if ! preview="$(run_privileged zfs destroy -nv "$dataset" 2>&1)"; then
        emit_action_result false "Dataset cannot be deleted." "$preview"
        exit 1
    fi
    if output="$(run_privileged zfs destroy "$dataset" 2>&1)"; then
        write_last_result warning "Deleted dataset ${dataset}."
        emit_action_result true "Deleted dataset ${dataset}." "$output"
    else
        write_last_result error "Unable to delete dataset."
        emit_action_result false "Unable to delete dataset." "$output"
        exit 1
    fi
}

do_destroy_snapshot() {
    snapshot_name="$1"
    valid_snapshot "$snapshot_name" || {
        emit_action_result false "Invalid snapshot name." "Select a snapshot from the list."
        exit 1
    }

    if output="$(run_privileged zfs destroy "$snapshot_name" 2>&1)"; then
        write_last_result "warning" "Destroyed snapshot ${snapshot_name}."
        emit_action_result true "Destroyed snapshot ${snapshot_name}." "$output"
    else
        write_last_result "error" "Unable to destroy snapshot."
        emit_action_result false "Unable to destroy snapshot." "$output"
        exit 1
    fi
}

do_rollback_snapshot() {
    snapshot_name="$1"
    valid_snapshot "$snapshot_name" || {
        emit_action_result false "Invalid snapshot name." "Select a snapshot from the list."
        exit 1
    }

    if output="$(run_privileged zfs rollback "$snapshot_name" 2>&1)"; then
        write_last_result "warning" "Rolled back to ${snapshot_name}."
        emit_action_result true "Rolled back to ${snapshot_name}." "$output"
    else
        write_last_result "error" "Unable to roll back snapshot."
        emit_action_result false "Unable to roll back snapshot." "$output"
        exit 1
    fi
}

case "$action" in
    snapshot)
        emit_snapshot
        ;;
    create-snapshot)
        do_create_snapshot "${2:-}" "${3:-}" "${4:-}"
        ;;
    create-dataset)
        do_create_dataset "${2:-}" "${3:-}" "${4:-}" "${5:-}" "${6:-}" "${7:-}" "${8:-}" "${9:-}"
        ;;
    create-encrypted-dataset) do_create_encrypted_dataset "${2:-}" "${3:-}" "${4:-}" ;;
    unlock-dataset) do_unlock_dataset "${2:-}" ;;
    lock-dataset) do_lock_dataset "${2:-}" ;;
    destroy-dataset) do_destroy_dataset "${2:-}" "${3:-}" ;;
    destroy-snapshot)
        do_destroy_snapshot "${2:-}"
        ;;
    rollback-snapshot)
        do_rollback_snapshot "${2:-}"
        ;;
    *)
        emit_action_result false "Unknown ZFS action." "$action"
        exit 1
        ;;
esac
