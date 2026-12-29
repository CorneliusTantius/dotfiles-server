# dotfiles-server

Setup scripts for a headless server.

## Server setup

`install.sh` turns a blank CachyOS install with no desktop into a headless server. Run it as your normal user:

```sh
curl -fsSL https://github.com/CorneliusTantius/dotfiles-server/archive/refs/heads/main.tar.gz | tar -xz && bash dotfiles-server-main/install.sh
```

Everything is on one screen, with how it is beside each name:

```
  x270
  Disk 20%   Memory 14%   CPU 46°C

  Access       > Tailscale         100.64.0.1
                 GitHub            CorneliusTantius

  System         Update            yesterday
                 Laptop lid        stays on when closed
                 Clean up          desktop leftovers, old packages

  Tools          Dev tools         rust, node, python, go, base-devel
                 Terminal look     installed
                 Claude Code       installed
                 Hermes            not installed

  Server apps    Ophanim           running
                 Seraphim          running
                 9router           running
                 DeepSeek Harness  running

  ↑↓ move   enter connect again   q quit
```

Arrow keys (or `j` and `k`) move, Enter does what the last line says, after you answer `y`. Ctrl+C stops what is running and brings you back. It asks for your password only when something needs it. It also works on the machine's own text console and on a phone.

- **Terminal look** is the terminal part of the [laptop dotfiles](https://github.com/CorneliusTantius/dotfiles). Your old files go to `~/.terminal-backup`.
- **Clean up** lists only what is installed and removes only what you pick. Packages something else still needs are kept, and pacman asks before removing anything.

On a blank server, go from top to bottom: the [server apps](#server-apps) need Tailscale and node, and Ophanim needs GitHub.

The screen itself is `script/ui.sh`, its rows are in `script/status.sh`, and each action has its own file in `script/`.

## Server apps

Each one becomes a systemd user service that starts at boot, at `https://<machine>.<tailnet>.ts.net:<port>`, for your own tailnet only. They need HTTPS certificates turned on in the Tailscale admin page. Pick one again to update it, or after changing the node version.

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
