{...}: {
  flake.modules.homeManager.terminal = {
    config,
    pkgs,
    lib,
    ...
  }: let
    json = pkgs.formats.json {};

    # keys.json replaces the shipped keys whole, so start from them.
    appKeys = lib.recursiveUpdate (lib.importJSON "${pkgs.llm-agents.herdr-app.src}/defaults/keys.json") {
      global =
        lib.mapAttrs' (key: lib.nameValuePair "ctrl-w ${key}") ({
            "v" = "pane.split:right";
            "%" = "pane.split:right";
            "|" = "pane.split:right";
            "`" = "pane.split:right";
            "s" = "pane.split:down";
            "\"" = "pane.split:down";
            "-" = "pane.split:down";
            "/" = "pane.split:down";
            "h" = "pane.go:left";
            "j" = "pane.go:down";
            "k" = "pane.go:up";
            "l" = "pane.go:right";
            "shift-h" = "pane.swap:left";
            "shift-j" = "pane.swap:down";
            "shift-k" = "pane.swap:up";
            "shift-l" = "pane.swap:right";
            "x" = "pane.close";
            "z" = "pane.zoom";
            "shift-p" = "pane.rename";
            "c" = "tab.new";
            "n" = "tab.next";
            "p" = "tab.prev";
            "," = "tab.rename";
            "shift-x" = "tab.close";
            "tab" = "space.next";
            "shift-tab" = "space.prev";
            "w" = "mod.open:picker";
            "g" = "mod.open:picker";
            "shift-n" = "space.new";
            "shift-w" = "space.rename";
            "shift-d" = "space.close";
            "b" = "layout.toggle:sidebar";
            "?" = "app.help";
            "shift-s" = "app.settings";
            "q" = "window.close";
            "alt-g" = {
              command = "terminal.open";
              args.argv = ["lazygit"];
            };
          }
          // lib.genAttrs (map toString (lib.range 1 9)) (n: "tab.select:${n}"))
        // {
          "alt-shift-h" = "pane.resize:left";
          "alt-shift-j" = "pane.resize:down";
          "alt-shift-k" = "pane.resize:up";
          "alt-shift-l" = "pane.resize:right";
        };
    };

    appTheme = let
      tui = config.programs.herdr.settings.theme.custom;
    in {
      background = "#101113";
      foreground = "#9f9e99";
      selection = "#4a4253";
      cursor = "#9f9e99";
      ansi = [
        "#101113"
        "#93554b"
        "#51606a"
        "#ac7f7b"
        "#697a9a"
        "#83799c"
        "#7a837c"
        "#9f9e99"
        "#4a4253"
        "#93554b"
        "#a7d8b0"
        "#e1ffe5"
        "#8288a0"
        "#997e95"
        "#879493"
        "#a8a7a2"
      ];
      colors = {
        inherit (tui) accent;
        muted = tui.subtext0;
        dim = tui.overlay0;
        working = tui.yellow;
        blocked = tui.red;
        done = tui.blue;
        idle = tui.green;
      };
    };

    appSettings = json.generate "herdr-app-settings.json" {
      theme = "guts";
      font = "PlemolJP Console NF";
      font_size = 24;
      layouts.main.sidebar_button = "hide";
    };
  in {
    xdg.configFile."herdr-app/keys.json" = {
      source = json.generate "herdr-app-keys.json" appKeys;
      force = true;
    };
    xdg.configFile."herdr-app/themes/guts.json".source = json.generate "herdr-app-guts.json" appTheme;

    # The app saves zoom and the Settings screen into the same file.
    home.activation.herdrAppSettings = lib.hm.dag.entryAfter ["writeBoundary"] ''
      if [[ ! -v DRY_RUN ]]; then (
        path="${config.xdg.configHome}/herdr-app/settings.json"
        mkdir -p "''${path%/*}"
        current=/dev/null
        if [[ -e "$path" ]]; then current="$path"; fi
        temporary=$(mktemp "$path.XXXXXX")
        trap 'rm -f "$temporary"' EXIT
        ${lib.getExe pkgs.jq} -s 'reduce .[] as $s ({}; . * $s)' "$current" ${appSettings} > "$temporary"
        if ! cmp -s "$temporary" "$path"; then mv -T "$temporary" "$path"; fi
      ); fi
    '';

    home.packages = [
      pkgs.llm-agents.herdr-app
      pkgs.llm-agents.herdr-core
    ];
  };
}
