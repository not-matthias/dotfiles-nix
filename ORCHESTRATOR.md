# Orchestrator policy

Used by the `project-orchestrator` skill. Actions that are not listed: ask.

| Action | Level | Conditions |
|---|---|---|
| `push-branch` | auto | |
| `open-pr` | auto | |
| `reply-and-resolve` | auto | Bots only |
| `merge` | auto | Independent agent review and required checks pass. The repository has no CI: use `--allow-no-checks` |
| `push-main` | auto | Same as `merge` |
| `force-push` | auto | Only branches the orchestrator created, with `--force-with-lease`. All other branches: ask. `main`: never |
| `update-deps` | auto | Only flake inputs whose repository is `not-matthias/*`. All other inputs: ask |
| `deploy:pc` | ask | auto only if the project being shipped sets `deploy:pc` to auto in its own policy and nothing else gets activated |
| `deploy:framework` | ask | |
| `cleanup` | auto | Move `.agents/` and other untracked notes to the main checkout first |

## Required checks

- Pre-commit hooks pass (alejandra, shellcheck, deadnix).
- `nix build .#nixosConfigurations.<host>.config.system.build.toplevel --no-link --print-out-paths` for every host the change affects. Shared modules and `flake.lock`: `framework` and `pc`.
- New files are tracked by git, otherwise the flake does not see them.

## Deploy: pc

- Runs live services, for example matej. A deploy activates everything on `main`: list it with `nix store diff-closures /run/current-system <new path>`.
- Before: `readlink /run/current-system` gives the rollback path.
- Command, on pc: `nh os switch -H pc . -- --accept-flake-config`
- Health check: `systemctl --failed` and `systemctl --user --failed` show no new units. `systemctl --user show matej -p ActiveState,NRestarts` is active and `NRestarts` does not rise.
- Rollback: `sudo nix-env -p /nix/var/nix/profiles/system --set <rollback path> && sudo <rollback path>/bin/switch-to-configuration switch`

## Deploy: framework

- The laptop the user works on.
- Command, on framework: `nh os switch -H framework . -- --accept-flake-config`
- Before, health check and rollback: as for pc, without matej.
