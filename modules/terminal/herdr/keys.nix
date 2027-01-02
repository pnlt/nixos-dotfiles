{...}: {
  flake.modules.homeManager.terminal = {
    config,
    pkgs,
    lib,
    ...
  }: let
    herdr = lib.getExe config.programs.herdr.package;
  in {
    programs.herdr.settings.keys = {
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
          command = "${lib.getExe pkgs.herdr-freezer} show | ${lib.getExe' pkgs.less "less"} -R";
          description = "what each pane was running";
        }
        {
          key = "prefix+p";
          type = "popup";
          width = "80%";
          height = "80%";
          command = "${lib.getExe pkgs.herdr-freezer} pick";
          description = "freeze or thaw spaces";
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
          key = "prefix+e";
          type = "shell";
          command = "${herdr} pane list | ${lib.getExe pkgs.jq} -r --arg t \"$HERDR_ACTIVE_TAB_ID\" --arg p \"$HERDR_ACTIVE_PANE_ID\" '.result.panes[] | select(.tab_id == $t and .pane_id != $p) | .pane_id' | ${pkgs.findutils}/bin/xargs -r -n1 ${herdr} pane close";
          description = "close other panes in tab";
        }
      ];
    };
  };
}
