#!/usr/bin/env bash
# CachyOS headless server setup. Run as your normal user (uses sudo).
set -uo pipefail

[ "$EUID" -eq 0 ] && { echo "Run as a normal user, not root (sudo is used where needed)."; exit 1; }
[ -t 0 ] && [ -t 1 ] || { echo "Run it in a terminal: bash install.sh"; exit 1; }

pkg() { sudo pacman -S --needed --noconfirm "$@"; }

DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
for f in "$DIR"/script/*.sh; do . "$f"; done

trap ui_off EXIT
at=0 back=quit
ui_on
while true; do
    printf '\e[H\e[J\n  %sLooking at this machine...%s' "$DIM" "$OFF"
    main_rows
    ui_list pick "" "${head[@]}" || exit 0
    ui_run "${R_name[at]}" "${R_run[at]}"
done
