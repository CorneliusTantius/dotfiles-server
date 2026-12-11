# dotfiles-server

Setup scripts for a headless server.

## Server setup

`server-setup.sh` turns a blank CachyOS install with no desktop into a headless server. Run it as your normal user:

```sh
curl -fsSL https://raw.githubusercontent.com/CorneliusTantius/dotfiles-server/main/server-setup.sh -o server-setup.sh && bash server-setup.sh
```

It asks for sudo once, shows the machine's status (kernel, last update, Wi-Fi, Tailscale, GitHub, lid close) and a menu: Tailscale (with Tailscale SSH), GitHub CLI login (device code or token), development tools (rust, nvm + node, python, curl, base-devel), a system update, ignoring the laptop lid, and removing desktop leftovers. The cleanup only removes the package groups and steps you pick, and pacman asks before removing anything.
