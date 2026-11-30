#!/bin/sh
# wpa_cli represents non-ASCII SSID bytes as \xHH. Decode printable bytes.
LC_ALL=C awk '
    function hex(c) { return index("0123456789abcdef", tolower(c)) - 1 }
    {
        result = ""
        for (i = 1; i <= length($0); i++) {
            c = substr($0, i, 1)
            if (c == "\\" && substr($0, i + 1, 1) == "x" && i + 3 <= length($0)) {
                hi = hex(substr($0, i + 2, 1)); lo = hex(substr($0, i + 3, 1))
                if (hi >= 0 && lo >= 0 && hi * 16 + lo >= 32 && hi * 16 + lo != 127) {
                    result = result sprintf("%c", hi * 16 + lo)
                    i += 3
                    continue
                }
            }
            result = result c
        }
        print result
    }
'
