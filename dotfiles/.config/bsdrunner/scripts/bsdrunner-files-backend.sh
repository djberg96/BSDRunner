#!/bin/sh

set -eu

PATH="/usr/local/bin:/usr/local/sbin:/usr/bin:/usr/sbin:/bin:/sbin${PATH:+:$PATH}"
places_file="${BSDRUNNER_FILES_PLACES:-$HOME/.config/bsdrunner/files-places}"

json_string() {
    printf '%s' "${1:-}" | awk '
        BEGIN { printf "\"" }
        {
            if (NR > 1)
                printf "\\n"
            for (i = 1; i <= length($0); i += 1) {
                c = substr($0, i, 1)
                if (c == "\\")
                    printf "\\\\"
                else if (c == "\"")
                    printf "\\\""
                else if (c == "\b")
                    printf "\\b"
                else if (c == "\f")
                    printf "\\f"
                else if (c == "\r")
                    printf "\\r"
                else if (c == "\t")
                    printf "\\t"
                else
                    printf "%s", c
            }
        }
        END { printf "\"" }
    '
}

path_hex() {
    LC_ALL=C printf '%s' "${1:-}" | od -An -tx1 | tr -d ' \n'
}

path_token() {
    printf '@hex:%s' "$(path_hex "${1:-}")"
}

hex_to_path() {
    hex="${1:-}"
    case "$hex" in
        ""|*[!0123456789abcdefABCDEF]*)
            return 1
            ;;
    esac
    [ $(( ${#hex} % 2 )) -eq 0 ] || return 1
    LC_ALL=C awk -v hex="$hex" '
        function hexval(ch) {
            return index("0123456789abcdef", tolower(ch)) - 1
        }
        function byteval(pair) {
            return hexval(substr(pair, 1, 1)) * 16 + hexval(substr(pair, 2, 1))
        }
        BEGIN {
            for (i = 1; i <= length(hex); i += 2)
                printf "%c", byteval(substr(hex, i, 2))
        }
    '
}

expand_path_ref() {
    raw="${1:-$HOME}"
    case "$raw" in
        @hex:*)
            hex_to_path "${raw#@hex:}"
            ;;
        *)
            expand_path "$raw"
            ;;
    esac
}

safe_bytes_label() {
    LC_ALL=C printf '%s' "${1:-}" | od -An -tx1 | tr -d ' \n' | awk '
        function hexval(ch) {
            return index("0123456789abcdef", tolower(ch)) - 1
        }
        function byteval(pair) {
            return hexval(substr(pair, 1, 1)) * 16 + hexval(substr(pair, 2, 1))
        }
        BEGIN {
            out = ""
        }
        {
            for (i = 1; i <= length($0); i += 2) {
                pair = substr($0, i, 2)
                value = byteval(pair)
                if (value >= 32 && value <= 126 && value != 92)
                    out = out sprintf("%c", value)
                else
                    out = out "\\x" tolower(pair)
            }
        }
        END {
            printf "%s", out
        }
    '
}

json_error() {
    message="${1:-Unable to load directory.}"
    printf '{"ok":false,"message":%s,"path":"","parent":"","entries":[]}\n' "$(json_string "$(safe_bytes_label "$message")")"
}

json_action() {
    ok="${1:-true}"
    message="${2:-Done.}"
    path="${3:-}"
    printf '{"ok":%s,"message":%s,"path":%s,"parent":"","entries":[]}\n' \
        "$ok" \
        "$(json_string "$(safe_bytes_label "$message")")" \
        "$(json_string "$(safe_bytes_label "$path")")"
}

expand_path() {
    raw="${1:-$HOME}"
    case "$raw" in
        "~")
            printf '%s\n' "$HOME"
            ;;
        "~/"*)
            printf '%s/%s\n' "$HOME" "${raw#~/}"
            ;;
        *)
            printf '%s\n' "$raw"
            ;;
    esac
}

resolve_directory() {
    raw="$(expand_path_ref "${1:-$HOME}")"
    [ -n "$raw" ] || raw="$HOME"
    [ -d "$raw" ] || return 1
    (unset CDPATH; cd -P -- "$raw" 2>/dev/null && pwd -P)
}

