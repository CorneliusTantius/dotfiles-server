# dotfiles-server

Setup scripts for a headless server.

## Server setup

The menu code lives in `install.sh`, and each menu section is a file in `script/`.

`install.sh` turns a blank CachyOS install with no desktop into a headless server. Run it as your normal user:

```sh
curl -fsSL https://github.com/CorneliusTantius/dotfiles-server/archive/refs/heads/main.tar.gz | tar -xz && bash dotfiles-server-main/install.sh
```

It asks for sudo once, shows the machine's status (kernel, last update, disk, memory, temperature, failed services, Wi-Fi, Tailscale, GitHub, lid close) and a menu: Tailscale (with Tailscale SSH), GitHub CLI login (device code or token), development tools (rust, nvm + node, python, go, base-devel), AI agents (Claude Code, Hermes), [server apps](#server-apps), a system update, ignoring the laptop lid, the terminal look of the [laptop dotfiles](https://github.com/CorneliusTantius/dotfiles) (your old files go to `~/.terminal-backup`), and removing desktop leftovers. The cleanup shows only what is installed, removes only what you pick, keeps packages something else still needs, and pacman asks before removing anything.

## Server apps

Apps → Install server apps. Each one becomes a systemd user service that starts at boot, at `https://<machine>.<tailnet>.ts.net:<port>`, for your own tailnet only. They need node and Tailscale from this menu, and HTTPS certificates turned on in the Tailscale admin page. Pick one again to update it, or after changing the node version.

| App | Port | Folder in `~/server` | Data | |
|---|---|---|---|---|
| Ophanim | 20000 | `ophanim` | `~/.ophanim` | Dashboard for this server. Private repo: log in to GitHub first |
| [Seraphim](https://github.com/CorneliusTantius/seraphim) | 20100 | `seraphim` | `~/.seraphim` | AI agent. Add an account on its page |
| [9router](https://www.npmjs.com/package/9router) | 20128 | `9router` | `~/.9router` | One address for many AI models. The first password is in `~/.9router/env` |
| [DeepSeek Harness](https://github.com/deepseek-ai/deepseek-harness) | 3080 | `deepseek-harness` | `~/.dsh` | DeepSeek's coding agent, an early preview: updates can break things |

9router and DeepSeek Harness are not mine. 9router sees only its own folders in your home. DeepSeek Harness can read and change your home folder, except saved logins (ssh, GitHub, Claude…) and the data of the other apps. Both can still use the network and the other apps on this machine. 9router stays at the version in `script/server_apps.sh`.

**DeepSeek Harness**

- **Log in:** open the link it prints, once on each device. The link changes with every start; the newest is in `journalctl --user -u deepseek-harness`.
- **Models:** add a key yourself under Settings → Models. For 9router on the same machine: Custom model API, OpenAI Chat Completions, `http://127.0.0.1:20128/v1`.
- **Folder:** choose any project in your home folder as its workspace, and keep its approval questions on. What it reads can go to the model you picked, `.env` files too.
- **Plugins:** comes with [dshmarket](https://dshmarket.com), a page to browse and install plugins. Plugins are other people's code and run with the app's full access. After adding one, restart it: `systemctl --user restart deepseek-harness`, or Restart in Ophanim.
- **Privacy:** usage data (also of dshmarket) and the upload of whole chats to DeepSeek are turned off (`~/.dsh/cordis.patch.yml` and the service file).
