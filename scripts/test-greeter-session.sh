#!/bin/sh

set -eu

repo_root="$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)"
session_helper="$repo_root/dotfiles/.config/bsdrunner/scripts/bsdrunner-greeter-session.sh"
test_root="$(mktemp -d "${TMPDIR:-/tmp}/bsdrunner-session-tests.XXXXXX")"
test_home="$test_root/home"
state_home="$test_root/state"
launcher="$test_home/.config/bsdrunner/scripts/bsdrunner-launch-hyprland.sh"

cleanup() {
    rm -rf -- "$test_root"
}
trap cleanup EXIT
trap 'exit 129' HUP
trap 'exit 130' INT
trap 'exit 143' TERM

fail() {
    printf 'not ok - %s\n' "$1" >&2
    exit 1
}

mkdir -p "$(dirname -- "$launcher")" "$state_home"
printf '%s\n' \
    '#!/bin/sh' \
    'printf "stdout: %s\n" "$BSDRUNNER_SESSION_TEST_MESSAGE"' \
    'printf "stderr: %s\n" "$BSDRUNNER_SESSION_TEST_MESSAGE" >&2' \
    >"$launcher"
chmod 755 "$launcher"

theme_helper="$test_home/.config/bsdrunner/scripts/bsdrunner-apply-theme.sh"
printf '%s\n' \
    '#!/bin/sh' \
    '[ "${BSDRUNNER_THEME_PREPARE_ONLY:-}" = 1 ] || exit 1' \
    'printf "%s\n" "$1" > "$HOME/theme-applied"' \
    >"$theme_helper"
chmod 755 "$theme_helper"

visible_output="$test_root/visible.log"
HOME="$test_home" \
XDG_STATE_HOME="$state_home" \
BSDRUNNER_LOGIN_THEME=haas-bioroid \
BSDRUNNER_SESSION_TEST_MESSAGE=first \
    sh "$session_helper" BSDRunner jinteki >"$visible_output" 2>&1

[ "$(cat "$test_home/theme-applied")" = jinteki ] || fail "selected theme was not prepared"
[ ! -s "$visible_output" ] || fail "compositor output leaked to the login VT"
grep -Fx 'stdout: first' "$state_home/bsdrunner/session.log" >/dev/null || \
    fail "session stdout was not logged"
grep -Fx 'stderr: first' "$state_home/bsdrunner/session.log" >/dev/null || \
    fail "session stderr was not logged"

HOME="$test_home" \
XDG_STATE_HOME="$state_home" \
BSDRUNNER_LOGIN_THEME='../../invalid' \
BSDRUNNER_SESSION_TEST_MESSAGE=second \
    sh "$session_helper" BSDRunner >"$visible_output" 2>&1

grep -Fx 'stdout: second' "$state_home/bsdrunner/session.log" >/dev/null || \
    fail "the current session log was not refreshed"
grep -Fx 'stdout: first' "$state_home/bsdrunner/session.previous.log" >/dev/null || \
    fail "the previous session log was not retained"
[ "$(cat "$test_home/theme-applied")" = jinteki ] || fail "invalid theme was applied"

HOME="$test_home" \
XDG_STATE_HOME="$state_home" \
BSDRUNNER_LOGIN_THEME=weyland \
BSDRUNNER_SESSION_TEST_MESSAGE=third \
    sh "$session_helper" BSDRunner >"$visible_output" 2>&1
[ "$(cat "$test_home/theme-applied")" = weyland ] || fail "legacy environment theme was not prepared"

# Exercise the real preparation helper with a previous desktop theme, rather
# than only checking that the session passes an argument to a stub.
runner="$test_home/.config/bsdrunner"
mkdir -p "$runner/base" "$runner/themes/jinteki/wallpapers" "$test_home/.config/waybar/scripts"
for base in kitty.conf waybar.css waybar-config; do
    printf 'base fixture\n' >"$runner/base/$base"
done
for asset in kitty.conf waybar.css rofi.rasi; do
    cp "$repo_root/dotfiles/.config/bsdrunner/themes/jinteki/$asset" "$runner/themes/jinteki/$asset"
done
: >"$runner/themes/jinteki/wallpapers/jinteki_wallpaper4.jpg"
cp "$repo_root/dotfiles/.config/bsdrunner/scripts/bsdrunner-apply-theme.sh" "$theme_helper"
printf '#!/bin/sh\nexit 0\n' >"$runner/scripts/bsdrunner-apply-firefox-theme.sh"
printf 'haas-bioroid\n' >"$runner/current-theme"
HOME="$test_home" XDG_STATE_HOME="$state_home" BSDRUNNER_SESSION_TEST_MESSAGE=prepared \
    sh "$session_helper" BSDRunner jinteki >"$visible_output" 2>&1
[ "$(cat "$runner/current-theme")" = jinteki ] || fail "login did not replace the previous desktop theme"
[ "$(cat "$runner/current-wallpaper")" = "$runner/themes/jinteki/wallpapers/jinteki_wallpaper4.jpg" ] || \
    fail "login did not select the new theme's wallpaper"
grep -Fq 'Prepared BSDRunner theme: jinteki' "$state_home/bsdrunner/session.log" || \
    fail "real theme preparation did not complete"

mode="$(stat -f '%Lp' "$state_home/bsdrunner/session.log" 2>/dev/null || stat -c '%a' "$state_home/bsdrunner/session.log")"
[ "$mode" = 600 ] || fail "session log permissions are not private"

printf '%s\n' 'Greeter session logging tests passed.'
