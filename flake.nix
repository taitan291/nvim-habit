{
  description = "nvim-habit";
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";
    flake-parts.url = "github:hercules-ci/flake-parts";
    treefmt-nix = {
      url = "github:numtide/treefmt-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    git-hooks-nix = {
      url = "github:cachix/git-hooks.nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = inputs @ {flake-parts, ...}:
    flake-parts.lib.mkFlake {inherit inputs;} {
      systems = [
        "x86_64-linux"
        "aarch64-linux"
        "x86_64-darwin"
        "aarch64-darwin"
      ];

      imports = [./nix/devshell.nix];

      perSystem = {pkgs, ...}: {
        packages.default = pkgs.callPackage ./nix/packages.nix {};
      };
      flake = {
        overlays.default = final: _prev: {nvim-habit = final.callPackage ./nix/packages.nix {};};
        nixvimModules.default = ./nix/nixvim.nix;
      };
    };
}
