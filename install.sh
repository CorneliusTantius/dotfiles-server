#!/usr/bin/env bash
# CachyOS headless server setup. Run as your normal user (uses sudo).
set -uo pipefail

[ "$EUID" -eq 0 ] && { echo "Run as a normal user, not root (sudo is used where needed)."; exit 1; }

# Ask for sudo once up front, then keep it alive until the script exits.
sudo -v || { echo "sudo is required."; exit 1; }
while kill -0 "$$" 2>/dev/null; do sudo -n true; sleep 60; done 2>/dev/null &

pkg() { sudo pacman -S --needed --noconfirm "$@"; }
pause() { read -rp "Press Enter to continue..." _; }

DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
for f in "$DIR"/script/*.sh; do . "$f"; done

while true; do
    clear
    echo "=== CachyOS server setup ==="
    show_status
    echo
    echo "1) Tailscale setup"
    echo "2) GitHub CLI + login"
    echo "3) Development tools"
    echo "4) Update system (pacman -Syu)"
    echo "5) Ignore laptop lid close"
    echo "6) Remove desktop leftovers (pick what)"
    echo "q) Quit"
    read -rp "> " choice
    case "$choice" in
        1) tailscale_setup ;;
        2) github_setup ;;
        3) dev_tools ;;
        4) sudo pacman -Syu --noconfirm ;;
        5) lid_ignore ;;
        6) cleanup ;;
        q|Q) exit 0 ;;
        *) echo "Invalid choice." ;;
    esac
    pause
done
