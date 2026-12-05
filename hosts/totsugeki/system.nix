{ __findFile, ... }:
{
  den.hosts.x86_64-linux.totsugeki = {
    desktop = {
      displays."DP-1" = {
        resolution = "2560x1440";
        refreshRate = 164.802;
        primary = true;
      };
      lockSessionAtStart = true;
    };

    networking = {
      interfaces.enp5s0 = {
        type = "wired";
        dhcp = "ipv4";
        requiredForOnline = true;
      };

      kadachi-wg = {
        addresses = [ "10.10.1.1/16" ];
        publicKey = "7tijdqEKHVTDcbpSwEYzHidUzXUcH7sTJfleozNnaUU=";
      };
    };

    services = {
      backups = {
        identifyingIcon = "dolphin";
        repositories = jobName: [
          {
            path = "ssh://u541128@u541128.your-storagebox.de:23//home/borgmatic/${jobName}/";
            label = "${jobName}@hetzner-de";
          }
        ];
      };
    };

    users.avery = {
      services.syncthing.deviceId = "TOTSGKI-N6AE3XN-DEWTWM7-KI2375D-KVMX7MJ-USK4FDY-27WUAKO-P5CGHAT";
    };
  };

  hosts.totsugeki = {
    description = "Main computer";

    includes = [
      <megurine/is/desktop>
      <megurine/has/amd-cpu>
      <megurine/has/amd-cpu/kvm>
      <megurine/requires/secure-boot>

      <adachi/hardware/i2c>
      <adachi/gaming/eac-linux>
      <adachi/networking/kadachi-wg>
      <adachi/services/backups>
      <adachi/services/podman>
      <adachi/system/cachyos-kernel>

    ];

    nixos =
      {
        pkgs,
        lib,
        config,
        inputs',
        ...
      }:
      {
        boot = {
          initrd.availableKernelModules = [
            "nvme"
            "xhci_pci"
            "ahci"
            "usbhid"
            "usb_storage"
            "sd_mod"
          ];
          kernelPackages = inputs'.nix-cachyos-kernel.legacyPackages.linuxPackages-cachyos-bore-lto;
        };

        i18n = {
          defaultLocale = "es_ES.UTF-8";
          supportedLocales = [
            "C.UTF-8/UTF-8"
            "en_US.UTF-8/UTF-8"
            "es_ES.UTF-8/UTF-8"
            "ja_JP.UTF-8/UTF-8" # Monster Hunter Frontier Z Zenith
          ];
        };

        networking = {
          firewall = {
            allowedTCPPorts = [
              42595
              25210 # qBitTorrent WebUI
            ];
            allowedUDPPorts = [ 34197 ];
          };
        };

        services.pipewire.wireplumber.extraConfig."no-node-suspension"."monitor.alsa.rules" = [
          {
            matches = [
              { "node.name" = "~alsa_output.*"; }
            ];
            actions.update-props."session.suspend-timeout-seconds" = 0;
          }
        ];

        time.timeZone = "Europe/Madrid";
      };
  };
}
