#!/usr/bin/env bash
# Installer of this configuration on a NixOS machine that is already installed: clones the repo to ~/lomo, asks a few
# questions, writes `local.nix` and a Host Profile with this machine's hardware, and (after a last confirmation) switches.
# It never partitions, formats or touches a disk.
#
#   git clone <repo> ~/lomo && ~/lomo/install.sh
#   curl -fsSL <raw url of install.sh> | bash          # clones the repo first, then asks the same questions
#
#   --no-switch   write the files and stop (the switch command is printed)
#   --yes         take every default, no questions (answers can come from LOMO_FULLNAME, LOMO_HOST_NAME, LOMO_TIMEZONE, ...);
#                 it does not switch unless --switch is given too
#   --switch      with --yes: also run the switch
#   --dir <path>  where the checkout is (default ~/lomo; the config expects that path, so change it only for tests)
#   --help        this text
set -euo pipefail

REPO_URL=${LOMO_REPO:-https://github.com/Ergioz/lomo.git}
DIR="$HOME/lomo"
SWITCH=1
FORCE_SWITCH=0
YES=0

while [ $# -gt 0 ]; do
  case $1 in
    --no-switch) SWITCH=0 ;;
    --switch) FORCE_SWITCH=1 ;;
    --yes) YES=1 ;;
    --dir) DIR=${2:?--dir needs a path}; shift ;;
    --help | -h) sed -n '2,/^set -e/p' "$0" | sed '$d;s/^# \{0,1\}//'; exit 0 ;;
    *) echo "install.sh: unknown option $1 (try --help)" >&2; exit 2 ;;
  esac
  shift
done

say() { printf '\n==> %s\n' "$*"; }
die() { printf 'install.sh: %s\n' "$*" >&2; exit 1; }

# --- Preconditions ------------------------------------------------------------------------------------------------

[ -e /etc/NIXOS ] || die "this is not NixOS: the installer configures an installed NixOS system (it does not install one)"
[ "$(id -u)" -ne 0 ] || die "run it as your normal user, not root (it uses sudo only for the final switch)"
export NIX_CONFIG="experimental-features = nix-command flakes"

# git may be missing on a fresh install: borrow it from nixpkgs for this run.
if command -v git >/dev/null 2>&1; then
  g() { git "$@"; }
