apps_menu() {
    while true; do
        clear
        echo "=== Apps ==="
        echo "1) Development tools"
        echo "2) Remove desktop leftovers (pick what)"
        echo "b) Back"
        read -rp "> " choice
        case "$choice" in
            1) dev_tools; pause ;;
            2) cleanup; pause ;;
            b|B) return ;;
            *) echo "Invalid choice."; pause ;;
        esac
    done
}
