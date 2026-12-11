github_setup() {
    pkg github-cli git || return 1
    echo "Log in with:"
    echo "  1) Device code (enter a code at github.com/login/device on another device)"
    echo "  2) Token"
    read -rp "> " how
    case "$how" in
        1) gh auth login --hostname github.com --git-protocol https --web --scopes workflow || return 1 ;;
        2)
            echo "Create a token at https://github.com/settings/tokens (scopes: repo, read:org, workflow)."
            read -rsp "GitHub token: " token; echo
            [ -z "$token" ] && { echo "No token given."; return 1; }
            printf '%s' "$token" | gh auth login --with-token || return 1
            unset token ;;
        *) echo "Invalid choice."; return 1 ;;
    esac
    gh auth setup-git
    name=$(gh api user --jq '.name // .login')
    email=$(gh api user --jq '.email // empty')
    [ -z "$email" ] && email="$(gh api user --jq '"\(.id)+\(.login)@users.noreply.github.com"')"
    git config --global user.name "$name"
    git config --global user.email "$email"
    gh auth status
}
