dev_names=(rust node python go base-devel)
dev_notes=("rustup, stable" "nvm, latest long-term version" "with pip" "" "compilers, make, curl")
dev_there=(rustup "$HOME/.nvm/nvm.sh" pip go fakeroot)  # what each one leaves behind

dev_has() { command -v "${dev_there[$1]}" >/dev/null || [ -s "${dev_there[$1]}" ]; }
dev_have() { local i; for i in "${!dev_names[@]}"; do dev_has "$i" && echo "${dev_names[i]}"; done; }

dev_tools() {
    local i nvm_tag bad=0
    ui_clear
    for i in "${!dev_names[@]}"; do
        if dev_has "$i"; then ui_row "" "${dev_names[i]}" "installed" "" Install; else ui_row "" "${dev_names[i]}" "${dev_notes[i]}" "" Install; fi
    done
    ui_on; ui_list check "" "${FG}Dev tools$OFF" || return 9
    ui_off
    for i in "${!R_on[@]}"; do
        [ -n "${R_on[i]}" ] || continue
        case $i in
            0) pkg rustup && rustup default stable ;;
            1) # PROFILE makes the installer add its loader to ~/.bashrc even when the file doesn't exist yet.
               touch "$HOME/.bashrc"
               pkg curl || { bad=1; continue; }
               nvm_tag=$(curl -fsSL https://api.github.com/repos/nvm-sh/nvm/releases/latest | sed -nE 's/.*"tag_name": *"([^"]+)".*/\1/p')
               [ -z "$nvm_tag" ] && { echo "Could not find the latest nvm release."; bad=1; continue; }
               echo "Installing nvm $nvm_tag"
               curl -fsSL "https://raw.githubusercontent.com/nvm-sh/nvm/$nvm_tag/install.sh" | NVM_DIR="$HOME/.nvm" PROFILE="$HOME/.bashrc" bash \
                 && export NVM_DIR="$HOME/.nvm" && . "$NVM_DIR/nvm.sh" && nvm install --lts \
                 && echo "nvm added to ~/.bashrc. Run 'source ~/.bashrc' (or log in again) to use node in this shell." ;;
            2) pkg python python-pip ;;
            3) pkg go ;;
            4) pkg base-devel curl ;;
        esac || bad=1
    done
    return "$bad"
}
