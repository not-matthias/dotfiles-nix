# What the Boox Palma should have. Apply it with `palma push`.
{
  fetchzip,
  runCommand,
}: {
  # `palma push` opens the Android installer for the missing ones.
  apks = {};

  # F-Droid package ids to install by hand. `palma diff` lists the missing ones.
  apps = [
    "com.duckduckgo.mobile.android"
    "com.tailscale.ipn"
    "com.termux"
    "com.termux.boot"
    "com.termux.widget"
    "de.ph1b.audiobook"
    "org.koreader.launcher.fdroid"
  ];

  koreader = {
    # `palma push` deletes every other plugin in koreader/plugins/.
    plugins = {
      # The plugin reads its profiles from its own folder.
      anki = let
        src = fetchzip {
          url = "https://github.com/Ajatt-Tools/anki.koplugin/archive/55b07ed93d58f2c578c81a28c6fa782aec31d866.tar.gz";
          hash = "sha256-tH4h9d0dXhdRg0bGa4T7mItPVNfSabXk6SGh7GMoQIk=";
        };
      in
        runCommand "anki.koplugin" {} ''
          cp -r ${src} $out
          chmod u+w $out/profiles
          cat > $out/profiles/basic.lua <<'EOF'
          return {
              deckName = "Default",
              modelName = "Basic",
              word_field = "Front",
              def_field = "Back",
          }
          EOF
        '';
      bookends = fetchzip {
        url = "https://github.com/AndyHazz/bookends.koplugin/releases/download/v5.31.0/bookends.koplugin-v5.31.0.zip";
        hash = "sha256-ztXXE0IF4YMsaMDHz2xI9PRmQb+759pbUJNo4C4lt7g=";
      };
      # Brightness and warmth: KOReader has no light driver for the Palma 3.
      boox-frontlight-sync = fetchzip {
        url = "https://github.com/oauei/boox-frontlight-sync.koplugin/archive/58734157cef7c9244ef2420c5ecf0d2da08ff41b.tar.gz";
        hash = "sha256-cBvFpTUi/7QwVsOhvflSCBM1rDy/88F4CzH4VsQBNWc=";
      };
      miniflux = fetchzip {
        url = "https://github.com/AlgusDark/miniflux.koplugin/releases/download/v0.0.12/miniflux.koplugin.zip";
        hash = "sha256-CSny9GjsFZInkUshr1cycu4I6sB9xsDGh37izy4795o=";
      };
      readinginsights = fetchzip {
        url = "https://github.com/peterboda236/readinginsights.koplugin/releases/download/v9.3.2/readinginsights.koplugin.zip";
        hash = "sha256-Kiy+7NO0qn0KlORxyI1utPhCoayDaG0t7OffRIJnvjI=";
      };
      simpleui = fetchzip {
        url = "https://github.com/doctorhetfield-cmd/simpleui.koplugin/releases/download/3.2.0/simpleui.koplugin.zip";
        hash = "sha256-83pWf0JHQV1h2AcHeFgwhNHoV9yeCGoipBto8jcCJe8=";
      };
    };

    # Keys of settings.reader.lua, set again each time KOReader starts.
    # KOReader keeps the last value of a key that you remove here.
    settings = {
      home_dir = "/storage/emulated/0/Books";
      highlight_color = "yellow";
    };
  };
}
