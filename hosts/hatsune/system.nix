{
  __findFile,
  kadachi-lib,
  lib,
  self,
  ...
}:
let
  inherit (lib)
    singleton
    ;

  inherit (kadachi-lib)
    constants
    ;
in
{
  den.hosts.x86_64-linux.hatsune = {
    networking = {
      interfaces = {
        enp1s0 = {
          type = "wired";
          dhcp = "ipv4";
          requiredForOnline = true;
        };
        enp4s0 = {
          type = "wired";
          dhcp = "ipv4";
        };
      };

      kadachi-wg = {
        addresses = singleton "10.10.0.2/16";
        publicKey = "Miku39aWwmP/6adsxkEggSdG+ZJFjkamk0gCdZVES30=";
        # TODO
        # isServerPeer = true;
        persistentKeepalive = 30;
      };
    };

    services = {
      internetDomain = "hatsune.rcia.dev";
      email = "infra-host-hatsune@rcia.dev";

      acme.aspect = <adachi/services/acme/desec>;

      fallbackUrl = "https://miku.hatsune.rcia.dev";

      database.default = "postgres";

      copyparty.domains = {
        internet = "hatsune.rcia.dev";
        kadachi-wg = "hatsune.wg.rcia.dev";
      };

      qui.allowedInternetAddresses = with constants.networks; [
        local
        kadachi-wg
      ];
    };

    users.avery = {
      services.syncthing.deviceId = "HATSUNE-UH3D44Q-XOKNNVQ-XC3GE6N-T5Y7ZAG-F2O356I-P5AV44W-RU4SOQS";
    };
  };

  hosts.hatsune =
    { host }:
    {
      description = "UGREEN NAS (DXP4800 Pro) system configuration";

      includes = [
        <megurine/has/intel-cpu>
        <megurine/has/intel-cpu/kvm>
        <megurine/is/server>
        <megurine/requires/secure-boot>

        <adachi/hardware/ugreen-led-controller>
        <adachi/networking/kadachi-wg>
        <adachi/services/copyparty>
        <adachi/services/ddns/desec>
        <adachi/services/immich>
        <adachi/services/jellyfin>
        <adachi/services/navidrome>
        <adachi/services/nginx>
        <adachi/services/qbittorrent>
        <adachi/services/postgresql>
      ];

      nixos =
        { config, ... }:

        let
          commonVolumeFlags = {
            # File system permissions
            chmod_f = "664";
            chmod_d = "775";
            gid = config.users.groups.disk-write.gid;
          };
        in
        {
          boot = {
            extraModprobeConfig = ''
              options it87 force_id=0x8613 ignore_resource_conflict=1
            '';
            extraModulePackages = with config.boot.kernelPackages; [ it87 ];
            initrd.availableKernelModules = [
              "xhci_pci"
              "nvme"
              "ahci"
              "usb_storage"
              "sd_mod"
            ];
            kernelModules = [ "it87" ];
          };

          services = {
            copyparty = {
              settings = {
              };
              volumes = {
                "/disk0" = {
                  path = "/mnt/disk0";
                  access = {
                    rwmda = [ "avery" ];
                  };
                  flags = commonVolumeFlags;
                };
                "/disk1" = {
                  path = "/mnt/disk1";
                  access = {
                    r = [ "avery" ];
                  };
                  flags = commonVolumeFlags;
                };
              };
            };

            immich.mediaLocation = "/mnt/disk0/pictures";

            navidrome.settings.MusicFolder = "/mnt/disk0/music";

            nginx.virtualHosts."miku.${host.services.internetDomain}" = {
              locations."= /" = {
                root = "${self}/assets";
                tryFiles = "/migu.webp =404";
              };
              forceSSL = true;
              useACMEHost = host.services.internetDomain;
            };

            qbittorrent.serverConfig.BitTorrent.Session.DefaultSavePath = "/mnt/disk0/torrents/";
          };

          users.users.qbittorrent.extraGroups = [
            "disk-write"
          ];
        };
    };
}
