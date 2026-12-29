# level VALUE WARN BAD: the tone for a number
level() { if [ "$1" -ge "$3" ]; then echo bad; elif [ "$1" -ge "$2" ]; then echo warn; fi; }

# The lines above the list: the machine, and what is wrong with it, if anything
main_head() {
    local pct total avail t hot=0 failed vitals
    vital() { vitals+="$DIM$1 $([ -n "$3" ] && tone "$3" || printf '%s' "$OFF")$2$OFF   "; }
    pct=$(df --output=pcent / | tail -n1 | tr -d ' %')
    vital Disk "$pct%" "$(level "$pct" 80 90)"
    read -r total avail < <(awk '/^MemTotal/{t=$2} /^MemAvailable/{a=$2} END{print t, a}' /proc/meminfo)
    pct=$(((total - avail) * 100 / total))
    vital Memory "$pct%" "$(level "$pct" 80 90)"
    # Processor sensors only: Intel coretemp, AMD k10temp
    for t in $(grep -lE '^(coretemp|k10temp)$' /sys/class/hwmon/hwmon*/name 2>/dev/null); do
        for t in "${t%name}"temp*_input; do t=$(cat "$t" 2>/dev/null); [ "${t:-0}" -gt "$hot" ] && hot=$t; done
    done
    [ "$hot" -gt 0 ] && vital CPU "$((hot / 1000))°C" "$(level $((hot / 1000)) 80 92)"
    head=("$FG$(uname -n)$OFF" "$vitals")

    # The running kernel's files belong to no package any more once an update replaced it
    pacman -Qqo "/usr/lib/modules/$(uname -r)/vmlinuz" >/dev/null 2>&1 || head+=("$(tone warn)Restart needed for the new kernel$OFF")
    failed=$({ systemctl --failed --plain --no-legend; systemctl --user --failed --plain --no-legend; } 2>/dev/null | awk '{print $1}' | xargs)
    [ -n "$failed" ] && head+=("$(tone bad)Failed: $failed$OFF")
}

main_rows() {
    local x y days
    main_head
    ui_clear

    local ssh="Your own devices can then open a terminal here too (Tailscale SSH)."
    if ! command -v tailscale >/dev/null; then
        ui_row Access Tailscale "not installed" "" "Install and connect" tailscale_setup "Install and connect Tailscale?" "$ssh"
    elif x=$(tailscale ip -4 2>/dev/null) && [ -n "$x" ]; then
        tailscale debug prefs 2>/dev/null | grep -q '"RunSSH": true' || x+=", SSH off"
        ui_row Access Tailscale "$x" "" "Connect again" tailscale_setup "Connect Tailscale again?" "If you came in through it, you may drop out for a moment."
    else ui_row Access Tailscale "not connected" warn "Connect" tailscale_setup "Connect Tailscale?" "$ssh"; fi
    # No question here: the next screen asks how, and then whether
    if command -v gh >/dev/null && gh auth token >/dev/null 2>&1; then
        ui_row Access GitHub "$(gh config get -h github.com user 2>/dev/null)" "" "Log in again" github_setup
    else ui_row Access GitHub "not logged in" "" "Log in" github_setup; fi

    x=$(grep 'starting full system upgrade' /var/log/pacman.log 2>/dev/null | tail -n1 | cut -c2-25)
    if [ -n "$x" ]; then
        days=$((($(date +%s) - $(date -d "$x" +%s)) / 86400))
        case $days in 0) x="today" ;; 1) x="yesterday" ;; *) x="$days days ago" ;; esac
    fi
    ui_row System Update "${x:-never}" "" "Update all packages" system_update "Update all packages?" "It may need a restart afterwards."

    # Live logind values; empty ExternalPower means "same as HandleLidSwitch"
    if compgen -G '/proc/acpi/button/lid/*' >/dev/null; then
        read -r _ x _ y < <(busctl get-property org.freedesktop.login1 /org/freedesktop/login1 \
            org.freedesktop.login1.Manager HandleLidSwitch HandleLidSwitchExternalPower 2>/dev/null | tr -d '"' | tr '\n' ' ')
        if [ "$x" = ignore ] && [ "${y:-ignore}" = ignore ]; then x="stays on when closed" y=
        else x="sleeps when closed" y=warn; fi
        ui_row System "Laptop lid" "$x" "$y" "Keep it on when closed" lid_ignore "Keep it on when the lid is closed?" "On battery too."
    fi
    ui_row System "Clean up" "desktop leftovers, old packages" "" "Choose what to remove" cleanup

    x=$(dev_have | xargs | sed 's/ /, /g')
    ui_row Tools "Dev tools" "${x:-not installed}" "" "Choose what to install" dev_tools
    x="not installed" y=Install; [ -f "$HOME/.config/git/quiet.conf" ] && x=installed y=Update
    ui_row Tools "Terminal look" "$x" "" "$y" terminal_setup "$y the terminal look?" "Replaces ~/.bashrc and other settings. The old ones are kept."
    tool_row claude "Claude Code" claude_setup claude.ai
    tool_row hermes Hermes hermes_setup hermes-agent.nousresearch.com

    app_row ophanim Ophanim ophanim_setup 20000
    app_row seraphim Seraphim seraphim_setup 20100
    app_row 9router 9router router_setup 20128
    app_row deepseek-harness "DeepSeek Harness" deepseek_setup 3080 " 830 MB."
}

# tool_row COMMAND NAME FUNCTION SITE
tool_row() {
    local x="not installed" y=Install
    { command -v "$1" >/dev/null || [ -x "$HOME/.local/bin/$1" ]; } && x=installed y=Update
    ui_row Tools "$2" "$x" "" "$y" "$3" "$y $2?" "Runs the installer from $4."
}

# app_row UNIT NAME FUNCTION PORT [MORE]
app_row() {
    local x=running y= means="Then it restarts, so it is gone for a moment."
    if [ ! -f "$UNITS/$1.service" ]; then
        ui_row "Server apps" "$2" "not installed" "" Install "$3" "Install $2?" "Starts at boot, only for your Tailscale devices (port $4).${5:-}"
        return
    fi
    case $(systemctl --user is-active "$1") in active) ;; failed) x=failed y=bad ;; *) x=stopped y=warn ;; esac
    [ -n "$y" ] && means="Then it starts again."
    ui_row "Server apps" "$2" "$x" "$y" Update "$3" "Update $2?" "$means"
}
