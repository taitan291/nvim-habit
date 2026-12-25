{
  vimUtils,
  lib,
  python3,
  ...
}: let
  pyEnv = python3.withPackages (ps: [
    ps.orjson
    ps.matplotlib
  ]);
in
  vimUtils.buildVimPlugin {
    pname = "nvim-habit";
    version = "0.1.0";
    src = lib.fileset.toSource {
      root = ./../.;
      fileset = lib.fileset.unions [
        ./../lua
        ./../plugin
        ./../python
      ];
    };
    nvimSkipModules = [
      "nvimhabit"
      "nvimhabit.command"
    ];
    postPatch = ''
      substituteInPlace lua/nvimhabit/command.lua \
        --replace-fail 'vim.g.python3_host_prog or "python3"' '"${pyEnv}/bin/python3"'
    '';
  }
