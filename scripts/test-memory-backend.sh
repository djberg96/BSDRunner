#!/bin/sh
set -eu

repo_root="$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)"
backend="$repo_root/dotfiles/.config/bsdrunner/scripts/bsdrunner-memory-backend.sh"
page_kb=$(( $(getconf PAGE_SIZE) / 1024 ))

result="$(BSDRUNNER_MEMORY_PS_OUTPUT='123 code-oss 100 0.0
456 code-oss 100 0.0' \
    BSDRUNNER_MEMORY_PROCSTAT_JSON_OUTPUT='{"procstat":{"vm":{"123":{"process_id":123,"vm":[{"kve_resident":0,"kve_private_resident":10000},{"kve_resident":10,"kve_private_resident":5}]},"456":{"process_id":456,"vm":[{"kve_resident":100,"kve_private_resident":100}]}}}}' \
    sh "$backend")"

printf '%s\n' "$result" | jq -e --argjson expected "$((5 * page_kb + 100))" \
    '.ok and .processes[0].name == "code-oss" and .processes[0].memory_kb == $expected and .processes[0].count == 2' >/dev/null
printf 'Memory backend regression test passed.\n'