clean_name() {
    name="${1:-}"
    case "$name" in
        ""|"."|".."|*/*)
            return 1
            ;;
    esac
    printf '%s\n' "$name"
}

unique_destination() {
    target_dir="$1"
    target_name="$2"
    destination="$target_dir/$target_name"
    if [ ! -e "$destination" ] && [ ! -L "$destination" ]; then
        printf '%s\n' "$destination"
        return 0
    fi

    suffix=1
    while :; do
        destination="$target_dir/$target_name.$suffix"
        if [ ! -e "$destination" ] && [ ! -L "$destination" ]; then
            printf '%s\n' "$destination"
            return 0
        fi
        suffix=$((suffix + 1))
    done
}

stat_size() {
    stat -f '%z' "$1" 2>/dev/null || stat -c '%s' "$1" 2>/dev/null || printf '0'
}

stat_mtime() {
    stat -f '%Sm' -t '%Y-%m-%d %H:%M' "$1" 2>/dev/null \
        || stat -c '%y' "$1" 2>/dev/null | awk '{ print $1 " " substr($2, 1, 5) }' \
        || printf ''
}

size_label() {
    bytes="${1:-0}"
    awk -v bytes="$bytes" '
        BEGIN {
            value = bytes + 0
            split("B KiB MiB GiB TiB", units, " ")
            unit = 1
            while (value >= 1024 && unit < 5) {
                value = value / 1024
                unit += 1
            }
            if (unit == 1)
                printf "%d B", value
            else
                printf "%.1f %s", value, units[unit]
        }
    '
}

entry_kind() {
    if [ -L "$1" ]; then
        printf 'symlink'
    elif [ -d "$1" ]; then
        printf 'directory'
    elif [ -f "$1" ]; then
        printf 'file'
    else
        printf 'other'
    fi
}

is_image_path() {
    extension="$(printf '%s' "${1##*.}" | LC_ALL=C tr '[:upper:]' '[:lower:]')"
    case "$extension" in
        png|jpg|jpeg|gif|webp|bmp|tif|tiff|svg)
            return 0
            ;;
        *)
            return 1
            ;;
    esac
}

launch_and_check() {
    opener_label="$1"
    shift
    target="$1"
    shift

    stderr_tmp="${TMPDIR:-/tmp}/bsdrunner-files-open.$$"
    rm -f "$stderr_tmp"

    if [ "$#" -gt 0 ]; then
        "$@" "$target" >/dev/null 2>"$stderr_tmp" &
    else
        "$opener_label" "$target" >/dev/null 2>"$stderr_tmp" &
    fi

    opener_pid=$!
    sleep 1

    if kill -0 "$opener_pid" >/dev/null 2>&1; then
        rm -f "$stderr_tmp"
        return 0
    fi

    opener_status=0
    wait "$opener_pid" || opener_status=$?
    if [ "$opener_status" -eq 0 ]; then
        rm -f "$stderr_tmp"
        return 0
    fi

    opener_error="$(safe_bytes_label "$(cat "$stderr_tmp" 2>/dev/null || printf '')")"
    rm -f "$stderr_tmp"
    [ -n "$opener_error" ] || opener_error="$opener_label exited with status $opener_status."
    return 1
}

launch_image_fallback() {
    target="$1"

    for opener in \
        imv \
        ristretto \
        eog \
        loupe \
        gwenview \
        nsxiv \
        sxiv \
        feh \
        gimp \
        krita \
        firefox
    do
        command -v "$opener" >/dev/null 2>&1 || continue
        launch_and_check "$opener" "$target" "$opener" && {
            json_action true "Opened ${target##*/} with $opener." "$target"
            return 0
        }
    done

    return 1
}

entry_json_line() {
    entry="$1"
    name="${entry##*/}"
    entry_hex="$(path_hex "$entry")"
    kind="$(entry_kind "$entry")"
    hidden=false
    case "$name" in
        .*) hidden=true ;;
    esac

    if [ "$kind" = "directory" ]; then
        bytes=0
    else
        bytes="$(stat_size "$entry")"
    fi
    mtime="$(stat_mtime "$entry")"

    readable=false
    writable=false
    executable=false
    [ -r "$entry" ] && readable=true
    [ -w "$entry" ] && writable=true
    [ -x "$entry" ] && executable=true

    sort_kind=1
    [ "$kind" = "directory" ] && sort_kind=0

    LC_ALL=C awk -v hex="$entry_hex" -v kind="$kind" -v hidden="$hidden" \
        -v bytes="$bytes" -v mtime="$mtime" -v readable="$readable" \
        -v writable="$writable" -v executable="$executable" -v sort_kind="$sort_kind" '
        function label(value,    i, pair, n, result) {
            result = ""
            for (i = 1; i <= length(value); i += 2) {
                pair = substr(value, i, 2)
                n = (index("0123456789abcdef", substr(pair, 1, 1)) - 1) * 16 + index("0123456789abcdef", substr(pair, 2, 1)) - 1
                if (n >= 32 && n <= 126 && n != 92)
                    result = result sprintf("%c", n)
                else
                    result = result "\\x" pair
            }
            return result
        }
        function quote(value) {
            gsub(/\\/, "\\\\", value)
            gsub(/"/, "\\\"", value)
            return "\"" value "\""
        }
        BEGIN {
            name_hex = ""
            for (i = 1; i <= length(hex); i += 2) {
                pair = substr(hex, i, 2)
                name_hex = pair == "2f" ? "" : name_hex pair
            }
            name = label(name_hex)
            path = label(hex)
            size = bytes + 0
            split("B KiB MiB GiB TiB", units, " ")
            unit = 1
            while (size >= 1024 && unit < 5) { size /= 1024; unit++ }
            size_label = kind == "directory" ? "Folder" : (unit == 1 ? sprintf("%d B", size) : sprintf("%.1f %s", size, units[unit]))
            printf "%s\t%s\t", sort_kind, tolower(name)
            printf "{\"name\":%s,\"display_name\":%s,\"path\":%s,\"display_path\":%s,", quote(name), quote(name), quote(path), quote(path)
            printf "\"path_token\":%s,\"kind\":%s,\"hidden\":%s,", quote("@hex:" hex), quote(kind), hidden
            printf "\"size_bytes\":%s,\"size_label\":%s,\"mtime_label\":%s,", bytes, quote(size_label), quote(mtime)
            printf "\"readable\":%s,\"writable\":%s,\"executable\":%s}\n", readable, writable, executable
        }
    '
}

