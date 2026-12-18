{ kadachi-lib, lib, ... }:
let
  inherit (lib)
    mkOption
    optional
    singleton
    ;

  inherit (lib.types)
    str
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
  den.schema.host = mkHttpServiceOptions {
    name = "qui";
    subdomain = "torrent";
    options = { host, ... }: {
      database = mkOption {
        type = str;
        default = host.services.database.default;
      };
    };
  };

  adachi.services._.qbittorrent =
    { host }:
    let
      postgresConfiguration.nixos =
        { config, ... }:
        {
          imports = [
            (createBackupConfiguration "qui" host {
              postgresql_databases = createPostgresqlBackupConfiguration "qui";
              keep_daily = 7;
              keep_weekly = 4;
            })
          ];

          services = {
            postgresql = {
              ensureDatabases = [ "qui" ];
              ensureUsers = [
                {
                  name = config.services.qui.user;
                  ensureDBOwnership = true;
                }
              ];
            };
            qui.settings.databaseEngine = "postgres";
          };

          systemd.services.qui.serviceConfig = {
            LoadCredential = [
              "sessionSecret:${config.services.qui.secretFile}"
              "databaseDsn:${config.sops.secrets."qui/database_dsn".path}"
            ];
            Environment = [ "QUI__DATABASE_DSN_FILE=%d/databaseDsn" ];
          };

          sops.secrets."qui/database_dsn".owner = "qui";
        };
    in
    {
      description = "Headless qBitTorrent using qui as a WebUI";

      includes = optional (host.services.qui.database == "postgres") postgresConfiguration;

      nixos =
        { config, ... }:
        {
          networking.firewall.allowedTCPPorts = [ config.services.qbittorrent.torrentingPort ];

          services = {
            qbittorrent = {
              enable = true;

              webuiPort = 25210;
              torrentingPort = 25827;

              serverConfig = {
                BitTorrent = {
                  Session = {
                    # Re-enable these when I get a better router
                    DHTEnabled = false;
                    LSDEnabled = false;
                    PeXEnabled = false;

                    MaxConnections = 500;
                  };
                };

                LegalNotice.Accepted = true;

                Network.PortForwardingEnabled = false;

                Preferences = {
                  WebUI = {
                    Address = "127.0.0.1";
                    Enabled = true;
                    LocalHostAuth = false;
                    UseUPnP = false;
                  };
                };
              };
            };

            qui = {
              enable = true;
              secretFile = config.sops.secrets."qui/secret".path;
              settings = {
                host = "127.0.0.1";
                port = 25430;
              };
            };

            nginx = mkNginxConfiguration host host.services.qui {
              locations."/".proxyPass = "http://127.0.0.1:${toString config.services.qui.settings.port}";
            };
          };

          sops.secrets."qui/secret".owner = "qui";
        };

      monitoredServices = singleton ({
        name = "qui";
        config = host.services.qui;
      });
    };
}
