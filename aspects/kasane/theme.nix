{ inputs, lib, ... }:
let
  blur = {
    size = 2;
    passes = 3;
  };

  inactiveWindowDim = 0.4;

  windowGaps = {
    inner = 4;
    outer = 8;
  };

  windowRounding = 12;
in
{
  flake-file.inputs = {
    catppuccin = {
      url = "github:catppuccin/nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    stylix = {
      url = "github:nix-community/stylix";
      inputs = {
        nixpkgs.follows = "nixpkgs";
        flake-parts.follows = "flake-parts";
      };
    };
  };

  kasane.theme = {
    description = "System-wide theme configuration, this only configures common properties, not everything that is customizable";

    nixos =
      {
        config,
        pkgs,
        self',
        ...
      }:
      {
        imports = [ inputs.stylix.nixosModules.stylix ];
        fonts = {
          packages = with pkgs; [
            mplus-outline-fonts.githubRelease
            noto-fonts-cjk-sans
            vista-fonts
          ];
          fontconfig = {
            defaultFonts = {
              serif = [
                "Mplus1"
              ];
              sansSerif = [
                "Mplus1"
              ];
              monospace = [
                "Mplus1Code"
              ];
            };
          };
        };

        stylix = {
          enable = true;
          base16Scheme = "${pkgs.base16-schemes}/share/themes/catppuccin-mocha.yaml";
          polarity = "dark";
          cursor = {
            package = pkgs.phinger-cursors;
            name = "phinger-cursors-dark";
            size = lib.mkDefault 32;
          };
          icons = {
            enable = true;
            package = pkgs.kora-icon-theme;
            light = "kora-light";
            dark = "kora";
          };
          fonts = {
            serif = config.stylix.fonts.sansSerif;
            sansSerif = {
              name = "Radio Canada Condensed";
              package = self'.packages.radio-canada;
            };
            monospace = {
              name = "IosevkaTermSlab Nerd Font";
              package = pkgs.nerd-fonts.iosevka-term-slab;
            };
            sizes = {
              applications = 10;
              terminal = 12;
            };
          };
          opacity.terminal = 0.85;
        };
      };

    homeManager =
      {
        pkgs,
        lib,
        config,
        ...
      }:
      {
        imports = [ inputs.catppuccin.homeModules.catppuccin ];

        catppuccin = {
          enable = true;
          autoEnable = false;
          flavor = "mocha";

          obsidian.enable = config.programs.obsidian.enable;
        };

        home.pointerCursor.enable = true;

        programs = {
          kitty.themeFile = "Catppuccin-Mocha";

          lazydocker.settings.gui.theme = with config.lib.stylix.colors.withHashtag; {
            activeBorderColor = [
              blue
              "bold"
            ];
            inactiveBorderColor = [ base04 ];
            optionsTextColor = [ bright-blue ];
            selectedLineBgColor = [ base01 ];
          };

          lazygit.settings.gui.theme = with config.lib.stylix.colors.withHashtag; {
            activeBorderColor = [
              blue
              "bold"
            ];
            inactiveBorderColor = [ base04 ];
            optionsTextColor = [ bright-blue ];
            selectedLineBgColor = [ base01 ];
            selectedRangeBgColor = [ base01 ];
            cherryPickedCommitBgColor = [ base02 ];
            cherryPickedCommitFgColor = [ bright-blue ];
            unstagedChangesColor = [ red ];
            defaultFgColor = [ base05 ];
            searchingActiveBorderColor = [ yellow ];
          };
        };

        stylix = {
          autoEnable = false;
          targets = {
            fontconfig.enable = true;
            kitty = {
              enable = true;
              colors.enable = false;
              fonts.enable = true;
              opacity.enable = true;
            };
            gtk.enable = true;
            qt.enable = true;
          };
        };

      };

    noctalia =
      { osConfig, ... }:
      {
        settings = {
          bar.default = {
            margin_edge = windowGaps.outer;
            margin_ends = windowGaps.outer;
          };
          theme.builtin = "Catppuccin";
        };
      };

    umbriel = { config, ... }: {
      settings = {
        appearance = {
          blur = {
            enabled = blur.size > 0;
            optimized = false;
            passes = blur.passes;
            radius = blur.size;
          };

          border_width = 0;

          shadow.enabled = false;
        };

        animation.dim_unfocused = {
          enabled = true;
          dim = inactiveWindowDim;
        };

        input.cursor = {
          theme = config.home.pointerCursor.name;
          size = config.home.pointerCursor.size;
          follows_focus = true;
        };
      };
    };
  };
}
