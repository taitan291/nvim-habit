{inputs, ...}: {
  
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
  };
}
