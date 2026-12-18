{ kadachi-lib, lib, ... }:
let
  inherit (lib)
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
    name = "radicale";
  };

  adachi.services._.radicale =
    let
      radicalePort = 5232;
    in
    { host }:
    {
      nixos =
        { config, lib, ... }:
        {
          imports = [
            (createBackupConfiguration "radicale" host {
              source_directories = [ config.services.radicale.settings.storage.filesystem_folder ];
              keep_daily = 14;
              keep_monthly = 3;
            })
          ];
          services = {
            radicale = {
              enable = true;
              settings = {
                server.hosts = singleton "127.0.0.1:${toString radicalePort}";
                auth = {
                  type = "htpasswd";
                  htpasswd_filename = config.sops.secrets."radicale/users".path;
                  htpasswd_encryption = "bcrypt";
                };
                storage.filesystem_folder = "/var/lib/radicale/collections";
              };
            };

            nginx = mkNginxConfiguration host host.services.radicale {
              locations."/".proxyPass = "http://127.0.0.1:${toString radicalePort}";
            };
          };
          sops.secrets."radicale/users" = {
            path = "/var/lib/radicale/users";
            owner = "radicale";
          };
        };

      monitoredServices = singleton ({
        name = "Radicale";
        config = host.services.radicale;
      });
    };
}
