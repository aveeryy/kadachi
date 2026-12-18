{ inputs, lib, ... }:
let
  inherit (lib)
    filterAttrs
    optional
    singleton
    ;
in
{
  flake-file.inputs.noctalia-plugins = {
    url = "github:noctalia-dev/official-plugins";
    flake = false;
  };

  kasane.desktop.noctalia =
    { host, user }:
    let
      hasWirelessInterface =
        (filterAttrs (_: network: network.type == "wireless") host.networking.interfaces) != { };
    in
    {
      nixos = {
        programs.noctalia.enable = true;
      };

      homeManager =
        {
          config,
          osConfig,
          pkgs,
          ...
        }:
        {
          programs.noctalia = {
            enable = true;
            settings = {
              audio = {
                enable_overdrive = true;
                enable_sounds = false;
              };

              bar.default = {
                enabled = true;
                background_opacity = osConfig.stylix.opacity.terminal;
                position = "left";
                start = [
                  "launcher"
                  "workspaces"
                ];
                center = [ ];
                end =
                  singleton "tray"
                  ++ (optional hasWirelessInterface "network")
                  ++ (optional osConfig.hardware.bluetooth.enable "bluetooth")
                  ++ [
                    "volume"
                    "clock"
                  ];
              };

              brightness.enable_ddcutil = true;

              control_center = {
                hidden_tabs =
                  singleton "weather"
                  ++ (optional (!hasWirelessInterface) "network")
                  ++ (optional (!osConfig.hardware.bluetooth.enable) "bluetooth");

                shortcuts = [ ];

                calendar.show_events_card = false;
              };

              notification.layer = "overlay";

              plugins = {
                enabled = singleton "noctalia/kaomoji";
                source = singleton {
                  name = "official";
                  kind = "path";
                  location = "${inputs.noctalia-plugins}";
                  enabled = true;
                };
              };

              osd = {
                enabled = true;
                background_opacity = osConfig.stylix.opacity.terminal;
                position = "bottom_center";

                kinds = {
                  keyboard_backlight = false;
                  keyboard_layout = false;
                  lock_keys = false;
                  media = false;
                  privacy = false;
                };
              };

              shell = {
                avatar_path = "${config.home.homeDirectory}/.face";
                card_borders = false;
                polkit_agent = true;
                popup_borders = false;
                popup_shadows = false;
                setup_wizard_enabled = false;
                settings_window_translucent = true;

                launcher = {
                  categories = false;
                  compact = true;
                  default_view = "all";
                  layout = "simple";
                  show_app_origin_indicator = false;
                  show_navigation_labels = false;
                };

                panel = {
                  borders = false;
                  launcher_placement = "attached";
                  open_near_click_control_center = true;
                  open_near_click_launcher = true;
                  shadow = false;
                  transparency_mode = "glass";
                };

                screenshot = {
                  append_mode_suffix = false;
                  directory = "${config.xdg.userDirs.pictures}/Capturas";
                  filename_pattern = "Captura_%Y%m%d_%H%M%S";
                  format = "jxl";
                };

                session = {
                  grid = true;
                  grid_columns = 2;

                  actions = [
                    {
                      action = "shutdown";
                      countdown_seconds = 10.0;
                      enabled = true;
                      shortcut = "1";
                      variant = "destructive";
                    }
                    {
                      action = "reboot";
                      countdown_seconds = 10.0;
                      enabled = true;
                      shortcut = "2";
                      variant = "default";
                    }
                    {
                      action = "lock";
                      countdown_seconds = 0.0;
                      enabled = true;
                      shortcut = "3";
                      variant = "default";
                    }
                    {
                      action = "lock_and_suspend";
                      countdown_seconds = 3.0;
                      enabled = true;
                      shortcut = "4";
                      variant = "default";
                    }
                  ];
                };

                shadow.alpha = 0.0;
              };

              wallpaper.enabled = false;

              widget = {
                bluetooth.scale = 1.15;
                clock = {
                  font_family = osConfig.stylix.fonts.monospace.name;
                  font_scale = 1.05;
                  font_weight = 700;
                  format = "{:%H:%M:%S}";
                };
                launcher = {
                  custom_image = "${pkgs.nixos-icons}/share/icons/hicolor/scalable/apps/nix-snowflake-white.svg";
                  custom_image_colorize = true;
                  icon_color = "primary";
                  scale = 1.55;
                };
                network = {
                  scale = 1.1;
                  show_label = false;
                };
                tray.drawer = true;
                volume.show_label = false;
                workspaces = {
                  empty_color = "tertiary";
                  occupied_color = "tertiary";
                  scroll_repeat = "steps";
                  show_labels = false;
                };
                tray.scale = 1.05;
                volume.scale = 1.05;
              };
            };
          };
        };

      umbriel.settings = {
        general.autostart = singleton "noctalia";
        keybinds = {
          "Mod+Space" = {
            action = "spawn noctalia msg panel-toggle launcher";
            repeat = false;
          };
          "Mod+Period" = {
            action = "spawn noctalia msg panel-toggle launcher /emo";
            repeat = false;
          };
          "Mod+Comma" = {
            action = "spawn noctalia msg panel-toggle launcher /kao";
            repeat = false;
          };
          "Ctrl+Alt+Delete" = {
            action = "spawn noctalia msg panel-toggle session";
            repeat = false;
          };
          "XF86MonBrightnessDown" = "spawn noctalia msg brightness-down";
          "XF86MonBrightnessUp" = "spawn noctalia msg brightness-up";
          "Print" = {
            action = "spawn noctalia msg screenshot-fullscreen";
            repeat = false;
          };
          "Shift+Print" = {
            action = "spawn noctalia msg screenshot-region";
            repeat = false;
          };
          "Mod+S" = {
            action = "spawn noctalia msg screenshot-fullscreen";
            repeat = false;
          };
          "Mod+Shift+S" = {
            action = "spawn noctalia msg screenshot-region";
            repeat = false;
          };
        };

        layer_rule = singleton {
          match.namespace = "^noctalia-(bar-.+|(attached-)?panel|osd)$";

          blur = true;
          blur_ignore_alpha = 0.01;
        };
      };
    };
}
