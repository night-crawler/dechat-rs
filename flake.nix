{
  description = "Keyboard de-chattering utility for Linux";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    crane.url = "github:ipetkov/crane";
  };

  outputs =
    inputs@{ nixpkgs, crane, ... }:
    let
      inherit (nixpkgs) lib;
      eachSystem = lib.genAttrs [
        "x86_64-linux"
        "aarch64-linux"
      ];
      builds = eachSystem (
        system:
        let
          pkgs = nixpkgs.legacyPackages.${system};
          craneLib = crane.mkLib pkgs;
          src = craneLib.cleanCargoSource ./.;
          commonArgs = {
            inherit src;
            strictDeps = true;
          };
          buildArgs = commonArgs // {
            cargoArtifacts = craneLib.buildDepsOnly commonArgs;
          };
          package = craneLib.buildPackage (
            buildArgs
            // {
              meta = {
                description = (lib.importTOML ./Cargo.toml).package.description;
                mainProgram = "dechat-rs";
                license = lib.licenses.mit;
                platforms = lib.platforms.linux;
              };
            }
          );
          checks = {
            inherit package;
            clippy = craneLib.cargoClippy (
              buildArgs
              // {
                cargoClippyExtraArgs = "--all-targets -- --deny warnings";
              }
            );
            fmt = craneLib.cargoFmt { inherit src; };
          };
        in
        {
          inherit package checks;
          shell = craneLib.devShell { inherit checks; };
          formatter = pkgs.nixfmt;
        }
      );
    in
    {
      nixosModules.default = import ./nix/nixos-module.nix inputs.self;
      packages = eachSystem (system: {
        default = builds.${system}.package;
        dechat-rs = builds.${system}.package;
      });
      checks = eachSystem (system: builds.${system}.checks);
      devShells = eachSystem (system: { default = builds.${system}.shell; });
      formatter = eachSystem (system: builds.${system}.formatter);
    };
}