shortcut_json_line() {
    shortcut_label="$1"
    shortcut_path="$2"
    [ -d "$shortcut_path" ] || return 0
    printf '{"label":%s,"path":%s}\n' "$(json_string "$shortcut_label")" "$(json_string "$shortcut_path")"
}

canonical_path() {
    candidate="${1:-}"
    [ -d "$candidate" ] || return 1
    (unset CDPATH; cd -P -- "$candidate" 2>/dev/null && pwd -P)
}

shortcut_seen() {
    shortcut_path="$1"
    shortcut_real="$(canonical_path "$shortcut_path" 2>/dev/null || printf '%s\n' "$shortcut_path")"
    grep -F "\"real_path\":$(json_string "$shortcut_real")" "$shortcut_tmp" >/dev/null 2>&1
}

add_shortcut() {
    shortcut_label="$1"
    shortcut_path="$2"
    [ -d "$shortcut_path" ] || return 0
    shortcut_real="$(canonical_path "$shortcut_path" 2>/dev/null || printf '%s\n' "$shortcut_path")"
    shortcut_seen "$shortcut_path" && return 0
    printf '{"label":%s,"path":%s,"real_path":%s}\n' \
        "$(json_string "$shortcut_label")" \
        "$(json_string "$shortcut_path")" \
        "$(json_string "$shortcut_real")" >> "$shortcut_tmp"
}

add_media_shortcuts() {
    for media_root in \
        "/media" \
        "/mnt" \
        "/run/media/${USER:-}" \
        "/var/run/media/${USER:-}" \
        "/Volumes"
    do
        [ -d "$media_root" ] || continue
        for media_entry in "$media_root"/*; do
            [ -d "$media_entry" ] || continue
            [ "${media_entry##*/}" = "home" ] && [ -d "$HOME" ] && continue
            add_shortcut "${media_entry##*/} (${media_root##*/})" "$media_entry"
        done
    done
}

place_label() {
    place_path="${1:-}"
    if [ "$place_path" = "$HOME" ]; then
        printf 'Home'
    elif [ "$place_path" = "$HOME/.local/share/Trash/files" ]; then
        printf 'Trash'
    elif [ "$place_path" = "/" ]; then
        printf '/'
    else
        printf '%s' "${place_path##*/}"
    fi
}

add_custom_shortcuts() {
    [ -f "$places_file" ] || return 0
    while IFS= read -r custom_place || [ -n "$custom_place" ]; do
        [ -n "$custom_place" ] || continue
        custom_path="$(expand_path "$custom_place")"
        [ -d "$custom_path" ] || continue
        custom_real="$(canonical_path "$custom_path" 2>/dev/null || printf '%s\n' "$custom_path")"
        add_shortcut "$(place_label "$custom_real")" "$custom_real"
    done < "$places_file"
}

add_default_shortcuts() {
    add_shortcut "Home" "$HOME"
    add_shortcut "Desktop" "$HOME/Desktop"
    add_shortcut "Downloads" "$HOME/Downloads"
    add_shortcut "Documents" "$HOME/Documents"
    add_shortcut "Pictures" "$HOME/Pictures"
    mkdir -p "$HOME/.local/share/Trash/files" "$HOME/.local/share/Trash/info"
    add_shortcut "Trash" "$HOME/.local/share/Trash/files"
}

