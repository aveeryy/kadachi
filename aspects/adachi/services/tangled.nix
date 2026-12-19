{
  inputs,
  kadachi-lib,
  lib,
  ...
}:
let
  inherit (lib)
    mkDefault
    singleton
    unique
    ;

  inherit (kadachi-lib)
    filterNestedPaths
    recursiveMerge
    ;

  inherit (kadachi-lib.backups) createBackupConfiguration;

  inherit (kadachi-lib.http)
    mkHttpServiceOptions
    mkNginxConfiguration
    ;

  inherit (kadachi-lib.constants)
    atproto
    ;

in
{
  flake-file.inputs.tangled.url = "git+https://tangled.org/did:plc:j5hmlfdrwkvtxm7cjmu7j2is";

  den.schema.host =
    { host, ... }@ctx:
    recursiveMerge [
      (mkHttpServiceOptions {
        name = "tangled-knot";
        subdomain = "knot";
      } ctx)
      (mkHttpServiceOptions {
        name = "tangled-spindle";
        subdomain = "spindle";
      } ctx)
    ];

  adachi.services._.tangled = {
    provides = {

      knot = { host }: {
        nixos =
          { config, ... }:
          let
            cfg = config.services.tangled.knot-rs;

            backupPaths = unique [
              cfg.stateDir
              cfg.settings.repo.scan_path
              cfg.settings.lfs.store_path
              cfg.settings.secrets.sealed_key_file
              cfg.settings.server.ssh_host_key_file
            ];
          in
          {
            imports = [
              inputs.tangled.nixosModules.knot-rs

              (createBackupConfiguration "tangled-knot" host {
                source_directories = filterNestedPaths backupPaths;
                keep_daily = 7;
                keep_weekly = 4;
              })
            ];

            networking.firewall.allowedTCPPorts = singleton 1337;

            services = {
              tangled.knot-rs = {
                enable = true;
                environmentFile = config.sops.templates."tangled_knot.env".path;
                openFirewall = false;
                settings = {
                  server = {
                    hostname = host.services.tangled-knot.domains.internet;
                    admins = mkDefault (singleton atproto.did);
                    ssh_listen_addr = "0.0.0.0:1337";
                  };

                  atproto = {
                    inherit (atproto) plc_directory;
                  };

                  acl.legacy_admin_secret_env = "KNOT_ADMIN_SECRET";

                  contact.email = host.services.email;

                  git.object_format = "sha1";

                  xrpc = {
                    trustedProxyHeader = "x-forwarded-for";
                    trustedProxies = [
                      "127.0.0.1"
                      "::1"
                    ];
                  };
                };
              };

              nginx = mkNginxConfiguration host host.services.tangled-knot {
                locations."/" = {
                  proxyPass = "http://${config.services.tangled.knot-rs.settings.server.listen_addr}";
                  proxyWebsockets = true;
                };
              };
            };

            sops = {
              secrets = {
                "tangled/knot/master_key" = { };
                "tangled/knot/admin_secret" = { };
              };
              templates."tangled_knot.env" = {
                content = ''
                  KNOT_MASTER_KEY=${config.sops.placeholder."tangled/knot/master_key"}
                  KNOT_ADMIN_SECRET=${config.sops.placeholder."tangled/knot/admin_secret"}
                '';
                owner = config.services.tangled.knot-rs.user;
              };
            };
          };

        monitoredServices = singleton ({
          name = "Tangled Knot";
          config = host.services.tangled-knot;
        });
      };

      spindle = { host }: {
        nixos = { config, inputs', ... }: {
          imports = singleton inputs.tangled.nixosModules.spindle;

          services = {
            tangled.spindle = {
              enable = true;
              server = {
                hostname = host.services.tangled-spindle.domains.internet;
                owner = atproto.did;
                listenAddr = "127.0.0.1:6555";
              };
              keyPath = config.sops.secrets."tangled/spindle/key".path;
              contact.email = host.services.email;
            };

            nginx = mkNginxConfiguration host host.services.tangled-spindle {
              locations."/" = {
                proxyPass = "http://${config.services.tangled.spindle.server.listenAddr}";
                proxyWebsockets = true;
                extraConfig = ''
                  proxy_buffering off;
                  proxy_read_timeout 1h;
                '';
              };
            };
          };

          sops.secrets."tangled/spindle/key" = {
            sopsFile = "${inputs.secrets}/${host.name}/tangled/spindle-key.pem";
            format = "binary";
          };

          systemd.tmpfiles.rules = [
            "L+ /var/lib/spindle/images/nixos - - - - ${inputs'.tangled.packages.spindle-nixos-image}"
          ];
        };

        monitoredServices = singleton ({
          name = "Tangled Spindle";
          config = host.services.tangled-spindle;
        });
      };
    };
  };
}
