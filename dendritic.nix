{
  inputs,
  lib,
  den,
  self,
  ...
}:
let
  kadachi-lib = import ./lib { inherit lib self; };
in
{
  flake-file.inputs = {
    nixpkgs.url = lib.mkForce "github:nixos/nixpkgs/nixos-unstable";
    nixpkgs-master.url = lib.mkForce "github:nixos/nixpkgs/master";
    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    den.url = lib.mkForce "github:denful/den";
  };

  imports = [
    (inputs.flake-file.flakeModules.dendritic)
    (inputs.den.flakeModules.dendritic)
    (inputs.home-manager.flakeModules.home-manager)

    # Namespaces
    (inputs.den.namespace "adachi" false)
    (inputs.den.namespace "kasane" false)
    (inputs.den.namespace "megurine" false)
    (inputs.den.namespace "hosts" false)
  ];

  flake-file.outputs = /* nix */ ''
    inputs:
    inputs.flake-parts.lib.mkFlake { inherit inputs; } (
      inputs.import-tree.matchNot ".*/lib/.*|.*/flake.nix" ./.
    )
  '';

  flake.kadachi.hosts.x86_64-linux = lib.mapAttrs (
    _: host: self.nixosConfigurations.${host.name}.config.system.build.toplevel
  ) den.hosts.x86_64-linux;

  _module.args.__findFile = den.lib.__findFile;

  flake.lib = kadachi-lib;
  _module.args.kadachi-lib = kadachi-lib;

  systems = [ "x86_64-linux" ];
}
