{
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    flake-utils.url = "github:numtide/flake-utils";
    obelisk = {
      url = "github:obeli-sk/obelisk/v0.43.0-rc.23";
      inputs = {
        nixpkgs.follows = "nixpkgs";
        flake-utils.follows = "flake-utils";
      };
    };
    # The cloud's browser service for a local server.
    obelisknet-local = {
      url = "github:obeli-sk/obelisknet-local";
      inputs = {
        nixpkgs.follows = "nixpkgs";
        flake-utils.follows = "flake-utils";
        obelisk.follows = "obelisk";
      };
    };
  };

  outputs = { nixpkgs, flake-utils, obelisk, obelisknet-local, ... }:
    flake-utils.lib.eachDefaultSystem (system:
      let
        pkgs = nixpkgs.legacyPackages.${system};
      in {
        devShells.default = pkgs.mkShell {
          nativeBuildInputs = with pkgs; [
            curl
            gh # scripts/sync-branch-protection.sh
            jq
            just
            yq-go # scripts/sync-branch-protection.sh
            obelisk.packages.${system}.default
          ]
          # obelisknet-local builds for x86_64 and aarch64 Linux and aarch64 macOS.
          ++ pkgs.lib.optional (obelisknet-local.packages ? ${system})
            obelisknet-local.packages.${system}.default;
        };
      });
}
