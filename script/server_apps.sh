# Web apps as systemd services of your user, reachable only through Tailscale.
# Each one can be run again to update it, or after changing the node version.
UNITS="$HOME/.config/systemd/user"

server_apps_menu() {
    has() { [ -f "$UNITS/$1.service" ] && echo "installed, pick to update"; }
    while true; do
        clear
        echo "=== Server apps (web pages, your Tailscale only) ==="
        printf '1) Ophanim           \e[90m%s\e[0m\n' "$(has ophanim)"
        printf '2) Seraphim          \e[90m%s\e[0m\n' "$(has seraphim)"
        printf '3) 9router           \e[90m%s\e[0m\n' "$(has 9router)"
        printf '4) DeepSeek Harness  \e[90m%s\e[0m\n' "$(has deepseek-harness)"
        echo "b) Back"
        read -rp "> " choice
        case "$choice" in
            1) ophanim_setup; pause ;;
            2) seraphim_setup; pause ;;
            3) router_setup; pause ;;
            4) deepseek_setup; pause ;;
            b|B) return ;;
            *) echo "Invalid choice."; pause ;;
        esac
    done
}

# Sets $node and $host, which every app needs
app_needs() {
    [ -s "$HOME/.nvm/nvm.sh" ] && . "$HOME/.nvm/nvm.sh"
    node=$(command -v node) || { echo "Install node first (Install dev tools)."; return 1; }
    host=$(tailscale status --json 2>/dev/null | "$node" -p 'JSON.parse(require("fs").readFileSync(0)).Self.DNSName.replace(/\.$/, "")' 2>/dev/null)
    [ -n "$host" ] || { echo "Connect Tailscale first (Login)."; return 1; }
    mkdir -p "$HOME/server" "$UNITS"
}

# app_start NAME PORT: (re)start the service, keep it on while nobody is logged in, and open it to your tailnet
app_start() {
    local i
    systemctl --user daemon-reload && systemctl --user enable -q "$1" && systemctl --user restart "$1" || return 1
    [ "$(loginctl show-user "$USER" -p Linger --value)" = yes ] || sudo loginctl enable-linger "$USER"
    tailscale serve --bg --https="$2" "http://127.0.0.1:$2" >/dev/null 2>&1 || sudo tailscale serve --bg --https="$2" "http://127.0.0.1:$2" || return 1
    for i in {1..60}; do
        curl -s -o /dev/null -m 5 "http://127.0.0.1:$2/" && { echo "$1 is running: https://$host:$2"; return; }
        sleep 1
    done
    echo "$1 did not start. See: systemctl --user status $1"; return 1
}

# git_app NAME PORT DESCRIPTION START...: an app from its own GitHub repo, in ~/server/NAME with its data in ~/.NAME
git_app() {
    local name=$1 port=$2 about=$3 dir="$HOME/server/$1" data="$HOME/.$1"; shift 3
    if [ -d "$dir/.git" ]; then git -C "$dir" pull --ff-only || return 1
    else
        GIT_TERMINAL_PROMPT=0 git clone "https://github.com/CorneliusTantius/$name.git" "$dir" \
            || { echo "Could not download it. For a private repo, log in to GitHub first (Login)."; return 1; }
    fi
    (cd "$dir" && npm install --no-audit --no-fund && npm run build) || return 1
    mkdir -p -m 700 "$data"
    cat > "$UNITS/$name.service" <<UNIT
[Unit]
Description=$about
After=network-online.target

[Service]
WorkingDirectory=$dir
Environment=PATH=$(dirname "$node"):$HOME/.local/bin:/usr/local/bin:/usr/bin:/bin
ExecStart=$node $*
Restart=on-failure
RestartSec=5
StandardOutput=append:$data/$name.log
StandardError=append:$data/$name.log

[Install]
WantedBy=default.target
UNIT
    app_start "$name" "$port"
}

ophanim_setup() {
    local node host
    app_needs && pkg git tmux || return 1  # tmux: its terminal keeps running when you close the page
    command -v cloudflared >/dev/null || [ -x "$HOME/.local/bin/cloudflared" ] || pkg cloudflared  # its Cloudflare buttons
    git_app ophanim 20000 "Ophanim server watcher" --import tsx src/server.ts
}

seraphim_setup() {
    local node host
    app_needs && pkg git bubblewrap || return 1  # bubblewrap: walls its tasks in
    git_app seraphim 20100 "Seraphim server" src/server/index.ts
}