print_shortcuts() {
    first=true
    while IFS= read -r line; do
        [ -n "$line" ] || continue
        if [ "$first" = true ]; then
            first=false
        else
            printf ','
        fi
        printf '%s' "$line"
    done < "$shortcut_tmp"
}

discover_shortcuts() {
    shortcut_tmp="${TMPDIR:-/tmp}/bsdrunner-files-shortcuts.$$"
    trap 'rm -f "$shortcut_tmp"' EXIT HUP INT TERM
    : > "$shortcut_tmp"
    add_default_shortcuts
    add_custom_shortcuts
    add_media_shortcuts
    printf '{"ok":true,"shortcuts":['
    print_shortcuts
    printf ']}\n'
}

default_place_seen() {
    target_real="$1"
    for default_place in \
        "$HOME" \
        "$HOME/Desktop" \
        "$HOME/Downloads" \
        "$HOME/Documents" \
        "$HOME/Pictures" \
        "$HOME/.local/share/Trash/files"
    do
        [ -d "$default_place" ] || continue
        default_real="$(canonical_path "$default_place" 2>/dev/null || printf '%s\n' "$default_place")"
        [ "$target_real" = "$default_real" ] && return 0
    done
    return 1
}

custom_place_seen() {
    target_real="$1"
    [ -f "$places_file" ] || return 1
    while IFS= read -r custom_place || [ -n "$custom_place" ]; do
        [ -n "$custom_place" ] || continue
        custom_path="$(expand_path "$custom_place")"
        [ -d "$custom_path" ] || continue
        custom_real="$(canonical_path "$custom_path" 2>/dev/null || printf '%s\n' "$custom_path")"
        [ "$target_real" = "$custom_real" ] && return 0
    done < "$places_file"
    return 1
}

snapshot() {
    path="$(resolve_directory "${1:-$HOME}")" || {
        json_error "Path is not a readable directory: ${1:-$HOME}"
        exit 1
    }

    if ! [ -r "$path" ]; then
        json_error "Directory is not readable: $path"
        exit 1
    fi

    parent="$(dirname "$path")"
    [ "$path" = "/" ] && parent="/"

    entry_tmp="${TMPDIR:-/tmp}/bsdrunner-files-entries.$$"
    shortcut_tmp="${TMPDIR:-/tmp}/bsdrunner-files-shortcuts.$$"
    trap 'rm -f "$entry_tmp" "$shortcut_tmp"' EXIT HUP INT TERM
    : > "$entry_tmp"
    : > "$shortcut_tmp"

    if [ "$path" = "/" ]; then
        for entry in /* /.[!.]* /..?*; do
            [ -e "$entry" ] || [ -L "$entry" ] || continue
            entry_json_line "$entry" >> "$entry_tmp"
        done
    else
        for entry in "$path"/* "$path"/.[!.]* "$path"/..?*; do
            [ -e "$entry" ] || [ -L "$entry" ] || continue
            entry_json_line "$entry" >> "$entry_tmp"
        done
    fi

    add_default_shortcuts

    printf '{"ok":true,'
    printf '"message":%s,' "$(json_string "Loaded $(safe_bytes_label "$path")")"
    printf '"path":%s,' "$(json_string "$(safe_bytes_label "$path")")"
    printf '"path_token":%s,' "$(json_string "$(path_token "$path")")"
    printf '"parent":%s,' "$(json_string "$(safe_bytes_label "$parent")")"
    printf '"parent_token":%s,' "$(json_string "$(path_token "$parent")")"

    printf '"shortcuts":['
    print_shortcuts
    printf '],'

    printf '"entries":['
    first=true
    sort "$entry_tmp" | while IFS='	' read -r _sort_kind _sort_name line; do
        [ -n "$line" ] || continue
        if [ "$first" = true ]; then
            first=false
        else
            printf ','
        fi
        printf '%s' "$line"
    done
    printf ']}\n'
}

open_path() {
    target="$(expand_path_ref "${1:-}")"
    if [ -z "$target" ] || { ! [ -e "$target" ] && ! [ -L "$target" ]; }; then
        json_error "Path does not exist: ${1:-}"
        exit 1
    fi

    if [ -d "$target" ]; then
        printf '{"ok":true,"message":%s,"path":%s,"path_token":%s,"parent":"","entries":[]}\n' \
            "$(json_string "Directory navigation is handled by BSDRunner Files.")" \
            "$(json_string "$(safe_bytes_label "$target")")" \
            "$(json_string "$(path_token "$target")")"
        return 0
    fi

    if is_image_path "$target" && launch_image_fallback "$target"; then
        return 0
    fi

    opener_error=""
    if command -v xdg-open >/dev/null 2>&1; then
        if launch_and_check "xdg-open" "$target" xdg-open; then
            json_action true "Opened ${target##*/}." "$target"
            return 0
        fi
    elif command -v open >/dev/null 2>&1; then
        if launch_and_check "open" "$target" open; then
            json_action true "Opened ${target##*/}." "$target"
            return 0
        fi
    elif command -v gio >/dev/null 2>&1; then
        if launch_and_check "gio open" "$target" gio open; then
            json_action true "Opened ${target##*/}." "$target"
            return 0
        fi
    else
        opener_error="No desktop opener found. Install xdg-utils for xdg-open."
    fi

    if is_image_path "$target"; then
        json_error "Unable to open ${target##*/}. Install an image viewer such as imv."
        exit 1
    fi

    if [ -n "$opener_error" ]; then
        json_error "$opener_error"
    else
        json_error "No application is associated with ${target##*/}."
    fi
    exit 1
}

