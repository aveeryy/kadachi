{ __findFile, lib, ... }:
{
  hosts.hatsune.users.avery =
    { host, user }:
    {

      includes = [
        <kasane/base-user>
        <kasane/programs/obsidian>
        <kasane/services/syncthing>
      ];

      nixos = {
        users.users.${user.userName}.extraGroups = [ "disk-write" ];
      };

      homeManager = {
        programs.obsidian.enable = lib.mkForce false;
      };
    };
}
