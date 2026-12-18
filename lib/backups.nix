{ lib, getHostConfig }:
let
  inherit (lib)
    optionalAttrs
    recursiveUpdate
    ;

  createBackupConfiguration = backupName: host: borgmaticConfiguration: {
    services.borgmatic.configurations.${backupName} = (
      createBackupConfiguration' backupName host borgmaticConfiguration
    );

    sops.secrets = optionalAttrs ((getHostConfig host.name).services.borgmatic.enable) {
      "backups/password/${backupName}".owner = "root";
    };
  };

  createBackupConfiguration' =
    backupName: host: borgmaticConfiguration:
    recursiveUpdate {
      archive_name_format = "${host.name}-${backupName}-{now:%Y-%m-%dT%H:%M:%S.%f}";
      repositories = host.services.backups.repositories backupName;
      encryption_passphrase = "{credential file /run/secrets/backups/password/${backupName}}";
      ssh_command = "ssh -p 23 -i ${
        (getHostConfig host.name).sops.templates."backups_ssh_private_key".path
      }";

      ntfy = {
        server = "https://ntfy.rcia.dev";
        topic = "backups";
        access_token = "{credential file /run/secrets/backups/ntfy_token}";

        finish = {
          title = "Backup job finished";
          message = "Backup job ${host.name}/${backupName} finished";
          priority = "low";
          tags =
            if host.services.backups.identifyingIcon != "" then
              "${host.services.backups.identifyingIcon},white_check_mark"
            else
              "white_check_mark";
        };

        fail = {
          title = "Backup job failed";
          message = "Backup job ${host.name}/${backupName} failed";
          priority = "max";
          tags =
            if host.services.backups.identifyingIcon != "" then
              "${host.services.backups.identifyingIcon},skull"
            else
              "skull";
        };

        states = [
          "finish"
          "fail"
        ];
      };
    } borgmaticConfiguration;

  createPostgresqlBackupConfiguration = databaseName: [
    {
      name = databaseName;
      format = "directory";
      compression = "none";
      no_owner = false;
      # Small hack to run the pg_* commands as root while using the
      # postgres user for the database connection
      username = "root";
      options = "--username postgres";
      list_options = "--username postgres";
      restore_options = "--username postgres";
      password = "{credential file /run/secrets/postgresql/admin_password}";
    }
  ];

in
{
  inherit
    createBackupConfiguration
    createBackupConfiguration'
    createPostgresqlBackupConfiguration
    ;
}