create_folder() {
    parent="$(resolve_directory "${1:-$HOME}")" || {
        json_error "Parent is not a writable directory: ${1:-$HOME}"
        exit 1
    }
    [ -w "$parent" ] || {
        json_error "Directory is not writable: $parent"
        exit 1
    }

    name="$(clean_name "${2:-}")" || {
        json_error "Folder name cannot be empty or contain '/'."
        exit 1
    }
    target="$parent/$name"
    if [ -e "$target" ] || [ -L "$target" ]; then
        json_error "A file or folder named '$name' already exists."
        exit 1
    fi

    mkdir "$target"
    json_action true "Created folder $name." "$target"
}

rename_path() {
    target="$(expand_path_ref "${1:-}")"
    if [ -z "$target" ] || { ! [ -e "$target" ] && ! [ -L "$target" ]; }; then
        json_error "Path does not exist: ${1:-}"
        exit 1
    fi
    [ "$target" != "/" ] || {
        json_error "Cannot rename root."
        exit 1
    }

    name="$(clean_name "${2:-}")" || {
        json_error "New name cannot be empty or contain '/'."
        exit 1
    }
    parent="$(dirname "$target")"
    destination="$parent/$name"
    if [ "$destination" = "$target" ]; then
        json_action true "Name unchanged." "$target"
        return 0
    fi
    if [ -e "$destination" ] || [ -L "$destination" ]; then
        json_error "A file or folder named '$name' already exists."
        exit 1
    fi

    if ! mv -n -- "$target" "$destination"; then
        json_error "Unable to rename $target. Check permissions and available space."
        exit 1
    fi
    if [ -e "$target" ] || [ -L "$target" ]; then
        json_error "A file or folder named '$name' already exists."
        exit 1
    fi
    json_action true "Renamed to $name." "$destination"
}

transfer_path() {
    transfer_mode="$1"
    transfer_source="$(expand_path_ref "${2:-}")"
    transfer_dir="$(resolve_directory "${3:-}")" || {
        json_error "Destination is not an accessible directory."
        exit 1
    }
    if [ -z "$transfer_source" ] || { [ ! -e "$transfer_source" ] && [ ! -L "$transfer_source" ]; }; then
        json_error "The source no longer exists."
        exit 1
    fi
    [ "$transfer_source" != / ] || { json_error "Cannot copy or move root."; exit 1; }
    transfer_parent="$(resolve_directory "$(dirname "$transfer_source")")" || {
        json_error "Cannot access the source directory."
        exit 1
    }
    transfer_source="$transfer_parent/${transfer_source##*/}"
    transfer_destination="$transfer_dir/${transfer_source##*/}"
    if [ -e "$transfer_destination" ] || [ -L "$transfer_destination" ]; then
        json_error "An item named '${transfer_source##*/}' already exists in the destination."
        exit 1
    fi
    if [ -d "$transfer_source" ] && [ ! -L "$transfer_source" ]; then
        transfer_real="$(resolve_directory "$transfer_source")" || { json_error "Cannot access the source folder."; exit 1; }
        case "$transfer_dir/" in
            "$transfer_real/"*) json_error "Cannot copy or move a folder into itself."; exit 1 ;;
        esac
    fi
    if [ "$transfer_mode" = copy ]; then
        if ! cp -R -p -n -- "$transfer_source" "$transfer_destination"; then
            json_error "Copy failed. The destination may contain a partial copy."
            exit 1
        fi
        json_action true "Copied ${transfer_source##*/}." "$transfer_destination"
    else
        if ! mv -n -- "$transfer_source" "$transfer_destination"; then
            json_error "Move failed. Check permissions and available space."
            exit 1
        fi
        if [ -e "$transfer_source" ] || [ -L "$transfer_source" ]; then
            json_error "Move failed because the destination already exists."
            exit 1
        fi
        transfer_trash="$(canonical_path "$HOME/.local/share/Trash/files" 2>/dev/null || true)"
        if [ -n "$transfer_trash" ] && [ "$transfer_parent" = "$transfer_trash" ]; then
            rm -f -- "$HOME/.local/share/Trash/info/${transfer_source##*/}.trashinfo"
        fi
        json_action true "Moved ${transfer_source##*/}." "$transfer_destination"
    fi
}

