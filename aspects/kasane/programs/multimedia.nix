{

  __findFile,
  lib,
  ...
}:
{
  kasane.programs._.multimedia = {
    includes = [
      (<kasane/desktop/default-applications/audio> [
        "mpv.desktop"
        "mediainfo-gui.desktop"
      ])
      (<kasane/desktop/default-applications/image> [
        "nsxiv.desktop"
        "gimp.desktop"
      ])
      (<kasane/desktop/default-applications/video> [
        "mpv.desktop"
        "mediainfo-gui.desktop"
      ])
    ];
    homeManager =
      { pkgs, ... }:
      {
        home.packages = with pkgs; [
          # All formats
          ffmpeg-full
          mediainfo-gui
          # Media player and controls
          feishin
          playerctl
          # Audio tools
          sound-juicer
          picard
          # Audio and video tools
          handbrake
          mkvtoolnix
          # Image tools
          nsxiv
          gimp
          inkscape
        ];
        xdg.mimeApps.defaultApplications."image/svg" = lib.mkBefore [ "inkscape.desktop" ];
        dconf.settings."org/gnome/sound-juicer" = {
          # TODO: set output path
          audio-profile = "audio/x-flac";
          file-pattern = "%dn - %tt";
          path-pattern = "%aa/%at";
          strip-special = false;
        };
        programs.mpv = {
          enable = true;
          config = {
            screenshot-format = "png";
            # Disable HDR by default
            target-colorspace-hint = "no";
          };
          scripts = with pkgs.mpvScripts; [ mpris ];
        };
      };

    umbriel.settings.keybinds = {
      "XF86AudioPlay" = {
        action = "spawn playerctl play-pause";
        allow_when_locked = true;
        repeat = false;
      };
      "XF86AudioPause" = {
        action = "spawn playerctl play-pause";
        allow_when_locked = true;
        repeat = false;
      };
      "XF86AudioPrev" = {
        action = "spawn playerctl previous";
        allow_when_locked = true;
        repeat = false;
      };
      "XF86AudioNext" = {
        action = "spawn playerctl next";
        allow_when_locked = true;
        repeat = false;
      };
      "lv5+M" = {
        action = "submap music";
        allow_when_locked = true;
        repeat = false;
      };
      "submap[music],P" = {
        action = "spawn playerctl play-pause";
        allow_when_locked = true;
        repeat = false;
      };
      "submap[music],H" = {
        action = "spawn playerctl previous";
        allow_when_locked = true;
        repeat = false;
      };
      "submap[music],L" = {
        action = "spawn playerctl next";
        allow_when_locked = true;
        repeat = false;
      };
      "submap[music],Escape" = {
        action = "submap reset";
        allow_when_locked = true;
        repeat = false;
      };
      "submap[music],lv5+M" = {
        action = "submap reset";
        allow_when_locked = true;
        repeat = false;
      };
    };
  };
}
