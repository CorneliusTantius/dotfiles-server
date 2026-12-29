apps_menu() {
    while true; do
        clear
        echo "=== Apps ==="
        echo "1) Install dev tools"
        echo "2) Install AI agent"
        echo "3) Install server apps"
        echo "4) Cleanup apps and config"
        echo "b) Back"
        read -rp "> " choice
        case "$choice" in
            1) dev_tools; pause ;;
            2) ai_agent_menu ;;
            3) server_apps_menu ;;
            4) cleanup; pause ;;
            b|B) return ;;
            *) echo "Invalid choice."; pause ;;
        esac
    done
}
