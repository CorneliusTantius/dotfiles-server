logins_menu() {
    while true; do
        clear
        echo "=== Logins ==="
        echo "1) Tailscale setup"
        echo "2) GitHub CLI + login"
        echo "b) Back"
        read -rp "> " choice
        case "$choice" in
            1) tailscale_setup; pause ;;
            2) github_setup; pause ;;
            b|B) return ;;
            *) echo "Invalid choice."; pause ;;
        esac
    done
}
