# Desktop leftovers from a full CachyOS install or the laptop dotfiles. Only groups with something installed
# are shown, and nothing is removed unless its group is picked.
# Never listed: base, kernels, limine/snapper, NetworkManager, wlctl (Wi-Fi), tailscale, ufw, git/gh, yay,
# and what "Terminal look" installs.
strip_names=(
    "Wayland desktop"
    "Audio"
    "Bluetooth"
    "Media and codecs"
    "GUI apps"
    "Fonts"
    "GPU / 3D / video userspace"
    "Dev extras (cmake, nvm)"
    "Extra filesystem tools"
    "Extra VPN / network tools"
    "Monitoring and misc"
    "Power and desktop session"
    "Kernel headers (only for building modules)"
)
strip_pkgs=(
    "mangowm waybar foot kitty alacritty fuzzel mako swaybg grim slurp wl-clipboard wlr-randr xdg-desktop-portal-wlr xdg-desktop-portal-gtk polkit-gnome vimix-cursors tela-circle-icon-theme-grey cachyos-drm-awaiter"
    "pipewire-alsa pipewire-pulse wireplumber wiremix pavucontrol alsa-utils alsa-plugins alsa-firmware sof-firmware"
    "bluez bluez-utils bluez-obex bluez-hid2hci bluetui"
    "vlc-plugins-all gst-libav gst-plugin-dav1d gst-plugin-pipewire gst-plugin-va gst-plugins-bad gst-plugins-ugly libdvdcss ffmpegthumbnailer"
    "nautilus btrfs-assistant shelly meld micro udiskie poppler-glib libgsf libopenraw"
    "noto-fonts noto-fonts-cjk noto-fonts-emoji ttf-dejavu ttf-liberation ttf-bitstream-vera ttf-opensans ttf-jetbrains-mono ttf-meslo-nerd ttf-nerd-fonts-symbols cantarell-fonts awesome-terminal-fonts"
    "lib32-mesa lib32-opencl-mesa lib32-vulkan-intel opencl-mesa vulkan-intel mesa-utils intel-media-driver intel-media-sdk"
    "cmake nvm"
    "jfsutils nilfs-utils f2fs-tools fsarchiver dmraid nfs-utils os-prober"
    "networkmanager-openvpn xl2tpd netctl modemmanager usb_modeswitch nss-mdns"
    "glances duf pv hwinfo hwloc s-nail unrar"
    "power-profiles-daemon upower brightnessctl accountsservice xdg-user-dirs realtime-privileges"
    "linux-cachyos-headers linux-cachyos-lts-headers"
)
strip_configs=(mango waybar fuzzel mako kitty foot yay)

# Take out packages that something you keep still needs, so one of them can't block the whole removal.
# Works on the array "installed".
drop_needed() {
    local out blocked p keep
    while [ ${#installed[@]} -gt 0 ] && ! out=$(LC_ALL=C pacman -Rsp "${installed[@]}" 2>&1); do
        blocked=$(sed -nE "s/^:: removing ([^ ]+) breaks dependency .* required by (.*)$/\1 \2/p" <<< "$out" | sort -u -k1,1)
        [ -z "$blocked" ] && { echo "$out"; return 1; }
        while read -r p keep; do echo "Keeping $p: $keep needs it."; done <<< "$blocked"
        mapfile -t installed < <(printf '%s\n' "${installed[@]}" | grep -Fxv -f <(cut -d' ' -f1 <<< "$blocked"))
    done
}

cleanup() {
    local i n=0 d picks p pkgs=() names=() acts=() installed=() orphans=() configs=()
    show() { n=$((n + 1)); acts[n]=$1; printf '  %2d) %s\n      \e[90m%s\e[0m\n' "$n" "$2" "$3"; }

    echo "Installed desktop leftovers:"
    for i in "${!strip_names[@]}"; do
        # shellcheck disable=SC2086  # package list is meant to split
        names=($(pacman -Qq ${strip_pkgs[i]} 2>/dev/null))
        [ ${#names[@]} -gt 0 ] && show "group $i" "${strip_names[i]}" "${names[*]}"
    done
    [ "$n" -eq 0 ] && echo "  none"
    echo "Other cleanup:"
    i=$n
    systemctl is-enabled bluetooth avahi-daemon 2>/dev/null | grep -qx enabled \
        && show services "Turn off Bluetooth and Avahi" "not needed on a server"
    [ "$(systemctl get-default)" != multi-user.target ] && show console "Start in the text console" "no graphical login"
    mapfile -t orphans < <(pacman -Qdtq 2>/dev/null)
    # Also offered with groups to remove: those can leave new ones
    [ $((i + ${#orphans[@]})) -gt 0 ] && show orphans "Remove packages nothing needs" "${orphans[*]:-(after the removal above)}"
    show cache "Clean the package cache" "$(du -sh /var/cache/pacman/pkg 2>/dev/null | cut -f1) now; keeps the newest version of each package"
    for d in "${strip_configs[@]}"; do [ -e "$HOME/.config/$d" ] && configs+=("$HOME/.config/$d"); done
    [ -e "$HOME/.cache/yay" ] && configs+=("$HOME/.cache/yay")
    [ ${#configs[@]} -gt 0 ] && show configs "Delete leftover settings" "${configs[*]/#$HOME/\~}"

    echo
    read -rp "Numbers, e.g. '1 3', or 'a' for all (empty to cancel): " picks
    [ -z "$picks" ] && return
    [[ $picks == [aA] ]] && picks=$(seq -s ' ' "$n")
    local chosen=" "
    for p in $picks; do
        if ! [[ $p =~ ^[1-9][0-9]?$ ]] || [ "$p" -gt "$n" ]; then echo "Skipping unknown option: $p"; continue; fi
        # shellcheck disable=SC2206
        if [[ ${acts[p]} == group* ]]; then pkgs+=(${strip_pkgs[${acts[p]#group }]}); else chosen+="${acts[p]} "; fi
    done
    picked() { [[ $chosen == *" $1 "* ]]; }

    # A fixed order (orphans after removals, cache last), whatever order they were typed in.
    if [ ${#pkgs[@]} -gt 0 ]; then
        mapfile -t installed < <(pacman -Qq "${pkgs[@]}" 2>/dev/null)
        if drop_needed && [ ${#installed[@]} -gt 0 ]; then
            sudo pacman -Rns "${installed[@]}"  # pacman lists everything it will remove and asks first
        fi
    fi
    picked services && sudo systemctl disable --now bluetooth.service avahi-daemon.service avahi-daemon.socket 2>/dev/null
    picked console && sudo systemctl set-default multi-user.target && echo "Restart to land on the text console: sudo reboot"
    if picked orphans; then
        mapfile -t orphans < <(pacman -Qdtq 2>/dev/null)
        if [ ${#orphans[@]} -gt 0 ]; then sudo pacman -Rns "${orphans[@]}"; else echo "No unneeded packages."; fi
    fi
    if picked cache; then
        command -v paccache >/dev/null || pkg pacman-contrib
        sudo paccache -rk1 && sudo paccache -ruk0
    fi
    picked configs && rm -rf "${configs[@]}" && echo "Leftover settings deleted."
    return 0
}
