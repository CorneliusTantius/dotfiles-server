# DeepSeek Harness (coding agent with a web page) as a service of your user, reachable only through Tailscale.
# Run it again to update it, or after changing the node version.
deepseek_setup() {
    local port=3080 app="$HOME/server/deepseek-harness" data="$HOME/.dsh" work="$HOME/server/deepseek-harness/work"
    local unit="$HOME/.config/systemd/user/deepseek-harness.service" node host link i
    [ -s "$HOME/.nvm/nvm.sh" ] && . "$HOME/.nvm/nvm.sh"
    node=$(command -v node) || { echo "Install node first (Install dev tools)."; return 1; }
    host=$(tailscale status --json 2>/dev/null | "$node" -p 'JSON.parse(require("fs").readFileSync(0)).Self.DNSName.replace(/\.$/, "")' 2>/dev/null)
    [ -n "$host" ] || { echo "Connect Tailscale first (Login)."; return 1; }

    mkdir -p "$app" "$data" "$work" "$(dirname "$unit")" && chmod 700 "$data" || return 1
    [ -f "$app/package.json" ] || echo '{"name":"deepseek-harness-host","private":true}' > "$app/package.json"
    echo "Installing DeepSeek Harness (about 830 MB, takes a few minutes)..."
    # No stable version exists yet, so this takes npm's "latest"
    npm install --prefix "$app" --engine-strict --no-audit --no-fund @deepseek-ai/dsh@latest || return 1

    # By default whole chats are sent to DeepSeek along with requests to its own models. Your own file is left alone.
    [ -e "$data/cordis.patch.yml" ] || printf '%s\n' '- id: session-log-deepseek' '  config:' '    enabled: false' > "$data/cordis.patch.yml"

    cat > "$unit" <<UNIT
[Unit]
Description=DeepSeek Harness, a coding agent with a web page
After=network-online.target

[Service]
WorkingDirectory=$work
Environment=PATH=$(dirname "$node"):/usr/local/bin:/usr/bin:/bin
Environment=DSH_HOME=$data DSH_TELEMETRY_DISABLED=1 DSH_TELEMETRY_MODE=DISABLED
ExecStart=$node $app/node_modules/@deepseek-ai/dsh/lib/bin.js --profile web --no-open --port $port --trusted-host $host --public-url https://$host:$port/
Restart=on-failure
RestartSec=5
# It runs commands a model wrote: of your home folder it sees only its own data and $work.
NoNewPrivileges=yes
ProtectSystem=strict
PrivateTmp=yes
ProtectHome=tmpfs
BindReadOnlyPaths=-$HOME/.nvm $app
BindPaths=$data $work
ReadWritePaths=$data $work

[Install]
WantedBy=default.target
UNIT
    systemctl --user daemon-reload && systemctl --user enable -q deepseek-harness && systemctl --user restart deepseek-harness || return 1
    # Keep it running while nobody is logged in
    [ "$(loginctl show-user "$USER" -p Linger --value)" = yes ] || sudo loginctl enable-linger "$USER"
    tailscale serve --bg --https=$port "http://127.0.0.1:$port" >/dev/null 2>&1 || sudo tailscale serve --bg --https=$port "http://127.0.0.1:$port" || return 1

    for i in {1..60}; do
        link=$(deepseek_link) && break
        systemctl --user is-failed -q deepseek-harness && break
        sleep 1
    done
    [ -n "$link" ] || { echo "It did not start. See: journalctl --user -u deepseek-harness"; return 1; }
    echo "Running. Open this link once on each device to log in, and don't share it:"
    echo "$link"
}

# The login link of the running service; it changes with every start
deepseek_link() {
    journalctl --user -o cat _SYSTEMD_INVOCATION_ID="$(systemctl --user show -p InvocationID --value deepseek-harness)" 2>/dev/null \
        | sed -nE 's/^dsh web: *(https[^ ]+).*/\1/p' | tail -n1 | grep .
}
