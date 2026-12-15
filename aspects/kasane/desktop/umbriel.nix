{
  inputs,
  kadachi-lib,
  lib,
  den,
  ...
}:
let
  inherit (kadachi-lib) getAsset;

  inherit (lib)
    mapAttrs'
    nameValuePair
    singleton
    ;

  patchedUmbriel =
    pkgs:
    inputs.umbriel.packages.${pkgs.stdenv.hostPlatform.system}.default.overrideAttrs {
      patches = singleton (getAsset "patches/umbriel-lv5-modifier.patch");
    };

  displaysToOutputs =
    displays:
    mapAttrs' (
      id: display:
      nameValuePair (display.name) ({
        mode = "${display.resolution}@${toString display.refreshRate}";
        scale = builtins.fromJSON display.scaling;
        focus_at_startup = display.primary;
        workspaces = 10;
      })
    ) displays;
in
{
  flake-file.inputs.umbriel.url = "github:noctalia-dev/umbriel";

  den = {
    classes.umbriel = { };

    policies.umbriel-to-home-manager =
      _:
      singleton (
        den.lib.policy.route {
          fromClass = "umbriel";
          intoClass = "homeManager";
          path = [
            "programs"
            "umbriel"
          ];
          guard = { options, ... }: options ? programs.umbriel;
        }
      );

    schema.user.includes = singleton den.policies.umbriel-to-home-manager;
  };

  kasane.desktop._.umbriel = { host, ... }: {
    nixos = { pkgs, ... }: {
      imports = singleton inputs.umbriel.nixosModules.default;

      programs.umbriel = {
        enable = true;
        package = patchedUmbriel pkgs;
      };
    };

    homeManager = { pkgs, ... }: {
      imports = singleton inputs.umbriel.homeModules.default;

      programs.umbriel = {
        enable = true;
        package = patchedUmbriel pkgs;
        settings = {
          input = {
            focus.follows_mouse = "always";
            keyboard = {
              layout = "es";
              variant = "dvorak";
              options = "lv5:caps_switch";
            };

            mouse.sensitivity = -0.8;

            touchpad.natural_scroll = true;
          };

          general.show_cheatsheet = false;

          keybinds = {
            # Window management
            "Mod+W" = "window-close";
            "Mod+K" = "window-focus-up";
            "Mod+J" = "window-focus-down";
            "Mod+H" = "window-focus-left";
            "Mod+L" = "window-focus-right";
            # Switch workspaces
            "Mod+1" = "workspace-switch --index 1";
            "Mod+2" = "workspace-switch --index 2";
            "Mod+3" = "workspace-switch --index 3";
            "Mod+4" = "workspace-switch --index 4";
            "Mod+5" = "workspace-switch --index 5";
            "Mod+6" = "workspace-switch --index 6";
            "Mod+7" = "workspace-switch --index 7";
            "Mod+8" = "workspace-switch --index 8";
            "Mod+9" = "workspace-switch --index 9";
            "Mod+0" = "workspace-switch --index 10";
            # Move window to workspace
            "Mod+Shift+1" = "window-move-to-workspace --index 1";
            "Mod+Shift+2" = "window-move-to-workspace --index 2";
            "Mod+Shift+3" = "window-move-to-workspace --index 3";
            "Mod+Shift+4" = "window-move-to-workspace --index 4";
            "Mod+Shift+5" = "window-move-to-workspace --index 5";
            "Mod+Shift+6" = "window-move-to-workspace --index 6";
            "Mod+Shift+7" = "window-move-to-workspace --index 7";
            "Mod+Shift+8" = "window-move-to-workspace --index 8";
            "Mod+Shift+9" = "window-move-to-workspace --index 9";
            "Mod+Shift+0" = "window-move-to-workspace --index 10";
            # Audio
            "XF86AudioLowerVolume" = {
              action = "spawn wpctl set-mute @DEFAULT_AUDIO_SINK@ 0; wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-";
              allow_when_locked = true;
            };
            "Shift+XF86AudioLowerVolume" = {
              action = "spawn wpctl set-mute @DEFAULT_AUDIO_SOURCE@ 0; wpctl set-volume @DEFAULT_AUDIO_SOURCE@ 5%-";
              allow_when_locked = true;
            };
            "XF86AudioRaiseVolume" = {
              action = "spawn wpctl set-mute @DEFAULT_AUDIO_SINK@ 0; wpctl set-volume -l 1.5 @DEFAULT_AUDIO_SINK@ 5%+";
              allow_when_locked = true;
            };
            "Shift+XF86AudioRaiseVolume" = {
              action = "spawn wpctl set-mute @DEFAULT_AUDIO_SOURCE@ 0; wpctl set-volume -l 1.5 @DEFAULT_AUDIO_SOURCE@ 5%+";
              allow_when_locked = true;
            };
            "XF86AudioMute" = {
              action = "spawn wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle";
              allow_when_locked = true;
              repeat = false;
            };
            "Shift+XF86AudioMute" = {
              action = "spawn wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle";
              allow_when_locked = true;
              repeat = false;
            };
          };

          layout.mode = "dwindle";

          output = displaysToOutputs host.desktop.displays;
        };
      };
    };
  };
}