trash_path() {
    target="$(expand_path_ref "${1:-}")"
    if [ -z "$target" ] || { ! [ -e "$target" ] && ! [ -L "$target" ]; }; then
        json_error "Path does not exist: ${1:-}"
        exit 1
    fi
    [ "$target" != "/" ] || {
        json_error "Cannot trash root."
        exit 1
    }

    if command -v gio >/dev/null 2>&1; then
        if gio trash "$target" >/dev/null 2>&1; then
            json_action true "Moved ${target##*/} to trash." "$target"
            return 0
        fi
    fi

    trash_files="$HOME/.local/share/Trash/files"
    trash_info="$HOME/.local/share/Trash/info"
    mkdir -p "$trash_files" "$trash_info"

    base="${target##*/}"
    destination="$(unique_destination "$trash_files" "$base")"
    info_name="${destination##*/}.trashinfo"
    if [ -e "$trash_info/$info_name" ] || [ -L "$trash_info/$info_name" ]; then
        json_error "Trash metadata already exists for ${base}."
        exit 1
    fi
    if ! (set -C; {
        printf '[Trash Info]\n'
        printf 'Path='
        LC_ALL=C printf '%s' "$target" | od -An -tx1 | awk '{ for (i = 1; i <= NF; i++) { n = (index("0123456789abcdef", substr($i, 1, 1)) - 1) * 16 + index("0123456789abcdef", substr($i, 2, 1)) - 1; if ((n >= 65 && n <= 90) || (n >= 97 && n <= 122) || (n >= 48 && n <= 57) || n == 45 || n == 46 || n == 47 || n == 95 || n == 126) printf "%c", n; else printf "%%%s", toupper($i) } } END { printf "\n" }'
        date '+DeletionDate=%Y-%m-%dT%H:%M:%S'
    } > "$trash_info/$info_name"); then
        json_error "Unable to record trash metadata for ${base}."
        exit 1
    fi
    if ! mv -n -- "$target" "$destination" || [ -e "$target" ] || [ -L "$target" ]; then
        rm -f -- "$trash_info/$info_name"
        json_error "Unable to move ${base} to trash."
        exit 1
    fi

    json_action true "Moved $base to trash." "$destination"
}

delete_path() {
    target="$(expand_path_ref "${1:-}")"
    if [ -z "$target" ] || { ! [ -e "$target" ] && ! [ -L "$target" ]; }; then
        json_error "Path does not exist: ${1:-}"
        exit 1
    fi
    [ "$target" != "/" ] || {
        json_error "Cannot delete root."
        exit 1
    }

    trash_files="$HOME/.local/share/Trash/files"
    trash_info="$HOME/.local/share/Trash/info"
    mkdir -p "$trash_files" "$trash_info"
    trash_real="$(canonical_path "$trash_files" 2>/dev/null || printf '%s\n' "$trash_files")"
    target_parent="$(dirname "$target")"
    target_parent_real="$(canonical_path "$target_parent" 2>/dev/null || printf '%s\n' "$target_parent")"

    case "$target_parent_real" in
        "$trash_real"|"$trash_real"/*)
            ;;
        *)
            json_error "Permanent delete is only available inside Trash."
            exit 1
            ;;
    esac

    base="${target##*/}"
    rm -rf -- "$target"
    if [ "$target_parent_real" = "$trash_real" ]; then
        rm -f -- "$trash_info/$base.trashinfo"
    fi
    json_action true "Permanently deleted $base." "$target"
}

open_terminal() {
    target="$(resolve_directory "${1:-$HOME}")" || {
        json_error "Terminal path is not a directory: ${1:-$HOME}"
        exit 1
    }

    if command -v kitty >/dev/null 2>&1; then
        kitty --directory "$target" >/dev/null 2>&1 &
    elif command -v foot >/dev/null 2>&1; then
        foot --working-directory "$target" >/dev/null 2>&1 &
    elif command -v alacritty >/dev/null 2>&1; then
        alacritty --working-directory "$target" >/dev/null 2>&1 &
    else
        json_error "No supported terminal found."
        exit 1
    fi

    json_action true "Opened terminal in $target." "$target"
}

