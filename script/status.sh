# row NAME VALUE [COLOUR]: grey name, bright value; red (31) or yellow (33) only for trouble
row() { printf '\e[90m%-11s\e[%sm%s\e[0m\n' "$1" "${3:-97}" "$2"; }
# level VALUE WARN BAD: the colour for a number
level() { if [ "$1" -ge "$3" ]; then echo 31; elif [ "$1" -ge "$2" ]; then echo 33; else echo 97; fi; }

show_status() {
    local dev ssid= ip ssh last used size pct total avail t hot=0 failed
    row "Kernel" "$(uname -r)"
    last=$(grep 'starting full system upgrade' /var/log/pacman.log 2>/dev/null | tail -n1 | cut -c2-25)
    if [ -n "$last" ]; then
        row "Updated" "$(date -d "$last" '+%F %H:%M') ($(( ($(date +%s) - $(date -d "$last" +%s)) / 86400 )) days ago)"
    else
        row "Updated" "never"
    fi
    # The running kernel's files belong to no package any more once an update replaced it
    pacman -Qqo "/usr/lib/modules/$(uname -r)/vmlinuz" >/dev/null 2>&1 || row "Restart" "needed for the new kernel" 33

    read -r used size pct < <(df -h --output=used,size,pcent / | tail -n1 | tr -d %)
    row "Disk" "$used of $size ($pct%)" "$(level "$pct" 80 90)"
    read -r total avail < <(awk '/^MemTotal/{t=$2} /^MemAvailable/{a=$2} END{print t, a}' /proc/meminfo)
    pct=$(( (total - avail) * 100 / total ))
    row "Memory" "$(( (total - avail) / 1024 )) MB of $(( total / 1024 )) MB ($pct%)" "$(level "$pct" 80 90)"
    # Processor sensors only: Intel coretemp, AMD k10temp
    for t in $(grep -lE '^(coretemp|k10temp)$' /sys/class/hwmon/hwmon*/name 2>/dev/null); do
        for t in "${t%name}"temp*_input; do t=$(cat "$t" 2>/dev/null); [ "${t:-0}" -gt "$hot" ] && hot=$t; done
    done
    [ "$hot" -gt 0 ] && row "Processor" "$((hot / 1000)) °C" "$(level $((hot / 1000)) 80 92)"
    failed=$( { systemctl --failed --plain --no-legend; systemctl --user --failed --plain --no-legend; } 2>/dev/null | awk '{print $1}' | xargs)
    if [ -n "$failed" ]; then row "Services" "failed: $failed" 31; else row "Services" "all fine"; fi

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
    row "WiFi" "${ssid:-not connected}"

    if ! command -v tailscale >/dev/null; then
        row "Tailscale" "not installed"
    elif ip=$(tailscale ip -4 2>/dev/null) && [ -n "$ip" ]; then
        tailscale debug prefs 2>/dev/null | grep -q '"RunSSH": true' && ssh=on || ssh=off
        row "Tailscale" "connected ($ip), SSH $ssh"
    else
        row "Tailscale" "not connected"
    fi

    if ! command -v gh >/dev/null; then
        row "GitHub" "gh not installed"
    elif gh auth token >/dev/null 2>&1; then
        row "GitHub" "logged in as $(gh config get -h github.com user 2>/dev/null)"
    else
        row "GitHub" "not logged in"
    fi

    # Live logind values; empty ExternalPower means "same as HandleLidSwitch".
    local lid ext
    read -r _ lid _ ext < <(busctl get-property org.freedesktop.login1 /org/freedesktop/login1 \
        org.freedesktop.login1.Manager HandleLidSwitch HandleLidSwitchExternalPower 2>/dev/null | tr -d '"' | tr '\n' ' ')
    [ -z "$ext" ] && ext=$lid
    if [ -z "$lid" ]; then
        row "Lid close" "unknown"
    elif [ "$lid" = ignore ] && [ "$ext" = ignore ]; then
        row "Lid close" "ignored (server stays on)"
    else
        row "Lid close" "$lid (server sleeps when closed)" 33
    fi
}
