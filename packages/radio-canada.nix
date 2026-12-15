{ ... }: {
  perSystem =
    { lib, pkgs, ... }:
    let
      inherit (lib)
        singleton
        ;

      inherit (pkgs)
        fetchFromGitHub
        installFonts
        stdenvNoCC
        ;
    in
    {
      packages.radio-canada = stdenvNoCC.mkDerivation {
        pname = "radio-canada";
        version = "unstable";

        src = fetchFromGitHub {
          owner = "cbcrc";
          repo = "radiocanadafonts";
          rev = "61a4efa847d6361be8e9cd3c656b3256b29d4ff4";
          hash = "sha256-/lqfBKmNQ8c6/BuTfK16gRgb4Fx/Jn/Y4IV4uZwP3ok=";
        };

        nativeBuildInputs = singleton installFonts;
        postPatch = ''
          rm -rf archive/ documentation/ scripts/ sources/ Makefile
        '';

        dontInstallWebfonts = true;
      };
    };
}