copy_path() {
    target="$(expand_path_ref "${1:-}")"
    if [ -z "$target" ] || { ! [ -e "$target" ] && ! [ -L "$target" ]; }; then
        json_error "Path does not exist: ${1:-}"
        exit 1
    fi

    if command -v wl-copy >/dev/null 2>&1; then
        if printf '%s' "$target" | wl-copy >/dev/null 2>&1; then
            json_action true "Copied path for ${target##*/}." "$target"
            return 0
        fi
        json_error "Unable to reach the Wayland clipboard."
        exit 1
    elif command -v pbcopy >/dev/null 2>&1; then
        if printf '%s' "$target" | pbcopy >/dev/null 2>&1; then
            json_action true "Copied path for ${target##*/}." "$target"
            return 0
        fi
        json_error "Unable to copy path with pbcopy."
        exit 1
    elif command -v xclip >/dev/null 2>&1; then
        if printf '%s' "$target" | xclip -selection clipboard >/dev/null 2>&1; then
            json_action true "Copied path for ${target##*/}." "$target"
            return 0
        fi
        json_error "Unable to copy path with xclip."
        exit 1
    else
        json_error "No clipboard helper found. Install wl-clipboard for wl-copy."
        exit 1
    fi
}

add_place() {
    target="$(resolve_directory "${1:-}")" || {
        json_error "Place is not a directory: ${1:-}"
        exit 1
    }
    target_real="$(canonical_path "$target" 2>/dev/null || printf '%s\n' "$target")"
    target_label="$(place_label "$target_real")"

    if default_place_seen "$target_real" || custom_place_seen "$target_real"; then
        json_action true "$target_label is already in Places." "$target_real"
        return 0
    fi

    mkdir -p "$(dirname "$places_file")"
    printf '%s\n' "$target_real" >> "$places_file"
    json_action true "Added $target_label to Places." "$target_real"
}

select_directory() {
    result_file="${1:-}"
    target="$(resolve_directory "${2:-$HOME}")" || {
        json_error "Folder is not readable: ${2:-$HOME}"
        exit 1
    }

    picker_tmp_dir="$(resolve_directory "${TMPDIR:-/tmp}")" || {
        json_error "Temporary directory is unavailable."
        exit 1
    }
    result_dir="$(resolve_directory "$(dirname "$result_file")" 2>/dev/null || true)"
    case "${result_file##*/}" in
        bsdrunner-folder-picker.*) ;;
        *) result_dir="" ;;
    esac
    if [ -z "$result_file" ] || [ "$result_dir" != "$picker_tmp_dir" ] || [ ! -f "$result_file" ] || [ -L "$result_file" ]; then
        json_error "Folder picker result file is not valid."
        exit 1
    fi

    umask 077
    if ! printf '%s\n' "$target" >"$result_file"; then
        json_error "Unable to return the selected folder."
        exit 1
    fi
    json_action true "Selected ${target##*/}." "$target"
}

