{
  inputs,
  kadachi-lib,
  lib,
  ...
}:
let
  inherit (kadachi-lib)
    getAsset
    ;

  inherit (lib)
    getExe
    mapAttrsToList
    singleton
    ;

  repositoryType =
    with lib.types;
    submodule {
      options = {
        path = lib.mkOption {
          type = str;
          description = "Path to the repository";
        };
        label = lib.mkOption {
          type = str;
          description = "Repository label";
        };
      };
    };
in
{
  den.schema.host =
    { host, ... }:
    {
      options.services.backups = with lib.types; {
        identifyingIcon = lib.mkOption {
          type = str;
          default = "";
          example = "cat";
        };
        repositories = lib.mkOption {
          type = functionTo (listOf repositoryType);
          default = name: [ ];
          example = name: [
            {
              path = "ssh://user@example.com/backups/${name}";
              label = "backupserver";
            }
            {
              path = "/mnt/backups/${name}";
              label = "local";
            }
          ];
        };
      };
    };
  adachi.services._.backups =
    { host }:
    {
      nixos =
        { config, pkgs, ... }:
        {
          nixpkgs.overlays = [
            (final: prev: {
              borgmatic = prev.borgmatic.overrideAttrs {
                patches = singleton (getAsset "patches/borgmatic-no-notification-on-soft-failure.patch");
              };
            })
          ];

          services.borgmatic.enable = true;

          sops = {
            secrets = {
              "backups/ssh_private_key".owner = "root";
              "backups/ntfy_token" = {
                owner = "root";
                sopsFile = "${inputs.secrets}/common.yaml";
              };
            };
            templates."backups_ssh_private_key" = {
              content = ''
                ${config.sops.placeholder."backups/ssh_private_key"}
              '';
              owner = "root";
            };
          };
          systemd = {
            timers.borgmatic.timerConfig.RandomizedDelaySec = "0";

            services = {
              borgmatic = {
                wants = [ "borgmatic-repo-create.service" ];
                after = [ "borgmatic-repo-create.service" ];
              };

              borgmatic-repo-create = {
                description = "Create missing borgmatic repositories";
                wants = [ "network-online.target" ];
                after = [ "network-online.target" ];
                restartTriggers = mapAttrsToList (
                  name: _: config.environment.etc."borgmatic.d/${name}.yaml".source
                ) config.services.borgmatic.configurations;
                serviceConfig = {
                  Type = "oneshot";
                  RemainAfterExit = true;
                  ExecStart = "${getExe pkgs.borgmatic} repo-create --encryption repokey-blake2 --verbosity 1";

                  CapabilityBoundingSet = "CAP_DAC_READ_SEARCH CAP_FOWNER CAP_NET_RAW";
                  LockPersonality = true;
                  NoNewPrivileges = true;
                  PrivateDevices = true;
                  PrivateTmp = true;
                  ProtectClock = true;
                  ProtectControlGroups = true;
                  ProtectHostname = true;
                  ProtectKernelLogs = true;
                  ProtectKernelModules = true;
                  ProtectKernelTunables = true;
                  ProtectSystem = "full";
                  RestrictAddressFamilies = "AF_UNIX AF_INET AF_INET6 AF_NETLINK";
                  RestrictNamespaces = true;
                  RestrictRealtime = true;
                  RestrictSUIDSGID = true;
                  SystemCallArchitectures = "native";
                  SystemCallErrorNumber = "EPERM";
                  SystemCallFilter = "@system-service";
                };
              };
            };
          };
        };
    };
}
