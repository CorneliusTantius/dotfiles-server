# Desktop leftovers from a full CachyOS install. Nothing here is removed unless its group is picked.
# Never listed: base, kernels, limine/snapper, NetworkManager, tailscale, ufw, git/gh, yay.
strip_names=(
    "Wayland desktop"
    "Audio"
    "Bluetooth"
    "Media and codecs"
    "GUI apps"
    "Fonts"
    "GPU / 3D / video userspace"
    "Dev extras (cmake, nvm, lazygit)"
    "Extra filesystem tools"
    "Extra VPN / network tools"
    "Monitoring and misc"
    "Power and desktop session"
    "Kernel headers (only for building modules)"
)
strip_pkgs=(
    "mangowm waybar foot fuzzel mako swaybg grim slurp wl-clipboard wlr-randr wlctl-bin cachyos-drm-awaiter"
    "pipewire-alsa pipewire-pulse wireplumber wiremix pavucontrol alsa-utils alsa-plugins alsa-firmware sof-firmware"
    "bluez bluez-utils bluez-obex bluez-hid2hci bluetui"
    "vlc-plugins-all gst-libav gst-plugin-dav1d gst-plugin-pipewire gst-plugin-va gst-plugins-bad gst-plugins-ugly libdvdcss ffmpegthumbnailer"
    "nautilus btrfs-assistant udiskie poppler-glib libgsf libopenraw"
    "noto-fonts noto-fonts-cjk noto-fonts-emoji ttf-dejavu ttf-liberation ttf-bitstream-vera ttf-opensans ttf-jetbrains-mono ttf-meslo-nerd cantarell-fonts awesome-terminal-fonts"
    "lib32-mesa lib32-opencl-mesa lib32-vulkan-intel opencl-mesa vulkan-intel mesa-utils intel-media-driver intel-media-sdk"
    "cmake nvm lazygit"
    "jfsutils nilfs-utils f2fs-tools fsarchiver dmraid nfs-utils os-prober"
    "networkmanager-openvpn xl2tpd netctl modemmanager usb_modeswitch nss-mdns"
    "btop glances fastfetch duf pv hwinfo hwloc s-nail unrar"
    "power-profiles-daemon upower brightnessctl accountsservice xdg-user-dirs realtime-privileges"
    "linux-cachyos-headers linux-cachyos-lts-headers"
)
strip_extras=(
    "Disable bluetooth + avahi services"
    "Boot to text console (no graphical login)"
    "Remove orphaned packages"
    "Clean package cache (keep 1 version)"
    "Delete leftover configs (~/.config/waybar, yay, btop, ~/.cache/yay)"
)

cleanup() {
    local i n g=${#strip_names[@]} picks p pkgs=() installed=() orphans=()
    echo "Pick what to remove (space-separated numbers, e.g. '1 3 15'). Empty to cancel."
    for i in "${!strip_names[@]}"; do
        # shellcheck disable=SC2086  # package list is meant to split
        n=$(pacman -Qq ${strip_pkgs[i]} 2>/dev/null | wc -l)
        printf '  %2d) %-44s %2d installed\n' $((i + 1)) "${strip_names[i]}" "$n"
    done
    echo "  -- other cleanup --"
    for i in "${!strip_extras[@]}"; do printf '  %2d) %s\n' $((g + i + 1)) "${strip_extras[i]}"; done
    read -rp "> " picks
    [ -z "$picks" ] && return

    for p in $picks; do
        if ! [[ "$p" =~ ^[0-9]+$ ]] || [ "$p" -lt 1 ] || [ "$p" -gt $((g + ${#strip_extras[@]})) ]; then
            echo "Skipping unknown option: $p"
        elif [ "$p" -le "$g" ]; then
            # shellcheck disable=SC2206
            pkgs+=(${strip_pkgs[p - 1]})
        fi
    done

    if [ ${#pkgs[@]} -gt 0 ]; then
        mapfile -t installed < <(pacman -Qq "${pkgs[@]}" 2>/dev/null)
        if [ ${#installed[@]} -gt 0 ]; then
            sudo pacman -Rns "${installed[@]}"  # pacman lists everything it will remove and asks first
        else
            echo "Nothing from those groups is installed."
        fi
    fi

    # Extras run in this fixed order (orphans after removals, cache last), whatever order they were typed in.
    picked() { [[ " $picks " == *" $((g + $1)) "* ]]; }
    picked 1 && sudo systemctl disable --now bluetooth.service avahi-daemon.service avahi-daemon.socket 2>/dev/null
    picked 2 && sudo systemctl set-default multi-user.target
    if picked 3; then
        mapfile -t orphans < <(pacman -Qdtq 2>/dev/null)
        if [ ${#orphans[@]} -gt 0 ]; then sudo pacman -Rns "${orphans[@]}"; else echo "No orphaned packages."; fi
    fi
    if picked 4; then
        command -v paccache >/dev/null || pkg pacman-contrib
        sudo paccache -rk1 && sudo paccache -ruk0
    fi
    picked 5 && rm -rf ~/.config/waybar ~/.config/yay ~/.config/btop ~/.cache/yay && echo "Leftover configs deleted."
    picked 2 && echo "Reboot to land on the text console: sudo reboot"
    return 0
}
