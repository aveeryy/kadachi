{
  inputs,
  kadachi-lib,
  lib,
  ...
}:
let
  inherit (lib)
    singleton
    ;

  inherit (kadachi-lib.constants)
    networks
    ;
in
{
  flake-file.inputs.albedo.url = "git+https://tangled.org/okami.mom/albedo";

  hosts.mizuki = {
    nixos = { config, ... }: {
      networking.firewall.interfaces.kadachi-wg.allowedTCPPorts = singleton 4317;
    };
    homeManager = { pkgs, ... }: {
      imports = singleton inputs.albedo.homeModules.default;

      programs.albedo.enable = true;

      services.albedo = {
        enable = true;
        web = {
          enable = true;
          port = 4317;
          allowedNetworks = singleton networks.kadachi-wg;
          noAuth = true;
        };
      };
    };
  };
}
