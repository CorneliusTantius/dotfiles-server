# The terminal part of the laptop dotfiles: prompt, ls, history, btop, lazygit, vim. No desktop.
terminal_setup() {
    local url=https://github.com/CorneliusTantius/dotfiles/archive/refs/heads/main.tar.gz
    local tmp added backup d
    # kitty-terminfo: without it btop, vim and less don't know the terminal when you come from kitty
    pkg curl git less man-db bat eza fzf btop lazygit vim nano fastfetch kitty-terminfo || return 1
    sudo pacman -D -q --asexplicit kitty-terminfo >/dev/null  # so removing kitty itself leaves it
    tmp=$(mktemp -d) || return 1
    if ! curl -fsSL "$url" | tar -xz -C "$tmp" --strip-components=1 || [ ! -s "$tmp/.bashrc" ]; then
        echo "Could not download the dotfiles."; rm -rf "$tmp"; return 1
    fi

    backup="$HOME/.terminal-backup/$(date +%F-%H%M%S)"
    mkdir -p "$backup/.config" "$HOME/.config"
    if [ -f "$HOME/.bashrc" ]; then
        cp -a "$HOME/.bashrc" "$backup/"
        # Lines that tools added (nvm...) move to ~/.bashrc.local, which the new .bashrc loads
        touch "$HOME/.bashrc.local"
        added=$(grep -Fxv -f "$tmp/.bashrc" -e "PS1='[\u@\h \W]\\$ '" -e "alias ls='ls --color=auto'" "$HOME/.bashrc")
        [[ -n $added && $(<"$HOME/.bashrc.local") != *"$added"* ]] && printf '%s\n' "$added" >> "$HOME/.bashrc.local"
    fi
    cp "$tmp/.bashrc" "$HOME/.bashrc"
    for d in bat btop fastfetch git lazygit nano vim; do
        [ -e "$HOME/.config/$d" ] && cp -a "$HOME/.config/$d" "$backup/.config/"
        mkdir -p "$HOME/.config/$d" && cp -a "$tmp/.config/$d/." "$HOME/.config/$d/"
    done
    git config --global --get-all include.path 2>/dev/null | grep -Fqx '~/.config/git/quiet.conf' \
        || git config --global --add include.path '~/.config/git/quiet.conf'
    rm -rf "$tmp"
    echo "Done. The old files are in $backup. Log in again to see it."
}
