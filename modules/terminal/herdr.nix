{...}: {
  flake.modules.homeManager.terminal = {
    config,
    pkgs,
    lib,
    ...
  }: let
    herdr = lib.getExe config.programs.herdr.package;

    # Stopgap: own plugins.json declaratively until the herdr module exposes a
    # native `plugins` option. importTOML reads each manifest at eval time (IFD).
    plugins = [
      pkgs.herdr-autoname
      pkgs.herdr-pluck
      pkgs.herdr-radar
      pkgs.herdr-recall
      pkgs.herdr-sesh
      pkgs.herdr-tmux-bridge
    ];

    pluginEntry = pkg: let
      manifest = builtins.fromTOML (builtins.unsafeDiscardStringContext (builtins.readFile "${pkg}/herdr-plugin.toml"));
    in {
      plugin_id = manifest.id;
      name = manifest.name;
      version = manifest.version;
      min_herdr_version = manifest.min_herdr_version or "";
      manifest_path = "${pkg}/herdr-plugin.toml";
      plugin_root = "${pkg}";
      enabled = true;
      source.kind = "local";
    };

    pluginRegistry = pkgs.writeText "herdr-plugins.json" (
      builtins.toJSON (map pluginEntry plugins)
    );

    radar = (lib.importTOML "${pkgs.herdr-radar}/share/herdr-radar/managed.toml").ui;
    ownerCell = {
      token = "$owner";
      fg = "#9ccfd8";
    };
    withOwner = map (lib.concatMap (cell:
      [cell]
      ++ lib.optional (builtins.isAttrs cell && cell.token == "$group_stale") ownerCell
      ++ lib.optional (builtins.isAttrs cell && cell.token == "$logo_stale") (iconCell // {token = "$tech";})));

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
      out = lib.concatMap (cell:
        if !builtins.isAttrs cell
        then [cell]
        else if cell.token == "$space_label"
        then [iconCell cell]
        else lib.optional (cell.token != "$space_working_kimchi") cell)
      row;
    in
      assert lib.assertMsg (builtins.length out <= 16) "herdr drops the whole config past 16 tokens per row"; out);

    fork = pkgs.writeShellApplication {
      name = "herdr-fork";
      runtimeInputs = [config.programs.herdr.package pkgs.jq];
      text = ''
        pane=$(herdr pane get "$HERDR_ACTIVE_PANE_ID" | jq -c .result.pane)
        id=$(jq -r 'select(.agent == "claude") | .agent_session.value // empty' <<<"$pane")
        if [ -z "$id" ]; then
          herdr notification show "fork" --body "focused pane has no claude session"
          exit 0
        fi
        new=$(herdr pane split "$HERDR_ACTIVE_PANE_ID" --direction right --cwd "$(jq -r .cwd <<<"$pane")" --focus | jq -r .result.pane.pane_id)
        herdr pane run "$new" "claude --resume $id --fork-session"
      '';
    };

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
    programs.herdr = {
      enable = true;

      settings = {
        onboarding = false;
        update.version_check = false;

        # "terminal" keeps every background at Reset, which is what makes the
        # sidebar translucent — a named theme would paint panel_bg opaque. It also
        # collapses mauve, subtext0 and overlay0 onto the same ANSI gray, so the
        # branch, the space name and the muted rows all read alike. Pin the
        # foreground tokens to rose-pine and leave the backgrounds untouched.
        theme = {
          name = "terminal";

          custom = {
            accent = "#9ccfd8";
            overlay0 = "#6e6a86";
            overlay1 = "#908caa";
            subtext0 = "#908caa";
            mauve = "#c4a7e7";
            red = "#eb6f92";
            yellow = "#f6c177";
            green = "#31748f";
            teal = "#9ccfd8";
            blue = "#3e8fb0";
            peach = "#ebbcba";
          };
        };

        terminal.new_cwd = "follow";
        worktrees.directory = "~/.herdr/worktrees";
        session.resume_agents_on_restore = true;

        ui = {
          pane_gaps = false;
          sidebar_start_collapsed = true;
          sidebar_width = 20;
          sidebar_collapsed_mode = "hidden";
          hide_tab_bar_when_single_tab = true;
          agent_panel_sort = "spaces";
          sound.enabled = true;

          toast = {
            delivery = "system";
            delay_seconds = 1;
          };

          sidebar = lib.recursiveUpdate radar.sidebar {
            agents.rows = withOwner radar.sidebar.agents.rows ++ [["$last"]];
            agents.rows_by_agent = lib.mapAttrs (_: withOwner) radar.sidebar.agents.rows_by_agent;
            spaces.rows = withIcon radar.sidebar.spaces.rows;
          };

          tab_bar_right_separator = " · ";
          tab_bar_right = [
            {
              type = "command";
              command = ''cat "${config.xdg.stateHome}/herdr/plugins/hhdebb.herdr-radar/tabbar''${HERDR_SESSION:+-$HERDR_SESSION}.txt"'';
              interval_seconds = 6;
              timeout_seconds = 2;
            }
          ];
        };

        keys = {
          prefix = "ctrl+w";

          split_vertical = ["prefix+v" "prefix+percent" "prefix+|" "prefix+backtick"];
          split_horizontal = ["prefix+s" "prefix+double_quote" "prefix+minus" "prefix+slash"];
          settings = "prefix+shift+s";
          rename_tab = "prefix+comma";

          next_workspace = "prefix+tab";
          previous_workspace = "prefix+shift+tab";

          # Direct chords, no prefix: hold alt+shift and tap or hold h/j/k/l to
          # keep resizing. Keeps prefix+shift+h/j/k/l on the default pane swap.
          resize_pane_left = "alt+shift+h";
          resize_pane_down = "alt+shift+j";
          resize_pane_up = "alt+shift+k";
          resize_pane_right = "alt+shift+l";

          # prefix+e runs the close-other-panes command below.
          edit_scrollback = "";

          command = [
            {
              key = "prefix+alt+g";
              type = "pane";
              command = "lazygit";
              description = "lazygit";
            }
            {
              key = "prefix+alt+r";
              type = "popup";
              width = "80%";
              height = "60%";
              command = "${lib.getExe pkgs.herdr-recall} show | ${lib.getExe' pkgs.less "less"} -R";
              description = "what each pane was running";
            }
            {
              key = "prefix+p";
              type = "popup";
              width = "80%";
              height = "80%";
              command = "${lib.getExe pkgs.herdr-recall} park";
              description = "pause every agent, then pick what to start";
            }
            {
              key = "prefix+d";
              type = "popup";
              width = "90%";
              height = "85%";
              command = "${lib.getExe pkgs.herdr-turn} show";
              description = "what the focused agent changed since your last prompt";
            }
            {
              key = "prefix+f";
              type = "shell";
              command = lib.getExe fork;
              description = "fork the focused claude conversation into a split";
            }
            {
              key = "prefix+e";
              type = "shell";
              command = "${herdr} pane list | ${lib.getExe pkgs.jq} -r --arg t \"$HERDR_ACTIVE_TAB_ID\" --arg p \"$HERDR_ACTIVE_PANE_ID\" '.result.panes[] | select(.tab_id == $t and .pane_id != $p) | .pane_id' | ${pkgs.findutils}/bin/xargs -r -n1 ${herdr} pane close";
              description = "close other panes in tab";
            }
          ];
        };
      };
    };

    # Real file, not a symlink: herdr rewrites plugins.json under a lock.
    home.activation.herdrPluginRegistry = lib.hm.dag.entryAfter ["writeBoundary"] ''
      run install -Dm644 ${pluginRegistry} "$HOME/.config/herdr/plugins.json"
    '';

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

    xdg.configFile."herdr/config.toml".onChange = lib.mkForce ''
      if env -u HERDR_SOCKET_PATH ${herdr} --session hub status server | ${lib.getExe pkgs.gnugrep} -q '^status: running'; then
        env -u HERDR_SOCKET_PATH ${herdr} --session hub server reload-config || true
      fi
    '';

    # An override replaces the whole manifest; extend the bundled one so it
    # follows herdr bumps.
    xdg.configFile."herdr/agent-detection/claude.toml".text =
      builtins.readFile "${pkgs.herdr.src}/src/detect/manifests/claude.toml"
      + ''

        [[rules]]
        id = "blindfold_secret_prompt"
        state = "blocked"
        priority = 960
        region = "whole_recent"
        visible_blocker = true
        line_regex = [
          '(?i)the agent asks for [a-z_][a-z0-9_]*[\s│┃]*$',
          '(?i)\bfrom clipboard[\s│┃]*$',
        ]
      '';

    xdg.dataFile.fonts = {
      source = "${pkgs.herdr-radar}/share/fonts/truetype";
      recursive = true;
    };

    home.packages = [
      pkgs.herdr-recall
      pkgs.llm-agents.herdr-app
      pkgs.llm-agents.herdr-core
    ];

    programs.zsh.initContent = lib.mkAfter ''
      source ${pkgs.herdr-autoname}/shell/hook.zsh
      source ${pkgs.herdr-recall}/shell/hook.zsh

      # herdr relays kitty graphics (placeholders, shm) but answers XTVERSION as
      # itself, and Claude Code only trusts kitty or ghostty there.
      [[ -n "''${HERDR_ENV:-}" ]] && export CLAUDE_CODE_FORCE_TERMINAL_IMAGES=1
    '';
  };
}
