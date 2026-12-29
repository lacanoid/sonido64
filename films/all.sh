#!/bin/sh
# all.sh TAKE...: record these takes, two at a time (other agents need the Mac, too), and a sheet of each
cd "$(dirname "$0")/.."
printf '%s\n' "$@" | xargs -P 2 -I{} sh -c 'python3 films/record.py {}; [ -s build/film/{}/times ] && python3 films/sheet.py {} 1.5'