gpg_action() {
    gpg_mode="$1"
    gpg_target="$(expand_path_ref "${2:-}")"
    gpg_argument="${3:-}"
    if ! command -v gpg >/dev/null 2>&1; then
        json_error "GPG is not installed. Install GnuPG and configure your keys."
        exit 1
    fi
    if [ ! -f "$gpg_target" ] || [ ! -r "$gpg_target" ]; then
        json_error "Select a readable file for GPG."
        exit 1
    fi
    gpg_parent="$(resolve_directory "$(dirname "$gpg_target")")" || {
        json_error "Cannot access the file's folder."
        exit 1
    }
    gpg_target="$gpg_parent/${gpg_target##*/}"
    if [ "$gpg_mode" = verify ]; then
        gpg_tmp_template="${TMPDIR:-/tmp}/bsdrunner-gpg.XXXXXXXX"
    else
        gpg_tmp_template="$gpg_parent/.bsdrunner-gpg.XXXXXXXX"
    fi
    gpg_tmp="$(umask 077; mktemp -d "$gpg_tmp_template")" || {
        json_error "Cannot create a private temporary folder for GPG."
        exit 1
    }
    trap 'rm -rf -- "$gpg_tmp"' EXIT HUP INT TERM
    gpg_status="$gpg_tmp/status"
    gpg_error="$gpg_tmp/error"
    gpg_output="$gpg_tmp/output"
    case "$gpg_mode" in
        encrypt)
            [ -n "$gpg_argument" ] || { json_error "Enter a recipient's key ID, fingerprint, or email address."; exit 1; }
            gpg_destination="$gpg_target.gpg"
            set -- --encrypt --recipient "$gpg_argument" --output "$gpg_output" -- "$gpg_target"
            ;;
        decrypt)
            gpg_name="$(clean_name "$gpg_argument")" || { json_error "Enter an output name without '/'."; exit 1; }
            gpg_destination="$gpg_parent/$gpg_name"
            set -- --decrypt --output "$gpg_output" -- "$gpg_target"
            ;;
        sign)
            gpg_destination="$gpg_target.sig"
            set -- --detach-sign --output "$gpg_output" -- "$gpg_target"
            ;;
        verify)
            gpg_pair=""
            case "$gpg_target" in
                *.sig) gpg_pair="${gpg_target%.sig}" ;;
                *.asc)
                    if ! LC_ALL=C grep -q '^-----BEGIN PGP SIGNED MESSAGE-----' "$gpg_target" 2>/dev/null; then
                        gpg_pair="${gpg_target%.asc}"
                    fi
                    ;;
            esac
            if [ -n "$gpg_pair" ]; then
                [ -f "$gpg_pair" ] && [ -r "$gpg_pair" ] || { json_error "Detached signature needs its original file alongside it (without the .sig or .asc suffix)."; exit 1; }
                set -- --verify -- "$gpg_target" "$gpg_pair"
            else
                set -- --verify -- "$gpg_target"
            fi
            ;;
    esac
    if [ "$gpg_mode" != verify ] && { [ -e "$gpg_destination" ] || [ -L "$gpg_destination" ]; }; then
        json_error "Output already exists: ${gpg_destination##*/}. Choose another name or move the existing file."
        exit 1
    fi
    if ! gpg --batch --no-tty --no-auto-key-retrieve --status-fd 3 "$@" 3>"$gpg_status" 2>"$gpg_error" >/dev/null; then
        if [ "$gpg_mode" = encrypt ] && grep -q '^\[GNUPG:\] INV_RECP 10 ' "$gpg_status"; then
            gpg_fingerprint="$(awk '/^\[GNUPG:\] KEY_CONSIDERED / { print $3; exit }' "$gpg_status")"
            json_error "GPG does not yet trust this recipient key. Fingerprint: ${gpg_fingerprint:-unknown}. Verify the fingerprint independently. For your own verified key, run gpg --edit-key $gpg_fingerprint, enter trust, choose ultimate, and quit. Then try again. No trust settings were changed."
            exit 1
        fi
        gpg_detail="$(tail -3 "$gpg_error" | tr '\n' ' ')"
        json_error "GPG $gpg_mode failed. ${gpg_detail:-Check your keys and GPG setup.}"
        exit 1
    fi
    if [ "$gpg_mode" = verify ]; then
        if ! grep -q '^\[GNUPG:\] VALIDSIG ' "$gpg_status"; then
            json_error "No valid signature was found."
            exit 1
        fi
        gpg_fingerprint="$(awk '/^\[GNUPG:\] VALIDSIG / { print $3; exit }' "$gpg_status")"
        gpg_trust="$(awk '/^\[GNUPG:\] TRUST_/ { sub(/^\[GNUPG:\] TRUST_/, ""); sub(/ .*/, ""); print; exit }' "$gpg_status")"
        json_action true "Valid signature. Signing key fingerprint: $gpg_fingerprint. Key trust: ${gpg_trust:-unknown}. Verify the fingerprint independently if needed." "$gpg_target"
        return
    fi
    if ! ln "$gpg_output" "$gpg_destination" 2>/dev/null; then
        json_error "Could not create output. The destination may already exist or the folder may not be writable."
        exit 1
    fi
    json_action true "GPG $gpg_mode completed: ${gpg_destination##*/}." "$gpg_destination"
}

action="${1:-snapshot}"
case "$action" in
    snapshot)
        snapshot "${2:-$HOME}"
        ;;
    shortcuts)
        discover_shortcuts
        ;;
    open)
        open_path "${2:-}"
        ;;
    mkdir)
        create_folder "${2:-$HOME}" "${3:-}"
        ;;
    rename)
        rename_path "${2:-}" "${3:-}"
        ;;
    copy|move)
        transfer_path "$action" "${2:-}" "${3:-}"
        ;;
    gpg-encrypt|gpg-decrypt|gpg-sign|gpg-verify)
        gpg_action "${action#gpg-}" "${2:-}" "${3:-}"
        ;;
    trash)
        trash_path "${2:-}"
        ;;
    delete)
        delete_path "${2:-}"
        ;;
    terminal)
        open_terminal "${2:-$HOME}"
        ;;
    copy-path)
        copy_path "${2:-}"
        ;;
    add-place)
        add_place "${2:-}"
        ;;
    select-directory)
        select_directory "${2:-}" "${3:-$HOME}"
        ;;
    *)
        json_error "Unknown files backend action: $action"
        exit 1
        ;;
esac
