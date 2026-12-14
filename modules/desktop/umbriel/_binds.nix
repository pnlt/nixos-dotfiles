{
  config,
  pkgs,
  lib,
  ...
}: let
  umbriel = lib.getExe config.programs.umbriel.package;
  noctalia = lib.getExe config.programs.noctalia.package;
  ghostty = lib.getExe config.programs.ghostty.package;
  luciole = lib.getExe config.programs.luciole.package;
  hex = lib.getExe config.programs.hex.package;
  jq = lib.getExe pkgs.jq;
  wpctl = lib.getExe' pkgs.wireplumber "wpctl";
  windowAudio = "${lib.getExe pkgs.hyprstfu} -umbriel ${umbriel}";

  closeColumn = pkgs.writeShellScript "umbriel-close-column" ''
    set -o pipefail
    focused="$(${umbriel} focused-window --json)" || exit 0
    ids="$(${umbriel} windows --json | ${jq} -r --argjson focused "$focused" '
      def same_column:
        .workspace == $focused.workspace and .output == $focused.output
        and .column == $focused.column;

      select(($focused.column | type) == "number" and $focused.column >= 0
        and $focused.workspace != "" and $focused.output != "" and $focused.id != "")
      | select(any(.[]; .id == $focused.id and same_column))
      | .[] | select(same_column)
      | .id | strings | select(length > 0)
    ')" || exit 1
    [ -n "$ids" ] || exit 0

    while IFS= read -r id; do
      ${umbriel} msg window-close "$id"
    done <<< "$ids"
  '';

  # Focus a parked ghostty window on its named workspace, or create and launch it there.
  parkedTerminal = {
    name,
    class,
    workspace,
    args,
  }:
    toString (pkgs.writeShellScript "umbriel-parked-${name}" ''
      id="$(${umbriel} windows --json | ${jq} -r --arg cls ${lib.escapeShellArg class} '.[] | select(.app_id == $cls) | .id' | head -n1)"
      if [ -n "$id" ]; then
        exec ${umbriel} msg window-focus "$id"
      fi
      ${umbriel} msg workspace-switch ${lib.escapeShellArg workspace} --create
      exec ${umbriel} msg spawn "${ghostty} --class=${class} ${args}"
    '');

  devTerminal = parkedTerminal {
    name = "dev-terminal";
    class = "dev.terminal";
    workspace = "dev";
    args = "--working-directory=${config.home.homeDirectory}/nixos-dotfiles";
  };

  driftPlayer = parkedTerminal {
    name = "drift";
    class = "ghostty.drift";
    workspace = "music";
    args = "-e ${lib.getExe pkgs.drift}";
  };

  toggleWsTransition = toString (pkgs.writeShellScript "umbriel-toggle-ws-transition" ''
    if [ "$(${umbriel} config get animation.workspaces.style)" = "reveal" ]; then
      ${umbriel} config set animation.workspaces.style '"slide"'
      ${umbriel} config set animation.workspaces.effect '""'
      ${umbriel} config set animation.workspaces.curve '"snappy"'
      ${umbriel} config set animation.workspaces.duration_ms 200
    else
      ${umbriel} config unset animation.workspaces.style
      ${umbriel} config unset animation.workspaces.effect
      ${umbriel} config unset animation.workspaces.curve
      ${umbriel} config unset animation.workspaces.duration_ms
    fi
  '');

  wsNames = ["♥" "♦" "♠" "♣" "♛" "♜" "☾" "♪" "♫"];
  wsFocusBinds = builtins.listToAttrs (lib.imap1 (i: name: {
      name = "Mod+${toString i}";
      value = "workspace-switch ${name} --create";
    })
    wsNames);
  wsMoveBinds = builtins.listToAttrs (lib.imap1 (i: name: {
      name = "Mod+Alt+${toString i}";
      value = "window-move-to-workspace ${name} --create";
    })
    wsNames);
  wsColumnMoveBinds = builtins.listToAttrs (lib.imap1 (i: name: {
      name = "Mod+Ctrl+Shift+${toString i}";
      value = "column-move-to-workspace ${name} --create";
    })
    wsNames);
