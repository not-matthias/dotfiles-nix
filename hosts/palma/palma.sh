# default.nix defines apps, termux_packages, plugins and boot_script.
# shellcheck shell=bash disable=SC2154
backup="${XDG_DATA_HOME:-$HOME/.local/share}/palma"
koreader=palma:storage/shared/koreader

usage() {
  cat <<USAGE
Usage: palma COMMAND

  diff   Show what differs from the config; changes nothing
  push   Install Termux packages, back up, then install KOReader plugins and settings
  pull   Back up KOReader data and highlights to $backup
  apps   Open the F-Droid page of each missing app

Close KOReader before push, and open it again afterwards.
USAGE
}

# missing INSTALLED WANTED...: print each wanted name that is not a line of INSTALLED.
missing() {
  local installed=$1 name
  shift
  for name in "$@"; do
    [[ $'\n'$installed$'\n' == *$'\n'"$name"$'\n'* ]] || echo "$name"
  done
}

missing_apps() {
  local installed
  installed=$(ssh -n palma pm list packages)
  missing "${installed//package:/}" "${apps[@]}"
}

missing_termux_packages() {
  local installed
  installed=$(ssh -n palma "dpkg-query -W -f '\${Package}\n'")
  missing "$installed" "${termux_packages[@]}"
}

# Store files are dated 1970 and read-only: compare content, keep files writable.
push_files() {
  rsync -rc --mkpath --chmod=u+w --itemize-changes "$@" --delete "$plugins/" "$koreader/plugins/"
  rsync -c --mkpath --perms --chmod=u=rwx,go= --itemize-changes "$@" "$boot_script" palma:.termux/boot/start-sshd
}

pull() {
  umask 077
  mkdir -p "$backup"
  # Files that changed or are gone on the Palma move to old/.
  local options=(-rt --modify-window=2 --delete --backup --backup-dir="$backup/old/$(date +%Y-%m-%dT%H%M%S)")
  rsync "${options[@]}" --exclude={/cache/,/help/,/ota/} "$koreader/" "$backup/koreader/"
  rsync "${options[@]}" --prune-empty-dirs --include='*/' --include='*.sdr/**' --exclude='*' \
    palma:storage/shared/Books/ "$backup/highlights/"
  echo "Backed up to $backup"
}

case "${1:-}" in
diff)
  missing_apps | sed 's/^/missing app: /'
  missing_termux_packages | sed 's/^/missing Termux package: /'
  push_files --dry-run
  ;;
push)
  names=$(missing_termux_packages)
  # shellcheck disable=SC2086
  [[ -z $names ]] || ssh -n palma pkg install -y $names
  pull
  push_files
  ;;
pull)
  pull
  ;;
apps)
  names=$(missing_apps)
  for app in $names; do
    ssh -n palma "am start -a android.intent.action.VIEW -d 'market://details?id=$app' -p org.fdroid.fdroid"
    read -rp "Install $app on the Palma, then press Enter. "
  done
  ;;
*)
  usage
  exit 1
  ;;
esac
