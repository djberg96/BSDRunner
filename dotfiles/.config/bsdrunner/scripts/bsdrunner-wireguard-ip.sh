#!/bin/sh
# One HTTPS observation; this does not establish that other traffic uses a VPN.
set -eu
PATH="/usr/local/bin:/usr/local/sbin:/usr/bin:/usr/sbin:/bin:/sbin${PATH:+:$PATH}"
if [ "$(id -u)" != 0 ] && [ "${BSDRUNNER_WG_IP_TEST_MODE:-}" = 1 ]; then
    PATH="${BSDRUNNER_WG_IP_TEST_PATH:?}:$PATH"
fi
export PATH
fail() { jq -cn --arg message "$1" '{ok:false,message:$message}'; exit 1; }
command -v jq >/dev/null 2>&1 || { printf '{"ok":false,"message":"jq is required."}\n'; exit 1; }
url='https://api64.ipify.org?format=json'
if command -v curl >/dev/null 2>&1; then
    response="$(curl -q -fsS --max-time 6 --connect-timeout 3 --proto '=https' --noproxy '*' "$url" 2>/dev/null)" || fail 'External IP check unavailable.'
elif command -v fetch >/dev/null 2>&1; then
    response="$(env -i PATH="$PATH" fetch --no-proxy='*' -T 6 -qo - "$url" 2>/dev/null)" || fail 'External IP check unavailable.'
else
    fail 'External IP check requires curl or fetch.'
fi
address="$(printf '%s\n' "$response" | jq -er '
    .ip | select(type == "string" and length <= 45) |
    select(if contains(":") then test("^[0-9A-Fa-f:]+$")
           else (split(".") | length == 4 and all(.[]; test("^[0-9]{1,3}$") and (tonumber <= 255))) end)
' 2>/dev/null)" || fail 'External IP service returned an invalid response.'
case "$address" in *:*) family=IPv6 ;; *) family=IPv4 ;; esac
jq -cn --arg address "$address" --arg family "$family" '{ok:true,address:$address,family:$family}'
