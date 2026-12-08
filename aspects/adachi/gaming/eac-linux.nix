{ lib, inputs, ... }:
let
  inherit (lib)
    mkForce
    singleton
    ;

in
{

  megurine.requires._.cachyos-eac-boot = {
    description = "Easy Anti-Cheat support using CachyOS's signed bootloader and kernel";

    nixos =
      {
        config,
        inputs',
        pkgs,
        ...
      }:
      {

        boot.loader.systemd-boot.enable = mkForce true;

        systemd.package = mkForce inputs'.nix-cachyos-kernel.legacyPackages.systemd-with-signed-bootloader;

        specialisation.eac.configuration = {
          imports = with inputs.nix-cachyos-kernel.nixosModules; [
            cachyos-eac
            epic-eac
          ];

          boot.kernelPackages = mkForce inputs'.nix-cachyos-kernel.legacyPackages.x86_64-linux.linuxPackages-cachyos-eac;

          nixpkgs.overlays = singleton inputs.nix-cachyos-kernel.overlays.pinned;

          cachyos-eac.enable = true;

          services.epic-eac.enable = true;
        };
      };
  };
}
