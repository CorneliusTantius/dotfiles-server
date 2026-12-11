lid_ignore() {
    sudo mkdir -p /etc/systemd/logind.conf.d
    printf '[Login]\nHandleLidSwitch=ignore\nHandleLidSwitchExternalPower=ignore\nHandleLidSwitchDocked=ignore\n' \
        | sudo tee /etc/systemd/logind.conf.d/lid-ignore.conf >/dev/null
    # HUP reloads logind config without killing sessions (restart could drop your SSH session).
    sudo systemctl kill -s HUP systemd-logind
    echo "Lid close is now ignored (on battery, AC and docked)."
}