in
  wsFocusBinds
  // wsMoveBinds
  // wsColumnMoveBinds
  // {
    "Mod+Return" = {
      action = "spawn ${ghostty}";
      repeat = false;
    };
    "Mod+Alt+Return" = {
      action = "spawn ${devTerminal}";
      repeat = false;
    };
    "Mod+Shift+M" = {
      action = "spawn ${driftPlayer}";
      repeat = false;
    };
    "Mod+A" = "scratchpad-toggle herdr";
    "Mod+S" = "scratchpad-toggle tmux";
    "Mod+Shift+B" = {
      action = "spawn systemctl --user restart noctalia.service";
      repeat = false;
    };
    "Mod+N" = {
      action = "spawn ${noctalia} msg panel-toggle control-center notifications";
      repeat = false;
    };
    "Ctrl+Shift+Escape" = {
      action = "spawn ${ghostty} --class=ghostty.btop -e btop";
      repeat = false;
    };

    "Mod+Space" = {
      action = "spawn ${noctalia} msg panel-toggle launcher";
      repeat = false;
    };
    "Mod+D" = {
      action = "spawn ${noctalia} msg dock-toggle";
      repeat = false;
    };
    "Mod+Escape" = {
      action = "spawn ${noctalia} msg panel-toggle session";
      repeat = false;
    };
    "Mod+Alt+V" = {
      action = "spawn ${noctalia} msg panel-toggle clipboard";
      repeat = false;
    };
    "Mod+Shift+W" = {
      action = "spawn kwepaperpicker toggle";
      repeat = false;
    };
    "Mod+Ctrl+W" = {
      action = "spawn kwepaperpicker wallhaven";
      repeat = false;
    };
    "Alt+Space" = {
      action = "spawn ${hex} dictation toggle";
      repeat = false;
    };
    "Mod+Shift+Space" = {
      action = "spawn fcitx5-remote -t";
      repeat = false;
    };

    "Mod+Shift+S" = {
      action = "spawn ${noctalia} msg screenshot-region";
      repeat = false;
    };
    "Mod+Print" = {
      action = "spawn ${noctalia} msg screenshot-window";
      repeat = false;
    };
    "Print" = {
      action = "spawn ${noctalia} msg screenshot-fullscreen";
      repeat = false;
    };

    "Mod+E" = {
      action = "spawn ${luciole}";
      repeat = false;
    };
    "Mod+Z" = {
      action = "spawn zen-beta";
      repeat = false;
    };

    "XF86Launch3" = {
      action = "spawn ${noctalia} msg media toggle";
      allow_when_locked = true;
      repeat = false;
    };
    "XF86AudioLowerVolume" = {
      action = "spawn ${noctalia} msg volume-down 3";
      allow_when_locked = true;
    };
    "XF86AudioRaiseVolume" = {
      action = "spawn ${noctalia} msg volume-up 3";
      allow_when_locked = true;
    };
    "Mod+XF86AudioRaiseVolume" = "spawn ${wpctl} set-volume -l 1.5 @DEFAULT_AUDIO_SINK@ 3%+";
    "XF86AudioMute" = {
      action = "spawn ${noctalia} msg volume-mute";
      allow_when_locked = true;
      repeat = false;
    };
    "Mod+F10" = {
      action = "spawn ${windowAudio}";
      repeat = false;
    };
    "Mod+Ctrl+F10" = {
      action = "spawn ${windowAudio} -mute-all";
      repeat = false;
    };
    "Mod+Shift+F10" = {
      action = "spawn ${lib.getExe pkgs.hyprstfu} -unmute-all";
      repeat = false;
    };
    "Mod+F11" = {
      action = "spawn ${windowAudio} -volume 5-";
      repeat = false;
    };
    "Mod+F12" = {
      action = "spawn ${windowAudio} -volume 5+";
      repeat = false;
    };
    "XF86AudioMicMute" = {
      action = "spawn ${noctalia} msg mic-mute";
      allow_when_locked = true;
      repeat = false;
    };

    "Mod+Q" = "window-close";
    "Mod+Shift+Q" = {
      action = "spawn ${closeColumn}";
      repeat = false;
    };
    "Mod+O" = "overview-toggle";
    "Mod+Shift+O" = {
      action = "overview-toggle spread";
      repeat = false;
    };

    "Mod+H" = "window-focus-left";
    "Mod+J" = "window-focus-or-workspace-down";
    "Mod+K" = "window-focus-or-workspace-up";
    "Mod+L" = "window-focus-right";

    "Mod+Alt+H" = "column-move-left";
    "Mod+Alt+J" = "window-move-down";
    "Mod+Alt+K" = "window-move-up";
    "Mod+Alt+L" = "column-move-right";

    "Mod+Shift+J" = "window-move-to-workspace-next";
    "Mod+Shift+K" = "window-move-to-workspace-previous";
    "Mod+Ctrl+Shift+J" = "column-move-to-workspace-next";
    "Mod+Ctrl+Shift+K" = "column-move-to-workspace-previous";

    "Mod+Left" = "window-focus-left";
    "Mod+Right" = "window-focus-right";
    "Mod+Up" = "window-focus-up";
    "Mod+Down" = "window-focus-down";

    "Mod+Shift+H" = "output-focus-left";
    "Mod+Shift+L" = "output-focus-right";
    "Mod+Ctrl+H" = "column-move-to-output-left";
    "Mod+Ctrl+L" = "column-move-to-output-right";

    "Mod+Comma" = "window-consume-or-expel-left";
    "Mod+Period" = "window-consume-or-expel-right";

    "Mod+R" = "window-cycle-primary-extent";
    "Mod+M" = "window-toggle-maximize";
    "Mod+Alt+M" = "window-toggle-maximize-to-edges";
    "Mod+F" = "window-toggle-fullscreen";
    "Mod+C" = "column-center";
    "Mod+Minus" = "window-modify-primary-extent -0.1";
    "Mod+Equal" = "window-modify-primary-extent +0.1";
    "Mod+Alt+Minus" = "window-modify-secondary-extent -0.1";
    "Mod+Alt+Equal" = "window-modify-secondary-extent +0.1";
    "Mod+T" = "window-toggle-floating";
    "Mod+W" = "column-toggle-tabbed";
    "Mod+Tab" = "column-focus-tab-next";

    "Mod+WheelDown" = {
      action = "workspace-next";
      cooldown_ms = 120;
    };
    "Mod+WheelUp" = {
      action = "workspace-previous";
      cooldown_ms = 120;
    };
    "Mod+Shift+WheelUp" = "layout-scroll-left";
    "Mod+Shift+WheelDown" = "layout-scroll-right";
    "Mod+MouseMiddle" = "layout-scroll-drag";
    "Mod+bracketleft" = "layout-scroll-left";
    "Mod+bracketright" = "layout-scroll-right";

    "Mod+Shift+E" = {
      action = "effect-border-cycle audio_borders";
      repeat = false;
    };
    "Mod+Ctrl+E" = {
      action = "effect-border-toggle";
      repeat = false;
    };
    "Mod+Shift+C" = {
      action = "effect-cursor-cycle cursor_fx";
      repeat = false;
    };
    "Mod+Ctrl+C" = {
      action = "effect-cursor-toggle";
      repeat = false;
    };
    "Mod+Ctrl+T" = {
      action = "spawn ${toggleWsTransition}";
      repeat = false;
    };

    "Mod+Shift+R" = {
      action = "config-reload";
      repeat = false;
    };
  }
