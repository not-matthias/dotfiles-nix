# What the Boox Palma should have. Apply it with the `palma` command.
{fetchzip}: {
  # F-Droid package ids.
  apps = [
    "com.duckduckgo.mobile.android"
    "com.tailscale.ipn"
    "com.termux"
    "com.termux.boot"
    "org.koreader.launcher.fdroid"
  ];

  termux.packages = [
    "openssh"
    "rsync"
  ];

  koreader = {
    # `palma push` deletes every other plugin in koreader/plugins/.
    plugins.bookends = fetchzip {
      url = "https://github.com/AndyHazz/bookends.koplugin/releases/download/v5.31.0/bookends.koplugin-v5.31.0.zip";
      hash = "sha256-ztXXE0IF4YMsaMDHz2xI9PRmQb+759pbUJNo4C4lt7g=";
    };

    # Keys of settings.reader.lua, set again each time KOReader starts.
    # KOReader keeps the last value of a key that you remove here.
    settings.home_dir = "/storage/emulated/0/Books";
  };
}
