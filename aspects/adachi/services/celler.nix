{
  inputs,
  kadachi-lib,
  lib,
  ...
}:
let
  inherit (lib)
    attrValues
    filter
    mkDefault
    mkForce
    mkOption
    optional
    optionalAttrs
    singleton
    ;

  inherit (lib.types)
    str
    ;

  inherit (kadachi-lib)
    getAsset
    ;

  inherit (kadachi-lib.backups)
    createBackupConfiguration
    createPostgresqlBackupConfiguration
    ;

  inherit (kadachi-lib.http)
    mkHttpServiceOptions
    mkNginxConfiguration
    ;
in
{
  flake-file.inputs.celler = {
    url = "github:celler-cache/celler";
    inputs.nixpkgs.follows = "nixpkgs";
  };

  den.schema.host = mkHttpServiceOptions {
    name = "celler";
    subdomain = "cache";
    options = { host, ... }: {
      database = mkOption {
        type = str;
        default = host.services.database.default;
      };
    };
  };

  adachi.services._.celler =
    { host }:
    {
      nixos =
        { config, ... }:
        let
          cfg = config.services.cellerd;
          serviceOptions = host.services.celler;

          databaseUrls = {
            postgres = "postgresql:///${cfg.user}?host=/run/postgresql";
          };
        in
        {
          imports =
            singleton inputs.celler.nixosModules.cellerd
            ++ optional (serviceOptions.database == "postgres") (
              createBackupConfiguration "celler" host {
                postgresql_databases = createPostgresqlBackupConfiguration cfg.user;
                keep_daily = 7;
                keep_weekly = 4;
              }
            );

          services = {
            cellerd = {
              enable = true;
              settings = {
                listen = "127.0.0.1:8150";
                allowed-hosts = filter (domain: domain != null) (attrValues serviceOptions.domains);
                api-endpoint = mkDefault "https://${serviceOptions.domains.internet}/";

                database.url = databaseUrls.${serviceOptions.database};

                jwt.rs256-public-key-file = getAsset "celler/${host.name}-public-key.pem";

                garbage-collection.default-retention-period = "30 days";
              };
            };

            nginx = mkNginxConfiguration host serviceOptions {
              locations."/".proxyPass = "http://${cfg.settings.listen}";
              extraConfig = ''
                client_max_body_size 0;
                proxy_request_buffering off;
                proxy_read_timeout 1h;
                proxy_send_timeout 1h;
              '';
            };

            postgresql = {
              ensureDatabases = singleton cfg.user;
              ensureUsers = singleton {
                name = cfg.user;
                ensureDBOwnership = true;
              };
            };
          };

          systemd.services.cellerd.serviceConfig.DynamicUser = mkForce false;

          users = {
            users.${cfg.user} = {
              isSystemUser = true;
              inherit (cfg) group;
            };
            groups.${cfg.group} = { };
          };

          sops.secrets."celler/jwt_private_key" = {
            sopsFile = "${inputs.secrets}/${host.name}/celler/jwt-private-key.pem";
            format = "binary";
          };

          systemd.tmpfiles.settings.cellerd = optionalAttrs (cfg.settings.storage.type == "local") {
            ${cfg.settings.storage.path}.d = {
              user = cfg.user;
              inherit (cfg) group;
              mode = "0700";
            };
          };
        };

      monitoredServices = singleton ({
        name = "Celler";
        config = host.services.celler;
      });
    };
}
