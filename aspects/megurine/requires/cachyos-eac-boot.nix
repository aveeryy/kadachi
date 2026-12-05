{ lib, inputs, ... }:
let
  inherit (lib)
    defaultTo
    escapeShellArg
    getExe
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
      let
        inherit (config.boot) loader;
        inherit (loader.efi) efiSysMountPoint;

        bootMountPoint = defaultTo efiSysMountPoint loader.systemd-boot.xbootldrMountPoint;

        signKernelImages = pkgs.writeShellApplication {
          name = "sign-kernel-images";
          runtimeInputs = with pkgs; [
            sbctl
            sbsigntool
          ];
          text = ''
            kernel_images_directory="$1"

            for kernel_image in "$kernel_images_directory"/*-${config.system.boot.loader.kernelFile}.efi; do
              signatures="$(sbverify --list "$kernel_image")"

              if [[ $signatures != *"signature 1"* ]]; then
                sbctl sign "$kernel_image"
              fi
            done
          '';
        };

        exportEnrollmentKeys = pkgs.writeShellApplication {
          name = "export-enrollment-keys";
          runtimeInputs = with pkgs; [
            coreutils
            sbctl
          ];
          text = ''
            enrollment_directory="$1"

            if [[ -e $enrollment_directory/PK.auth && -e $enrollment_directory/KEK.auth && -e $enrollment_directory/db.auth ]]; then
              exit 0
            fi

            install -D --mode=0644 --target-directory=/var/lib/sbctl/keys/custom/db \
              ${inputs'.nix-cachyos-kernel.legacyPackages.cachyos-eac-signing-key}/cachyos-eac-ca.der

            export_directory="$(mktemp --directory)"
            trap 'rm --recursive "$export_directory"' EXIT

            cd "$export_directory"
            sbctl enroll-keys --export auth --microsoft --custom
            install -D --target-directory="$enrollment_directory" PK.auth KEK.auth db.auth
          '';
        };
      in
      {

        boot.loader.systemd-boot = {
          enable = mkForce true;

          extraInstallCommands = ''
            ${getExe pkgs.sbctl} --quiet create-keys
            ${getExe signKernelImages} ${escapeShellArg "${bootMountPoint}/EFI/nixos"}
            ${getExe exportEnrollmentKeys} ${escapeShellArg "${efiSysMountPoint}/loader/keys/auto"}

            echo "secure-boot-enroll force" >> ${escapeShellArg "${efiSysMountPoint}/loader/loader.conf"}
          '';
        };

        systemd.package = mkForce inputs'.nix-cachyos-kernel.legacyPackages.systemd-with-signed-bootloader;

        specialisation.eac.configuration = {
          imports = with inputs.nix-cachyos-kernel.nixosModules; [
            cachyos-eac
            epic-eac
          ];

          boot.kernelPackages = mkForce inputs'.nix-cachyos-kernel.legacyPackages.linuxPackages-cachyos-eac;

          nixpkgs.overlays = singleton inputs.nix-cachyos-kernel.overlays.pinned;

          cachyos-eac.enable = true;

          services.epic-eac.enable = true;
        };
      };
  };
}
