dev_tools() {
    echo "Select tools (space-separated numbers, e.g. '1 3 4'):"
    echo "  1) rust (rustup)   2) nvm + node LTS   3) python + pip   4) curl   5) base-devel   6) all"
    read -rp "> " picks
    [[ " $picks " == *" 6 "* ]] && picks="1 2 3 4 5"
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
            4) pkg curl ;;
            5) pkg base-devel ;;
            *) echo "Unknown option: $p" ;;
        esac
    done
}
