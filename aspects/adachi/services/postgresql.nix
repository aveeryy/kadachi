{ ... }:
{
  adachi.services._.postgresql =
    { host }:
    {
      nixos =
        { pkgs, config, ... }:
        {
          services.postgresql = {
            enable = true;
            package = pkgs.postgresql_19;
            enableTCPIP = true;
            settings.port = 5432;
            authentication = pkgs.lib.mkOverride 10 ''
              local sameuser all peer map=superuser_map
              local all postgres trust
              # Ask password in pgadmin
              host all postgres 127.0.0.1/32 scram-sha-256
              host sameuser all 127.0.0.1/32 scram-sha-256
              host sameuser all ::1/128 scram-sha-256
              # Podman containers
              host sameuser all 10.89.0.0/16 scram-sha-256
            '';
            identMap = ''
              superuser_map      root      postgres
              superuser_map      postgres  postgres
              superuser_map      /^(.*)$   \1
            '';
            initialScript = config.sops.templates."postgresql/init_script".path;
          };
          sops = {
            secrets."postgresql/admin_password".owner = "postgres";
            templates."postgresql/init_script" = {
              content = ''
                ALTER USER postgres WITH PASSWORD '${config.sops.placeholder."postgresql/admin_password"}';
              '';
              owner = "postgres";
            };
          };
        };
    };
}
