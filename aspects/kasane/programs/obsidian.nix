{ lib, ... }:
let
  inherit (builtins)
    attrValues
    ;

  inherit (lib)
    concatLines
    mapAttrs'
    mkOverride
    nameValuePair
    replaceString
    singleton
    ;
in
{
  kasane.programs._.obsidian = { host, user }: {
    homeManager =
      {
        config,
        inputs',
        lib,
        ...
      }:
      let
        removeHomeDirectory = path: replaceString "${config.home.homeDirectory}/" "" path;

        vaultPaths = map (vault: vault.target) (attrValues config.programs.obsidian.vaults);
      in
      {
        home.activation = {
          ensureObsidianVaults = lib.hm.dag.entryAfter [ "writeBoundary" ] (
            concatLines (
              map (path: /* bash */ ''
                run mkdir -p "$HOME/${path}"
                run mkdir -p "$HOME/${path}/Diarias"
                run echo ".obsidian/workspace*.json" > "$HOME/${path}/.stignore"
              '') vaultPaths
            )
          );
          # Syncthing doesn't support resolving symlinks, so when syncing to a non-NixOS device
          # the symlink would be copied, which then the Obsidian app would discard and replace
          # with an empty configuration file
          replaceSymlinkWithFile = lib.hm.dag.entryAfter [ "linkGeneration" ] (
            concatLines (
              map (path: /* bash */ ''
                find "$HOME/${path}" -type l | while read file; do
                  run cp -r $(readlink -e "$file") "''${file}.tmp" && rm -rf "$file" && mv "''${file}.tmp" "$file" && chmod 644 "$file"
                done
                # Clean backup files
                find "$HOME/${path}" -name '*.bak' | while read file; do
                  run chmod -R 777 "$file" && rm -rf "$file" 
                done
                # Set correct permissions
                find "$HOME/${path}" -type d | while read file; do
                  run chmod 755 "$file"
                done
                find "$HOME/${path}" -type f | while read file; do
                  run chmod 644 "$file"
                done
              '') vaultPaths
            )
          );
        };

        programs.obsidian = {
          enable = true;
          defaultSettings = {
            app = {
              spellcheck = false;
              useTab = false;
              vimMode = true;
            };
            appearance = {
              theme = "obsidian";
              interfaceFontFamily = if config ? stylix then config.stylix.fonts.sansSerif.name else null;
              textFontFamily = if config ? stylix then config.stylix.fonts.sansSerif.name else null;
              monospaceFontFamily = if config ? stylix then config.stylix.fonts.monospace.name else null;
            };
            corePlugins = [
              { name = "bookmarks"; }
              { name = "command-palette"; }
              {
                name = "daily-notes";
                settings = {
                  folder = "Diarias";
                  format = "YYYY/MM/YYYY-MM-DD";
                };
              }
              { name = "file-explorer"; }
              { name = "global-search"; }
            ];
          };
          vaults = {
            Personal = {
              target = mkOverride 500 (removeHomeDirectory "${config.xdg.userDirs.documents}/Notas/Personal");
            };
            Trabajo = {
              target = mkOverride 500 (removeHomeDirectory "${config.xdg.userDirs.documents}/Notas/Trabajo");
            };
            "Kadachi Documentation" = {
              target = mkOverride 500 (
                removeHomeDirectory "${config.xdg.userDirs.projects}/Kadachi Documentation"
              );
            };
          };
        };
      };

    syncthingFolders =
      { config, ... }:
      mapAttrs' (
        name: vault:
        nameValuePair "Obsidian [${name}]" ({
          devices = singleton host.name;
          path.${host.name} = "${config.home.homeDirectory}/${vault.target}";
          maxConflicts = 0;
        })
      ) (config.programs.obsidian.vaults);
  };
}
