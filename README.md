# dotfiles-server

Setup scripts for a headless server.

## Server setup

The menu code lives in `install.sh`, and each menu section is a file in `script/`.

`install.sh` turns a blank CachyOS install with no desktop into a headless server. Run it as your normal user:

```sh
curl -fsSL https://github.com/CorneliusTantius/dotfiles-server/archive/refs/heads/main.tar.gz | tar -xz && bash dotfiles-server-main/install.sh
```

It asks for sudo once, shows the machine's status (kernel, last update, disk, memory, temperature, failed services, Wi-Fi, Tailscale, GitHub, lid close) and a menu: Tailscale (with Tailscale SSH), GitHub CLI login (device code or token), development tools (rust, nvm + node, python, go, base-devel), AI agents (Claude Code, Hermes), a system update, ignoring the laptop lid, the terminal look of the [laptop dotfiles](https://github.com/CorneliusTantius/dotfiles) (your old files go to `~/.terminal-backup`), and removing desktop leftovers. The cleanup shows only what is installed, removes only what you pick, keeps packages something else still needs, and pacman asks before removing anything.