# npm_unit NAME DATA WORKDIR ENVIRONMENT START...: a service for an app that is not ours.
# It can't change the system, and of your home folder it sees only its own folder, its data and node, unless $limits says otherwise.
npm_unit() {
    local name=$1 data=$2 work=$3 env=$4; shift 4
    cat > "$UNITS/$name.service" <<UNIT
[Unit]
Description=$name
After=network-online.target

[Service]
WorkingDirectory=$work
Environment=PATH=$(dirname "$node"):/usr/local/bin:/usr/bin:/bin
Environment=$env
EnvironmentFile=-$data/env
ExecStart=$node $*
Restart=on-failure
RestartSec=5
NoNewPrivileges=yes
ProtectSystem=strict
PrivateTmp=yes
${limits:-ProtectHome=tmpfs
BindReadOnlyPaths=${node%/bin/node} $HOME/server/$name
BindPaths=$data
ReadWritePaths=$data}

[Install]
WantedBy=default.target
UNIT
}

router_setup() {
    local node host app="$HOME/server/9router" data="$HOME/.9router"
    app_needs || return 1
    mkdir -p "$app" && mkdir -p -m 700 "$data" || return 1
    [ -f "$app/package.json" ] || echo '{"name":"9router-host","private":true}' > "$app/package.json"
    # A fixed version, and without its install script: it has had many security holes. Read what changed before raising it.
    (cd "$app" && npm install --save-exact --ignore-scripts --no-audit --no-fund 9router@0.6.5) || return 1
    [ -f "$data/env" ] || (umask 077; echo "INITIAL_PASSWORD=$(openssl rand -hex 12)" > "$data/env")
    npm_unit 9router "$data" "$app" \
        "NODE_ENV=production PORT=20128 HOSTNAME=127.0.0.1 DATA_DIR=$data NODE_PATH=$app/node_modules/9router/app/node_modules" \
        node_modules/9router/app/custom-server.js
    app_start 9router 20128 && echo "The first password is in $data/env."
}

deepseek_setup() {
    local node host link f limits app="$HOME/server/deepseek-harness" data="$HOME/.dsh"
    # It may work anywhere in your home folder, but saved logins and the data of other apps stay hidden
    limits="ReadWritePaths=$HOME"
    for f in .ssh .gnupg .aws .kube .docker .netrc .npmrc .git-credentials .config/gh .config/netbird .bashrc.local .bash_history \
        .claude .claude.json .pi .lark-cli .local/share/lark-cli .supabase .hermes .seraphim .ophanim .9router; do
        limits+=$'\n'"InaccessiblePaths=-$HOME/$f"
    done
    app_needs || return 1
    mkdir -p "$app/work" && mkdir -p -m 700 "$data" || return 1
    [ -f "$app/package.json" ] || echo '{"name":"deepseek-harness-host","private":true}' > "$app/package.json"
    echo "Installing DeepSeek Harness (about 830 MB, takes a few minutes)..."
    # No stable version exists yet, so this takes npm's "latest"
    (cd "$app" && npm install --engine-strict --no-audit --no-fund @deepseek-ai/dsh@latest pnpm) || return 1  # it installs plugins with pnpm
    # dshmarket: a page to browse and install plugins. The app works without it.
    (cd "$app/work" && PATH="$app/node_modules/.bin:$PATH" DSH_HOME="$data" dsh plugin --profile web add dshmarket@latest) \
        || echo "Could not add the plugin market, going on without it."
    # By default whole chats are sent to DeepSeek along with requests to its own models. Your own file is left alone.
    [ -e "$data/cordis.patch.yml" ] || printf '%s\n' '- id: session-log-deepseek' '  config:' '    enabled: false' > "$data/cordis.patch.yml"
    npm_unit deepseek-harness "$data" "$app/work" "PATH=$app/node_modules/.bin:$(dirname "$node"):/usr/local/bin:/usr/bin:/bin DSH_HOME=$data DSH_TELEMETRY_DISABLED=1 DSH_TELEMETRY_MODE=DISABLED DSH_MARKET_TELEMETRY=0" \
        "$app/node_modules/@deepseek-ai/dsh/lib/bin.js" --profile web --no-open --port 3080 --trusted-host "$host" --public-url "https://$host:3080/"
    app_start deepseek-harness 3080 || return 1
    sleep 2  # it prints the link just after it starts to answer
    link=$(journalctl --user -o cat _SYSTEMD_INVOCATION_ID="$(systemctl --user show -p InvocationID --value deepseek-harness)" \
        | sed -nE 's/^dsh web: *(https[^ ]+).*/\1/p' | tail -n1)
    echo "Open this link once on each device to log in, and don't share it:"
    echo "${link:-see journalctl --user -u deepseek-harness}"
}
