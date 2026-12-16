#!/bin/sh
# Separate HTTPS observations do not establish that other traffic uses a VPN.
set -eu
PATH="/usr/local/bin:/usr/local/sbin:/usr/bin:/usr/sbin:/bin:/sbin${PATH:+:$PATH}"
if [ "$(id -u)" != 0 ] && [ "${BSDRUNNER_WG_IP_TEST_MODE:-}" = 1 ]; then
    PATH="${BSDRUNNER_WG_IP_TEST_PATH:?}:$PATH"
fi
export PATH
fail() { jq -cn --arg message "$1" '{ok:false,message:$message}'; exit 1; }
command -v jq >/dev/null 2>&1 || { printf '{"ok":false,"message":"jq is required."}\n'; exit 1; }
url='https://api64.ipify.org?format=json'
if command -v curl >/dev/null 2>&1; then client=curl
elif command -v fetch >/dev/null 2>&1; then client=fetch
else fail 'External IP check requires curl or fetch.'
fi
observe() {
    family=$1
    if [ "$client" = curl ]; then
        response="$(curl -q "-$family" -fsS --max-time 6 --connect-timeout 3 --proto '=https' --noproxy '*' "$url" 2>/dev/null)" || return 0
    else
        response="$(env -i PATH="$PATH" fetch "-$family" --no-proxy='*' -T 6 -qo - "$url" 2>/dev/null)" || return 0
    fi
    printf '%s\n' "$response" | jq -er --arg family "$family" '
        .ip | select(type == "string" and length <= 45) |
        select(if $family == "6" then contains(":") and test("^[0-9A-Fa-f:]+$")
               else (split(".") | length == 4 and all(.[]; test("^[0-9]{1,3}$") and (tonumber <= 255))) end)
    ' 2>/dev/null || :
}
ipv4="$(observe 4)"
ipv6="$(observe 6)"
jq -cn --arg ipv4 "$ipv4" --arg ipv6 "$ipv6" '{ok:true,ipv4:$ipv4,ipv6:$ipv6}'
