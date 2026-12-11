show_status() {
    local dev ssid= ip ssh last
    echo "Kernel:    $(uname -r)"
    last=$(grep 'starting full system upgrade' /var/log/pacman.log 2>/dev/null | tail -n1 | cut -c2-25)
    if [ -n "$last" ]; then
        echo "Updated:   $(date -d "$last" '+%F %H:%M') ($(( ($(date +%s) - $(date -d "$last" +%s)) / 86400 )) days ago)"
    else
        echo "Updated:   never"
    fi
    dev=$(basename "$(dirname "$(ls -d /sys/class/net/*/wireless 2>/dev/null | head -n1)")")
    if [ "$dev" = "." ] || [ -z "$dev" ]; then
        ssid="no WiFi adapter"
    elif command -v nmcli >/dev/null; then
        ssid=$(nmcli -t -f GENERAL.CONNECTION device show "$dev" 2>/dev/null | cut -d: -f2-)
    elif command -v iwctl >/dev/null; then
        ssid=$(iwctl station "$dev" show 2>/dev/null | sed -E 's/\x1b\[[0-9;]*m//g' \
            | sed -nE 's/^ *Connected network +(.*[^ ]) *$/\1/p')
    fi
    [ "$ssid" = "--" ] && ssid=  # nmcli prints -- when disconnected on some versions
    echo "WiFi:      ${ssid:-not connected}"

    if ! command -v tailscale >/dev/null; then
        echo "Tailscale: not installed"
    elif ip=$(tailscale ip -4 2>/dev/null) && [ -n "$ip" ]; then
        tailscale debug prefs 2>/dev/null | grep -q '"RunSSH": true' && ssh=on || ssh=off
        echo "Tailscale: connected ($ip), SSH $ssh"
    else
        echo "Tailscale: not connected"
    fi

    if ! command -v gh >/dev/null; then
        echo "GitHub:    gh not installed"
    elif gh auth token >/dev/null 2>&1; then
        echo "GitHub:    logged in as $(gh config get -h github.com user 2>/dev/null)"
    else
        echo "GitHub:    not logged in"
    fi

    # Live logind values; empty ExternalPower means "same as HandleLidSwitch".
    local lid ext
    read -r _ lid _ ext < <(busctl get-property org.freedesktop.login1 /org/freedesktop/login1 \
        org.freedesktop.login1.Manager HandleLidSwitch HandleLidSwitchExternalPower 2>/dev/null | tr -d '"' | tr '\n' ' ')
    [ -z "$ext" ] && ext=$lid
    if [ -z "$lid" ]; then
        echo "Lid close: unknown"
    elif [ "$lid" = ignore ] && [ "$ext" = ignore ]; then
        echo "Lid close: ignored (server stays on)"
    else
        echo "Lid close: $lid (server sleeps when closed)"
    fi
}
