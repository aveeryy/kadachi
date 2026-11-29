{ __findFile, ... }:
{
  den.hosts.x86_64-linux.malfestio = {
    desktop = {
      displays."eDP-1" = {
        resolution = "800x1280";
        rotation = "270";
      };
      system = {
        hasBattery = true;
        hasWiFi = true;
      };
    };

    # TODO: add network interfaces, can't be arsed to charge the steam deck rn

    networking = {
      kadachi-wg = {
        addresses = [ "10.10.1.2/16" ];
        publicKey = "FZPqCskUJa5J5cbSmLBQPY+sVqnXsusdxJfX0YxkLGM=";
      };
    };

    users.avery = {
      services.syncthing.deviceId = "MALFEST-A6CAJV2-L442YCG-NWTXGDM-PZGKSUL-GLZ7QOG-BZ7INLQ-YMDE5AI";
    };
  };

  hosts.malfestio = {
    includes = [
      <megurine/is/steam-deck>
      <megurine/is/steam-deck/cachyos-kernel>

      <adachi/networking/kadachi-wg>
    ];

    nixos = {
      boot.loader = {
        systemd-boot.enable = true;
        efi.canTouchEfiVariables = true;
      };

      i18n = {
        defaultLocale = "es_ES.UTF-8";
        supportedLocales = [
          "C.UTF-8/UTF-8"
          "en_US.UTF-8/UTF-8"
          "es_ES.UTF-8/UTF-8"
        ];
      };

      # jovian.steam.desktopSession = "hyprland-uwsm";

      systemd.services.NetworkManager-wait-online.enable = false;

      time.timeZone = "Europe/Madrid";
    };
  };
}
