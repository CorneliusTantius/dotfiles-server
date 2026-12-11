ai_agent_menu() {
    while true; do
        clear
        echo "=== Install AI agent ==="
        echo "1) Hermes"
        echo "b) Back"
        read -rp "> " choice
        case "$choice" in
            1) curl -fsSL https://hermes-agent.nousresearch.com/install.sh | bash; pause ;;
            b|B) return ;;
            *) echo "Invalid choice."; pause ;;
        esac
    done
}
