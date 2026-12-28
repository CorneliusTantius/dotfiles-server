system_menu() {
    while true; do
        clear
        echo "=== System ==="
        echo "1) Update system (pacman -Syu)"
        echo "2) Ignore laptop lid close"
        echo "3) Terminal look (from the laptop dotfiles)"
        echo "b) Back"
        read -rp "> " choice
        case "$choice" in
            1) sudo pacman -Syu --noconfirm; pause ;;
            2) lid_ignore; pause ;;
            3) terminal_setup; pause ;;
            b|B) return ;;
            *) echo "Invalid choice."; pause ;;
        esac
    done
}
