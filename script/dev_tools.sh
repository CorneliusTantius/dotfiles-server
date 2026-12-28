dev_tools() {
    local names=("rust (rustup)" "node (nvm, LTS)" "python + pip" "go" "base-devel, curl") i mark picks p nvm_tag
    local there=(rustup "$HOME/.nvm/nvm.sh" pip go fakeroot)  # what each one leaves behind
    for i in "${!names[@]}"; do
        mark=; command -v "${there[i]}" >/dev/null || [ -s "${there[i]}" ] && mark="installed"
        printf '  %d) %-20s \e[90m%s\e[0m\n' $((i + 1)) "${names[i]}" "$mark"
    done
    read -rp "Numbers, e.g. '1 3', or 'a' for all (empty to cancel): " picks
    [[ $picks == [aA] ]] && picks="1 2 3 4 5"
    for p in $picks; do
        case "$p" in
            1) pkg rustup && rustup default stable ;;
            2) # PROFILE makes the installer add its loader to ~/.bashrc even when the file doesn't exist yet.
               touch "$HOME/.bashrc"
               pkg curl || continue
               nvm_tag=$(curl -fsSL https://api.github.com/repos/nvm-sh/nvm/releases/latest | sed -nE 's/.*"tag_name": *"([^"]+)".*/\1/p')
               [ -z "$nvm_tag" ] && { echo "Could not find the latest nvm release."; continue; }
               echo "Installing nvm $nvm_tag"
               curl -fsSL "https://raw.githubusercontent.com/nvm-sh/nvm/$nvm_tag/install.sh" | NVM_DIR="$HOME/.nvm" PROFILE="$HOME/.bashrc" bash \
                 && export NVM_DIR="$HOME/.nvm" && . "$NVM_DIR/nvm.sh" && nvm install --lts \
                 && echo "nvm added to ~/.bashrc. Run 'source ~/.bashrc' (or log in again) to use node in this shell." ;;
            3) pkg python python-pip ;;
            4) pkg go ;;
            5) pkg base-devel curl ;;
            *) echo "Unknown option: $p" ;;
        esac
    done
}
