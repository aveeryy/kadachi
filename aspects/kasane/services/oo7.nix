{ lib, ... }:
{
  kasane.services._.oo7 = {
    nixos =
      { pkgs, ... }:
      {
        services = {
          oo7.enable = true;
          dbus.packages = lib.singleton pkgs.gcr_3;
        };
      };
  };
}
