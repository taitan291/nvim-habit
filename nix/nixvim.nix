{
  lib,
  pkgs,
  ...
}:
lib.nixvim.plugins.mkNeovimPlugin {
  name = "typolog";
  maintainers = ["taitan291"];
  url = "https://github.com/taitan291/typolog-nvim";
  description = ''
    開発中のNeovimのplugin
  '';
  extraConfig = cfg: {
  };
  package = lib.mkOption {
    type = lib.types.package;
    default = pkgs.typolog-nvim or (pkgs.callPackage ./packages.nix {});
    defaultText = lib.literalExpression "pkgs.typolog-nvim";
  };
}
