# Per-person settings of this checkout (`local.nix`). `install.sh` rewrites this file for your machine; edit it by hand any time
# (run `git add local.nix` if you create it again: flakes only see tracked files). What each value does is in the README.
{
  # The primary account: the user you log in as. It also decides the checkout path (`/home/<username>/lomo`).
  username = "user";

  # The name shown for the account (login screen).
  fullName = "User";

  # Git identity written into `~/.config/git/config`. It is stamped on every commit you make; an empty value is left unset
  # and git asks for it at your first commit.
  git = {
    name = "";
    email = "";
  };

  # Clock, language and keyboard of the machine.
  timeZone = "UTC";
  locale = {
    default = "en_US.UTF-8"; # the UI language
    regional = "en_US.UTF-8"; # dates, numbers, currency, paper size
  };
  keyboard.layout = "us";

  # The objects a host generated from the template (`objects/system/data/host-template/`) turns on, as `my.<name>.enable` names
  # (`dev.docker` is `my.dev.docker.enable`). The foundation (`system`, `core`, `shell`, `terminal`, `home-layout`) is always on.
  objects = [
    "networking"
    "niri"
    "session"
    "lockscreen"
    "thunar"
    "dev"
    "librewolf"
    "uiverify"
    "windowbox"
    "mdpreview"
  ];
}
