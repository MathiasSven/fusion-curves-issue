{
  description = "Development environment for OpenCASCADE DRAW";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
  };

  outputs =
    { nixpkgs, ... }:
    let
      system = "x86_64-linux";
      pkgs = import nixpkgs { inherit system; };
      occt = pkgs.opencascade-occt;
    in
    {
      devShells.${system}.default = pkgs.mkShell {
        packages = [
          occt
          pkgs.tcl
          pkgs.tk
        ];

        CASROOT = "${occt}";

        shellHook = ''
          source "${occt}/bin/env.sh"
          echo "OpenCASCADE DRAW is available as: draw.sh or DRAWEXE"
        '';
      };
    };
}
