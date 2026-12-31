{ lib, ... }:
{
  kasane.programs._.git = {
    homeManager =
      { config, pkgs, ... }:
      {
        home.packages = with pkgs; [ git-credential-manager ];
        programs = {
          git = {
            enable = true;
            settings = {
              fetch.prune = true;
              init.defaultBranch = "main";
              merge.tool = "nvimdiff";
            };
            signing.signByDefault = config.programs.git.signing.key != null;
          };

          difftastic = {
            enable = true;
            git = {
              enable = true;
              mode = "both";
            };
          };

          lazygit = {
            enable = true;
            enableZshIntegration = false;
            settings = {
              gui = {
                language = "en";
                nerdFontsVersion = "3";
                separateStagedAndUnstagedFiles = false;
              };
              git = {
                autoFetch = false;
                overrideGpg = true;
                diffRenderers = [
                  {
                    type = "extDiff";
                    command = "${lib.getExe config.programs.difftastic.package} --color=always";
                  }
                ];
              };
              update.method = "never";
            };
          };
        };
      };

    shellAliases = {
      "cdr" = "cd $(git rev-parse --show-toplevel)";
      "lg" = "lazygit";
    };
  };
}
