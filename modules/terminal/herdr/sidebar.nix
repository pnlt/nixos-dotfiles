{...}: {
  flake.modules.homeManager.terminal = {
    pkgs,
    lib,
    ...
  }: let
    radar = (lib.importTOML "${pkgs.herdr-radar}/share/herdr-radar/managed.toml").ui;
    ownerCell = {
      token = "$owner";
      fg = "#9ccfd8";
      bold = false;
      dim = false;
    };
    nameCells = map (token: {
      inherit token;
      fg = "#8b8e9c";
      bold = false;
      dim = false;
    }) ["$group" "$group_stale"];
    titleFirst = lib.concatMap (row: let
      has = prefix: cell: builtins.isAttrs cell && lib.hasPrefix prefix cell.token;
      split = lib.partition (has "$title_") row;
      withTech = lib.concatMap (cell: [cell] ++ lib.optional (has "$logo_stale" cell) (iconCell // {token = "$tech";}));
    in
      if lib.any (has "$group_stale") row
      then []
      else if split.right == []
      then [row]
      else [
        (map (cell: cell // {bold = true;}) split.right)
        (withTech split.wrong ++ nameCells ++ [ownerCell])
      ]);

    glyph = hex: builtins.fromJSON ''"\u${hex}"'';
    techColors = {
      expo = ["e7ba" "#e9e9f0"];
      encore = ["f233" "#a78bfa"];
      docker = ["f308" "#2496ed"];
      rust = ["e7a8" "#dea584"];
      go = ["e627" "#00add8"];
      zig = ["e6a9" "#f7a41d"];
      python = ["e73c" "#ffd43b"];
      php = ["e73d" "#777bb4"];
      swift = ["e755" "#f05138"];
      kotlin = ["e634" "#7f52ff"];
      lua = ["e620" "#51a0cf"];
      cpp = ["e646" "#659ad2"];
      typescript = ["e628" "#3178c6"];
      node = ["e718" "#5fa04e"];
      nix = ["f313" "#7ebae4"];
      git = ["e702" "#f1502f"];
    };
    iconCell = {
      token = "$icon";
      fg = "#9a9eb3";
      bold = false;
      dim = false;
      rules = assert lib.assertMsg (builtins.length (builtins.attrNames techColors) <= 16) "herdr drops the whole config past 16 rules per token";
        lib.mapAttrsToList (_: tech: {
          contains = glyph (builtins.elemAt tech 0);
          fg = builtins.elemAt tech 1;
        })
        techColors;
    };
    withIcon = map (row: let
      out =
        lib.concatMap (cell:
          if !builtins.isAttrs cell
          then [cell]
          else if cell.token == "$space_label"
          then [iconCell cell]
          else lib.optional (cell.token != "$space_working_kimchi") cell)
        row;
    in
      assert lib.assertMsg (builtins.length out <= 16) "herdr drops the whole config past 16 tokens per row"; out);
  in {
    programs.herdr.settings.ui = {
      sidebar = lib.recursiveUpdate radar.sidebar {
        agents.rows = titleFirst radar.sidebar.agents.rows ++ [["$last"]];
        agents.rows_by_agent = lib.mapAttrs (_: titleFirst) radar.sidebar.agents.rows_by_agent;
        spaces.rows = withIcon radar.sidebar.spaces.rows;
      };
    };
  };
}
