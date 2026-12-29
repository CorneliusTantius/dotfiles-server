tailscale_setup() {
    pkg tailscale || return 1
    sudo systemctl enable --now tailscaled
    read -rp "Auth key (leave empty to log in with a link): " key
    args=(--ssh)  # Tailscale SSH always on
    [ -n "$key" ] && args+=(--auth-key "$key")
    sudo tailscale up "${args[@]}"
    tailscale ip -4
}
