#!/bin/bash
# Sample one running MemoryBar process. No per-application data is collected.
set -euo pipefail
export LC_ALL=C
pid=${1:-$(pgrep -x MemoryBar || true)}
if [[ ! "$pid" =~ ^[0-9]+$ ]] || [[ "$(ps -p "$pid" -o comm=)" != */Contents/MacOS/MemoryBar ]]; then
    echo "Start one copy of MemoryBar, or pass its PID as the only argument." >&2
    exit 1
fi
printf 'Measuring PID %s for 60 s. Keep the panel closed.\n' "$pid"
for index in {0..12}; do
    ps -p "$pid" -o time=,rss=
    if (( index < 12 )); then sleep 5; fi
done | awk '
    function seconds(clock, parts, n) {
        n = split(clock, parts, ":")
        return parts[n] + 60 * parts[n - 1] + (n == 3 ? 3600 * parts[1] : 0)
    }
    NR == 1 { start = seconds($1); min = max = $2 }
    { if ($2 < min) min = $2; if ($2 > max) max = $2; sum += $2; last = seconds($1) }
    END {
        if (NR != 13) exit 1
        printf "RSS (MiB) min %.2f, mean %.2f, max %.2f\n", min/1024, sum/NR/1024, max/1024
        printf "CPU time %.2f s, approx %.3f%% of a core\n", last-start, (last-start)*100/60
    }'
