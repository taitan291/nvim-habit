{
  vimUtils,
  lib,
}:
vimUtils.buildVimPlugin {
  pname = "typolog-nvim";
  version = "0.1.0";
  src = lib.fileset.toSource {
    root = ./.;
    fileset = lib.fileset.unions [./lua ./plugin ./python];
  };
  nvimSkipModules = [
    "typolog"
    "typolog.command"
  ];
  passthru.python3Dependencies = ps: [
    ps.pynvim
    ps.orjson
    ps.matplotlib
  ];
}
