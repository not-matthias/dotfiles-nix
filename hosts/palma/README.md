# Boox Palma

Sets up KOReader on the Boox Palma 3 over SSH, with the `palma` command.

| File | Content |
| --- | --- |
| `config.nix` | Expected apps, KOReader plugins and settings |
| `default.nix` | The `palma` command |
| `start-sshd` | Script that starts SSH at boot or from a home screen button |

## First setup

### 1. Install the apps

Install these from F-Droid. Termux and its add-ons must come from the same source.

- DuckDuckGo
- KOReader
- Tailscale
- Termux
- Termux:Boot
- Termux:Widget

Sign in to Tailscale and name the device `palma-3`. Open KOReader once.

### 2. Set up SSH

In Termux on the Palma:

```sh
pkg install openssh rsync
termux-setup-storage # allow access to files
passwd               # needed once, to copy the key
sshd
```

On the laptop:

```sh
ssh-copy-id -i ~/.ssh/id_ed25519.pub palma
ssh palma uptime
```

When the key works, set these in `$PREFIX/etc/ssh/sshd_config` on the Palma, then restart `sshd`:

```
PasswordAuthentication no
KbdInteractiveAuthentication no
```

The SSH host `palma` is defined in `modules/home/programs/ssh.nix`.

### 3. Push the configuration

Rebuild the laptop with `bf`. Close KOReader with **Exit** in its menu, then:

```sh
palma diff
palma push
```

### 4. Start SSH without typing

- **Button:** add the Termux:Widget widget to the home screen and tap `start-sshd`.
- **At boot:** open Termux:Boot once. In the BOOX settings, let Termux and Termux:Boot start automatically and exclude them from battery optimization.

### 5. Add accounts in KOReader

Enter the Miniflux token and the AnkiConnect address in the plugins' own settings. They stay on the Palma and in the local backup. Do not put them in `config.nix`.

## Daily use

| Command | Effect |
| --- | --- |
| `palma diff` | Lists missing apps and what `push` would change |
| `palma pull` | Backs up KOReader and highlights to `~/.local/share/palma` |
| `palma push` | Runs `pull`, then installs the plugins, settings and `start-sshd`, and opens the Android installer for missing `apks` |

Replaced backup files move to `~/.local/share/palma/old/`.

To change plugins or settings, edit `config.nix`, run `bf`, then `palma diff` and `palma push`.

- `push` deletes plugins that are not in `config.nix`, and changes made inside plugin folders.
- A setting removed from `config.nix` keeps its last value in KOReader.

Books are synced from the books repository with `sync-palma`.

## Troubleshooting

- **`Connection refused` on port 8022:** `sshd` is not running. Tap the button, or run `sshd` in Termux.
- **`palma diff` wants to delete a plugin from `config.nix`:** the installed command is outdated. Run `bf` first.
- **`palma diff` shows only `anki.koplugin/profiles/basic.lua`:** KOReader reformatted the file. Compare the values before pushing if you edited the profile on the Palma.
