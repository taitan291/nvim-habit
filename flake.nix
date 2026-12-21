{
  description = "typolog.nvim";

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

      imports = [
        inputs.treefmt-nix.flakeModule
        inputs.git-hooks-nix.flakeModule
      ];

      perSystem = {
        config,
        pkgs,
        ...
      }: {
        treefmt = {
          projectRootFile = "flake.nix";
          programs = {
            alejandra.enable = true;
            stylua.enable = true;
            ruff-format.enable = true;
            ruff-check.enable = true;
          };
        };
        pre-commit.settings.hooks.treefmt.enable = true;
        devShells.default = pkgs.mkShell {
          inputsFrom = [config.treefmt.build.devShell];
          shellHook = config.pre-commit.installationScript;
          packages =
            config.pre-commit.settings.enabledPackages
            ++ [
              (pkgs.python313.withPackages (ps: [
                ps.pynvim
                ps.orjson
                ps.matplotlib
              ]))
            ];
        };
        packages.default = pkgs.callPackage ./nix/packages.nix {};
      };
      flake = {
        overlays.default = final: _prev: {typolog-nvim = final.callPackage ./nix/packages.nix {};};
        nixvimModules.default = ./nix/nixvim.nix;
      };
    };
}
