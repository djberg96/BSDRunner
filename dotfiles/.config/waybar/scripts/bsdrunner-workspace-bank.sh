#!/bin/sh
set -eu

PATH="${BSDRUNNER_WORKSPACE_TEST_PATH:+$BSDRUNNER_WORKSPACE_TEST_PATH:}/usr/local/bin:/usr/local/sbin:/usr/bin:/usr/sbin:/bin:/sbin${PATH:+:$PATH}"
runtime_base="${XDG_RUNTIME_DIR:-/tmp}"
state_dir="$runtime_base/bsdrunner-workspaces-$(id -u)"
state_file="$state_dir/state"

read_state() {
    active=0
    bank=1
    if [ -r "$state_file" ]; then
        read -r active bank < "$state_file" || true
    fi
    case "$active" in ''|*[!0-9]*) active=0 ;; esac
    case "$bank" in 1|5) ;; *) bank=1 ;; esac
}

update_state() {
    read_state
    current="$(hyprctl -j activeworkspace 2>/dev/null | jq -r '.id // empty' 2>/dev/null || true)"
    case "$current" in
        1|2|3|4) active="$current"; bank=1 ;;
        5|6|7|8) active="$current"; bank=5 ;;
        9|10) active="$current" ;;
    esac
    (umask 077; mkdir -p "$state_dir"; printf '%s %s\n' "$active" "$bank" > "$state_dir/state.$$"; mv -f "$state_dir/state.$$" "$state_file")
}

emit_status() {
    update_state
    workspace=$((bank + slot - 1))
    if [ "$active" = "$workspace" ]; then
        workspace_class=active
    else
        workspace_class=inactive
    fi
    printf '{"text":"%s","class":"%s","tooltip":"Workspace %s"}\n' "$workspace" "$workspace_class" "$workspace"
}

case "${1:-}" in
    status|activate|watch)
        case "${2:-}" in 1|2|3|4) slot="$2" ;; *) exit 1 ;; esac
        case "$1" in
            activate)
                update_state
                workspace=$((bank + slot - 1))
                hyprctl dispatch "hl.dsp.focus({ workspace = $workspace })" >/dev/null
                ;;
            status) emit_status ;;
            watch)
                emit_status
                socket="$runtime_base/hypr/${HYPRLAND_INSTANCE_SIGNATURE:-}/.socket2.sock"
                [ -S "$socket" ] || exit 1
                nc -d -U "$socket" | while IFS= read -r event; do
                    case "$event" in
                        'workspace>>'*|'workspacev2>>'*|'focusedmon>>'*|'focusedmonv2>>'*) emit_status ;;
                    esac
                done
                ;;
        esac
        ;;
    *) exit 1 ;;
esac
