{ inputs, lib, ... }:
let
  inherit (lib)
    singleton
    ;
in
{
  flake-file.inputs.albedo.url = "git+https://tangled.org/okami.mom/albedo";

  hosts.mizuki = {
    homeManager = { pkgs, ... }: {
      imports = singleton inputs.albedo.homeModules.default;

      programs.albedo.enable = true;
      services.albedo.enable = true;
    };
  };
}
