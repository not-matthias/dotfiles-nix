# Framework 13 speaker DSP. Not in ./default.nix: only hosts that import the
# nixos-hardware laptop13 module have the audioEnhancement option.
{
  config,
  lib,
  ...
}: let
  rawSink = config.hardware.framework.laptop13.audioEnhancement.rawDeviceName;
  card = "alsa_card." + lib.removeSuffix ".analog-stereo" (lib.removePrefix "alsa_output." rawSink);
in {
  hardware.framework.laptop13.audioEnhancement.enable = true;

  # audioEnhancement plays through three volume stages, but only its "Framework
  # Speakers" sink is visible. WirePlumber also saves and restores a volume for the
  # other two, so a low value there makes the speakers quiet with no way to see it.
  services.pipewire.wireplumber = {
    extraConfig."20-framework-speakers" = {
      # The DSP sink has the same priority.session (1009) as the raw sink it hides.
      # WirePlumber breaks that tie in favour of the raw sink, which clients cannot
      # see, so no default output is available. Rank the raw sink lower.
      "monitor.alsa.rules" = [
        {
          matches = [{"node.name" = rawSink;}];
          actions."update-props"."priority.session" = 1000;
        }
      ];

      # Hidden stage 1: the DSP's output stream. Always start it at 100%.
      "stream.rules" = [
        {
          matches = [
            {
              "node.name" = "audio_effect.laptop-convolver";
              "media.class" = "Stream/Output/Audio";
            }
          ];
          actions."update-props"."state.restore-props" = false;
        }
      ];

      # Hidden stage 2: the raw speaker route.
      "wireplumber.components" = [
        {
          name = "framework-speakers/pin-speaker-route.lua";
          type = "script/lua";
          provides = "custom.framework-speakers.pin-route";
        }
      ];
      "wireplumber.profiles".main."custom.framework-speakers.pin-route" = "required";
    };

    # Headphones share this card but keep their saved volume: 100% could be too loud.
    extraScripts."framework-speakers/pin-speaker-route.lua" = ''
      devinfo = require ("device-info-cache")

      SimpleEventHook {
        name = "device/pin-framework-speaker-route",
        after = "device/apply-route-props",
        before = "device/apply-routes",
        interests = {
          EventInterest {
            Constraint { "event.type", "=", "select-routes" },
            Constraint { "device.name", "=", "${card}" },
          },
        },
        execute = function (event)
          local dev_info = devinfo:get_device_info (event:get_subject ())
          local routes = {}

          for device_id, json in pairs (event:get_data ("selected-routes") or {}) do
            local route = Json.Raw (json):parse ()
            local info = devinfo.find_route_info (dev_info, route, false)

            if info and info.name == "analog-output-speaker" then
              json = Json.Object {
                index = route.index,
                props = Json.Object {
                  mute = false,
                  channelVolumes = Json.Array { 1.0, 1.0 },
                },
              }:to_string ()
            end
            routes [device_id] = json
          end

          event:set_data ("selected-routes", routes)
        end
      }:register ()
    '';
  };
}
