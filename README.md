# dotfiles-server

Setup scripts for a headless server.

## Server setup

The menu code lives in `install.sh`, and each menu section is a file in `script/`.

`install.sh` turns a blank CachyOS install with no desktop into a headless server. Run it as your normal user:

```sh
curl -fsSL https://github.com/CorneliusTantius/dotfiles-server/archive/refs/heads/main.tar.gz | tar -xz && bash dotfiles-server-main/install.sh
```

It asks for sudo once, shows the machine's status (kernel, last update, disk, memory, temperature, failed services, Wi-Fi, Tailscale, GitHub, lid close) and a menu: Tailscale (with Tailscale SSH), GitHub CLI login (device code or token), development tools (rust, nvm + node, python, go, base-devel), AI agents (Claude Code, Hermes, DeepSeek Harness), a system update, ignoring the laptop lid, the terminal look of the [laptop dotfiles](https://github.com/CorneliusTantius/dotfiles) (your old files go to `~/.terminal-backup`), and removing desktop leftovers. The cleanup shows only what is installed, removes only what you pick, keeps packages something else still needs, and pacman asks before removing anything.

## DeepSeek Harness

Apps → Install AI agent → DeepSeek Harness installs [DeepSeek's coding agent](https://github.com/deepseek-ai/deepseek-harness) as a systemd user service, at `https://<machine>.<tailnet>.ts.net:3080`, for your own tailnet only. Needs node and Tailscale from this menu, and HTTPS certificates turned on in the Tailscale admin page. Pick it again to update, or after changing the node version.

- **Log in:** open the link it prints, once on each device. The link changes with every start; the newest is in `journalctl --user -u deepseek-harness`.
- **Models:** add a key yourself under Settings → Models. For 9router on the same machine: Custom model API, OpenAI Chat Completions, `http://127.0.0.1:20128/v1`.
- **Folders:** it works in `~/server/deepseek-harness/work` and keeps its data and keys in `~/.dsh`. The rest of your home folder is hidden from it, but it can still use the network and other apps on this machine, so keep its approval questions on.
- **Privacy:** usage data and the upload of whole chats to DeepSeek are turned off (`~/.dsh/cordis.patch.yml` and the service file).

It is an early preview: updates can break things.
