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
  package = lib.mkOption {
    type = lib.types.package;
    default = pkgs.typolog-nvim or (pkgs.callPackage ./packages.nix {});
    defaultText = lib.literalExpression "pkgs.typolog-nvim";
  };
  extraOptions = {
    image.enable = lib.mkEnableOption "image.nvim を有効にする";
  };
  extraConfig = cfg: {
    plugins.image.enable = lib.mkIf cfg.image.enable true;
    extraPackages = [pkgs.imagemagick];
  };
  settingsOptions = {
    lang = lib.nixvim.defaultNullOpts.mkEnum ["ja" "en"] "ja" "表示言語";
    graph = lib.nixvim.defaultNullOpts.mkEnum ["auto" "text"] "auto" "グラフの表示方法";
    log.flush_every = lib.nixvim.defaultNullOpts.mkUnsignedInt 50 "何件ためたら書き込むか";
    table.max_rows = lib.nixvim.defaultNullOpts.mkUnsignedInt 10 "表に一度に表示する最大行数（0で制限なし）";
    during_time = {
      bin_seconds = lib.nixvim.defaultNullOpts.mkUnsignedInt 0 "棒1本の幅（秒、0で自動）";
      bin_steps = lib.nixvim.defaultNullOpts.mkListOf lib.types.ints.positive [5 10 20 30 60 120 300 600] "+/- の候補";
      max_bins = lib.nixvim.defaultNullOpts.mkUnsignedInt 8 "棒の最大本数（入りきらない分は最後の棒にまとめる）";
    };
    commands = {
      exec_keys = lib.nixvim.defaultNullOpts.mkListOf lib.types.ints.positive ["<CR>" "<C-M>" "<C-J>" "<NL>"] "コマンドの起動キー";
      abort_keys = lib.nixvim.defaultNullOpts.mkListOf lib.types.ints.positive ["<Esc>" "<C-[>" "<C-C>"] "コマンドの停止キー";
    };
  };
}
