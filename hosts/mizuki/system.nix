{ __findFile, ... }:
{
  den.hosts.x86_64-linux.mizuki = {
    hostName = "AIR108";
    desktop = {
      displays."HDMI-A-2" = {
        resolution = "3840x2160";
        scaling = "1.5";
        primary = true;
      };
      lockSessionAtStart = true;
    };

    networking = {
      interfaces = {
        enp89s0 = {
          type = "wired";
          dhcp = "ipv4";
          requiredForOnline = true;
        };
        wlo1 = {
          type = "wireless";
          dhcp = "ipv4";
        };
      };

      kadachi-wg = {
        addresses = [ "10.10.1.3/16" ];
        publicKey = "MbVmCHiEXd81GmmKl6lpy559o3Peho/4I0IbbOH8qU0=";
      };
    };

    users.avery = {
      services.syncthing.deviceId = "MIZUKIA-ZIWIH7L-XSKH3BB-7ILYOPO-MERTM5M-7WFLBHO-5AHXBNW-KMCFGAH";
    };
  };

  hosts.mizuki = {
    description = "Work computer";

    includes = [
      <megurine/is/desktop>
      <megurine/has/bluetooth>
      <megurine/has/intel-cpu>
      <megurine/has/intel-cpu/kvm>
      <megurine/has/wifi>
      <megurine/requires/secure-boot>

      <adachi/hardware/i2c>
      <adachi/networking/kadachi-wg>
      <adachi/services/podman>
      <adachi/system/cachyos-kernel>
    ];

    nixos =
      { inputs', pkgs, ... }:
      {
        boot = {
          initrd.availableKernelModules = [
            "xhci_pci"
            "thunderbolt"
            "ahci"
            "nvme"
            "usbhid"
            "usb_storage"
            "sd_mod"
            "rtsx_pci_sdmmc"
          ];
          kernel.sysctl."vm.overcommit_memory" = 1;
          kernelPackages = inputs'.nix-cachyos-kernel.legacyPackages.linuxPackages-cachyos-bore-lto;
        };

        i18n = {
          defaultLocale = "es_ES.UTF-8";
          supportedLocales = [
            "C.UTF-8/UTF-8"
            "en_US.UTF-8/UTF-8"
            "es_ES.UTF-8/UTF-8"
          ];
        };

        powerManagement.cpuFreqGovernor = "performance";

        time.timeZone = "Europe/Madrid";

        virtualisation.podman.dockerSocket.enable = true;
      };
  };
}
