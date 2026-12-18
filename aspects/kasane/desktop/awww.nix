{ kadachi-lib, lib, ... }:
let
  inherit (kadachi-lib)
    getAsset
    getFastestRefreshRate
    ;

  inherit (lib)
    ceil
    singleton
    ;
in
{
  kasane.desktop._.awww =
    { host, user }:
    {
      homeManager =
        {
          config,
          lib,
          pkgs,
          self',
          ...
        }:
        let
          awww_jxl = (
            pkgs.awww.overrideAttrs {
              patches = singleton (getAsset "patches/awww-disable-decode-limits.patch");

              cargoBuildFlags = [ "--features=jxl" ];
            }
          );
        in
        {
          home = {
            activation.ensureWallpaper = lib.hm.dag.entryAfter [ "writeBoundary" ] /* bash */ ''
              run mkdir -p "${config.xdg.userDirs.pictures}/Fondos"
              run ln -sf ${getAsset "blossoms.jxl"} "${config.xdg.userDirs.pictures}/Fondos/blossoms.jxl"
            '';
            packages = [
              awww_jxl
              (self'.packages.wallpaperctl.override {
                awww = awww_jxl;
                refreshRate = ceil (getFastestRefreshRate host);
              })
            ];
          };
        };

      umbriel.settings = {
        general.autostart = [
          "awww-daemon"
          "wallpaperctl ensure"
        ];
        keybinds = {
          "lv5+W" = {
            action = "submap wallpaper";
            repeat = false;
          };
          "submap[wallpaper],H" = {
            action = "spawn wallpaperctl previous";
            repeat = false;
          };
          "submap[wallpaper],L" = {
            action = "spawn wallpaperctl next";
            repeat = false;
          };
          "submap[wallpaper],Escape" = {
            action = "submap reset";
            allow_when_locked = true;
            repeat = false;
          };
          "submap[wallpaper],lv5+W" = {
            action = "submap reset";
            allow_when_locked = true;
            repeat = false;
          };
        };
      };
    };
}
