have_app() { { command -v "$1" || [ -x "$HOME/.local/bin/$1" ]; } >/dev/null && echo installed; }

ai_agent_menu() {
    while true; do
        clear
        echo "=== Install AI agent ==="
        printf '1) Claude Code  \e[90m%s\e[0m\n' "$(have_app claude)"
        printf '2) Hermes       \e[90m%s\e[0m\n' "$(have_app hermes)"
        echo "b) Back"
        read -rp "> " choice
        case "$choice" in
            1) curl -fsSL https://claude.ai/install.sh | bash; pause ;;
            2) curl -fsSL https://hermes-agent.nousresearch.com/install.sh | bash; pause ;;
            b|B) return ;;
            *) echo "Invalid choice."; pause ;;
        esac
    done
}
