{ ... }:
{
  perSystem = { pkgs, ... }: {
    packages.vaultwarden-sync = pkgs.writeShellApplication {
      name = "vaultwarden-sync";
      runtimeInputs = with pkgs; [
        bitwarden-cli
        openssl
        jq
      ];
      text = ''
        test -n "$1" || exit 1
        test -n "$2" || exit 2

        echo "Copying from $1 to $2"

        FILENAME=$(openssl rand -hex 30)
        PASSWORD=$(openssl rand -hex 30)

        # Export vault from existing configuration
        bw config server "$1"
        echo "Login into $1"
        SOURCE_SESSION="$(bw login --raw)"
        BW_SESSION="$SOURCE_SESSION" bw export --format encrypted_json --password "$PASSWORD" --output "$HOME/$FILENAME"
        bw logout

        bw config server "$2"
        echo "Login into $2"
        TARGET_SESSION="$(bw login --raw)"
        # Clear vault
        echo "Clearing target vault, this will take a while"
        for folder in $(BW_SESSION="$TARGET_SESSION" bw list folders | jq -r '.[].id'); do
          BW_SESSION="$TARGET_SESSION" bw delete folder "$folder" --permanent
        done
        for item in $(BW_SESSION="$TARGET_SESSION" bw list items | jq -r '.[].id'); do
          BW_SESSION="$TARGET_SESSION" bw delete item "$item" --permanent
        done
        # Import vault 
        BW_SESSION="$TARGET_SESSION" PASSWORD="$PASSWORD" bw import bitwardenjson "$HOME/$FILENAME" --passwordenv PASSWORD
        bw logout

        rm -f "$HOME/$FILENAME"
      '';
    };
  };
}
