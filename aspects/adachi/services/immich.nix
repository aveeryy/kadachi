{ kadachi-lib, lib, ... }:
let
  inherit (lib)
    defaultTo
    optional
    singleton
    ;

  inherit (kadachi-lib.backups) createBackupConfiguration;

  inherit (kadachi-lib.http)
    mkHttpServiceOptions
    mkNginxConfiguration
    ;
in
{
  den.schema.host = mkHttpServiceOptions {
    name = "immich";
  };

  adachi.services._.immich = { host }: {
    nixos =
      { config, ... }:
      let
        cfg = config.services.immich;

        inherit (host.services.immich) domains;
        externalUrl = "https://${defaultTo domains.kadachi-wg domains.internet}";
      in
      {
        imports = [
          (createBackupConfiguration "immich" host {
            source_directories = singleton cfg.mediaLocation;
            exclude_patterns = [
              "${cfg.mediaLocation}/thumbs"
              "${cfg.mediaLocation}/encoded-video"
            ];
            keep_daily = 7;
            keep_weekly = 4;
            keep_monthly = 6;
          })
        ];

        services = {
          immich = {
            enable = true;
            settings = {
              server = {
                externalDomain = externalUrl;
                publicUsers = false;
              };
              passkey = {
                enabled = true;
                domain = externalUrl;
                additionalDomains = optional (domains.kadachi-wg != null) "https://${domains.kadachi-wg}";
              };
              image = {
                thumbnail.format = "jxl";
                preview.format = "jxl";
              };
            };
          };

          nginx = mkNginxConfiguration host host.services.immich {
            locations."/" = {
              proxyPass = "http://localhost:${toString cfg.port}";
              proxyWebsockets = true;
              extraConfig = ''
                client_max_body_size 50000M;
                proxy_read_timeout 600s;
                proxy_send_timeout 600s;
                send_timeout 600s;
              '';
            };
          };
        };

        systemd.tmpfiles.settings.immich.${cfg.mediaLocation}.d = {
          inherit (cfg) user group;
          mode = "0700";
        };
      };

    monitoredServices = singleton ({
      name = "Immich";
      config = host.services.immich;
    });
  };
}