else
  g() { nix shell nixpkgs#git -c git "$@"; }
fi

if [ "$YES" -eq 0 ] && ! [ -r /dev/tty ]; then die "no terminal to ask on: use --yes to take the defaults"; fi

# ask <variable> <question> <default>: the environment (LOMO_<VARIABLE>) wins, then --yes, then the terminal.
ask() {
  local var=$1 question=$2 default=$3 env="LOMO_${1^^}" answer
  if [ -n "${!env:-}" ]; then printf -v "$var" '%s' "${!env}"; return; fi
  if [ "$YES" -eq 1 ]; then printf -v "$var" '%s' "$default"; return; fi
  read -r -p "$question [$default]: " answer </dev/tty
  printf -v "$var" '%s' "${answer:-$default}"
}

# confirm <question>: no by default; always yes with --yes.
confirm() {
  local answer
  [ "$YES" -eq 1 ] && return 0
  read -r -p "$1 [y/N]: " answer </dev/tty
  [[ $answer =~ ^[yYsS] ]]
}

# A Nix string literal: the value is escaped, so a quote or `${` in an answer cannot break the file.
nix_str() {
  local s=$1
  s=${s//\\/\\\\}; s=${s//\"/\\\"}; s=${s//\$\{/\\\$\{}
  printf '"%s"' "$s"
}

# --- The checkout -------------------------------------------------------------------------------------------------

say "Checkout in $DIR"
if [ -d "$DIR/.git" ]; then
  echo "already there: using it as it is (no pull, so nothing of yours is overwritten)"
elif [ -e "$DIR" ] && [ -n "$(ls -A "$DIR" 2>/dev/null)" ]; then
  die "$DIR exists and is not a checkout: move it away first"
else
  g clone "$REPO_URL" "$DIR"
fi
cd "$DIR"
[ -f flake.nix ] && [ -f local.nix ] && [ -f objects/system/data/host-template/default.nix ] \
  || die "$DIR does not look like this configuration (flake.nix, local.nix or the host template is missing)"

# --- Questions ----------------------------------------------------------------------------------------------------

USERNAME=$(id -un)
tz=$(timedatectl show -p Timezone --value 2>/dev/null || true)
layout=$(localectl status 2>/dev/null | sed -n 's/^ *X11 Layout: *//p' | head -n1 || true)
lang=${LANG:-en_US.UTF-8}; [[ $lang == *.UTF-8 ]] || lang=en_US.UTF-8

say "Settings (Enter keeps the value in brackets)"
echo "Account: $USERNAME (the user you are logged in as; the configuration is set up for it)"
ask FULLNAME "Full name shown for the account" "$USERNAME"
ask HOST_NAME "Host name of this machine" "$(hostname)"
ask TIMEZONE "Time zone" "${tz:-UTC}"
ask LOCALE "Language of the interface" "$lang"
ask REGIONAL "Regional format (dates, numbers, currency)" "$lang"
ask KEYBOARD "Keyboard layout" "${layout:-us}"
echo "Git identity: stamped on every commit you make. Leave both empty to be asked at your first commit."
ask GITNAME "Git name" ""
ask GITEMAIL "Git email" ""

[[ $HOST_NAME =~ ^[a-zA-Z0-9][a-zA-Z0-9-]*$ ]] || die "host name '$HOST_NAME': letters, digits and dashes only"
[ ! -e "objects/system/nix/hosts/$HOST_NAME" ] || die "objects/system/nix/hosts/$HOST_NAME already exists: pick another host name or remove it"

# --- Objects ------------------------------------------------------------------------------------------------------

# name|on by default|what it is. The names are `my.<name>.enable`; the text is the object's own summary when it has one.
CATALOG=(
  "networking|1|NetworkManager and network tools"
  "niri|1|the Niri compositor (the desktop)"
  "session|1|the shell and its daemon (needs niri)"
  "lockscreen|1|lock screen and login greeter (needs session)"
  "thunar|1|Thunar file manager"
  "dev|1|development tools"
  "dev.docker|1|Docker (needs dev)"
  "dev.node|1|Node.js (needs dev)"
  "librewolf|1|LibreWolf browser, restyled"
  "uiverify|1|screenshot and key-press tools for the shell"
  "windowbox|1|frames around floating windows (needs session)"
  "mdpreview|1|Markdown preview"
  "obsidian|1|Obsidian notes, themed"
  "spotube|1|Spotube music client"
  "tubehaus|1|TubeHaus"
  "nordvpn|0|NordVPN (needs an account)"
  "steam|0|Steam and gaming support"
)
on=()
labels=()
names=()
for entry in "${CATALOG[@]}"; do
  IFS='|' read -r name def text <<<"$entry"
  base=${name%%.*}
  if [ "$base" = "$name" ] && [ -f "objects/$name/object.toml" ]; then
    summary=$(sed -n 's/^summary = "\(.*\)"$/\1/p' "objects/$name/object.toml" | head -n1)
    [ -n "$summary" ] && text=$summary
  fi
  names+=("$name"); on+=("$def"); labels+=("$text")
done

if [ "$YES" -eq 0 ]; then
  say "What to install (the base system, shell, terminal and home layout are always on)"
  while true; do
    for i in "${!names[@]}"; do
      mark=" "; [ "${on[$i]}" = 1 ] && mark="x"
      printf '  %2d [%s] %-12s %s\n' "$((i + 1))" "$mark" "${names[$i]}" "${labels[$i]}"
    done
    read -r -p "Numbers to switch on or off, Enter to continue: " picks </dev/tty
    [ -z "$picks" ] && break
    for n in $picks; do
      if [[ $n =~ ^[0-9]+$ ]] && [ "$n" -ge 1 ] && [ "$n" -le "${#names[@]}" ]; then
        i=$((n - 1)); [ "${on[$i]}" = 1 ] && on[i]=0 || on[i]=1
      fi
    done
  done
fi

chosen=()
for i in "${!names[@]}"; do
  [ "${on[$i]}" = 1 ] || continue
  parent=${names[$i]%%.*}
  # A sub-option without its parent would not evaluate: drop it (the catalogue lists a parent before its children).
  if [ "$parent" != "${names[$i]}" ] && ! printf '%s\n' "${chosen[@]:-}" | grep -qx "$parent"; then
    echo "skipping ${names[$i]}: $parent is off"
    continue
  fi
  chosen+=("${names[$i]}")
done

# --- Confirm and write --------------------------------------------------------------------------------------------

say "This will write"
echo "  local.nix                                        your settings (user $USERNAME, host $HOST_NAME, ${#chosen[@]} objects)"
echo "  objects/system/nix/hosts/$HOST_NAME/              this machine's profile and its hardware-configuration.nix"
echo "and stage them with git (no commit). Nothing else on the system changes until the switch."
confirm "Write them?" || die "stopped, nothing written"

{
  cat <<EOF
# Per-person settings of this checkout (\`local.nix\`), written by install.sh. Edit by hand any time; run \`git add local.nix\` if you
# create it again (flakes only see tracked files). What each value does is described in the repository's README.
{
  username = $(nix_str "$USERNAME");
  fullName = $(nix_str "$FULLNAME");

  git = {
    name = $(nix_str "$GITNAME");
    email = $(nix_str "$GITEMAIL");
  };

  timeZone = $(nix_str "$TIMEZONE");
  locale = {
    default = $(nix_str "$LOCALE");
    regional = $(nix_str "$REGIONAL");
  };
  keyboard.layout = $(nix_str "$KEYBOARD");

  objects = [
EOF
  for name in "${chosen[@]}"; do printf '    %s\n' "$(nix_str "$name")"; done
  printf '  ];\n}\n'
} >local.nix

host="objects/system/nix/hosts/$HOST_NAME"
mkdir -p "$host"
cp objects/system/data/host-template/default.nix "$host/default.nix"
nixos-generate-config --show-hardware-config >"$host/hardware-configuration.nix" \
  || die "nixos-generate-config failed: no hardware description, nothing to build"
g add local.nix "$host"

# --- Switch -------------------------------------------------------------------------------------------------------

cmd="sudo nixos-rebuild switch --flake $DIR#$HOST_NAME"
# The switch changes the whole system, so --yes alone never does it: it needs --switch, or an answer typed at the terminal.
do_switch=0
if [ "$SWITCH" -eq 1 ]; then
  if [ "$YES" -eq 1 ]; then
    do_switch=$FORCE_SWITCH
  elif confirm "Build and switch the whole system now ($cmd)? It can take a long time"; then
    do_switch=1
  fi
fi
if [ "$do_switch" -eq 1 ]; then
  say "Switching"
  sudo env NIX_CONFIG="$NIX_CONFIG" nixos-rebuild switch --flake "$DIR#$HOST_NAME"
  say "Done. Log out and back in (or reboot) to start the new desktop."
else
  say "Files written. To switch whenever you want:"
  echo "  $cmd"
fi
