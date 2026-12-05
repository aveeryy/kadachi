{ lib, inputs, ... }:
let
  inherit (lib)
    mkForce
    mkOverride
    singleton
    ;

in
{

  adachi.gaming._.eac-linux = {
    nixos =
      {
        config,
        inputs',
        pkgs,
        ...
      }:
      {
        boot = {
          lanzaboote.enable = mkForce false;
          loader.systemd-boot.enable = mkOverride 1 true;
        };

        systemd.package = mkForce inputs'.nix-cachyos-kernel.legacyPackages.systemd-with-signed-bootloader;

        specialisation.eac.configuration = {
          imports = with inputs.nix-cachyos-kernel.nixosModules; [
            cachyos-eac
            epic-eac
          ];

          boot.kernelPackages = mkForce inputs.nix-cachyos-kernel.legacyPackages.x86_64-linux.linuxPackages-cachyos-eac;

          environment.systemPackages = singleton pkgs.epic-games-launcher;

          nixpkgs.overlays = singleton inputs.nix-cachyos-kernel.overlays.pinned;

          cachyos-eac.enable = true;

          services.epic-eac.enable = true;
        };
      };
  };
}
