github_setup() {
    ui_clear
    ui_row "" "Device code" "enter a code at github.com/login/device, on any device" "" "Log in" "" "Log in with a device code?" "Installs the GitHub CLI if it is missing."
    ui_row "" "Token" "paste one you made on GitHub" "" "Log in" "" "Log in with a token?" "Installs the GitHub CLI if it is missing."
    at=0; ui_on; ui_list pick "" "${FG}Log in to GitHub$OFF" || return 9
    ui_off
    pkg github-cli git || return 1
    case $at in
        0) gh auth login --hostname github.com --git-protocol https --web --scopes workflow || return 1 ;;
        1)
            echo "Create a token at https://github.com/settings/tokens (scopes: repo, read:org, workflow)."
            read -rsp "GitHub token: " token; echo
            [ -z "$token" ] && { echo "No token given."; return 1; }
            printf '%s' "$token" | gh auth login --with-token || return 1
            unset token ;;
    esac
    gh auth setup-git
    name=$(gh api user --jq '.name // .login')
    email=$(gh api user --jq '.email // empty')
    [ -z "$email" ] && email="$(gh api user --jq '"\(.id)+\(.login)@users.noreply.github.com"')"
    git config --global user.name "$name"
    git config --global user.email "$email"
    gh auth status
}
