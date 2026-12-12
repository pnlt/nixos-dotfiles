{config, ...}: let
  inherit (config.meta) user;
in {
  flake.modules.nixos.desktop = {
    config,
    hmConfig,
    lib,
    pkgs,
    ...
  }: let
    cfg = config.services.displayManager.noctalia-greeter;
    stateDir = "/var/lib/noctalia-greeter";
    inherit (hmConfig.home) pointerCursor;
    inherit (hmConfig.programs.noctalia.settings) shell wallpaper;
    inherit (hmConfig.programs.umbriel.settings) output;
    soundtrackState = "${stateDir}/soundtrack-state";
    soundtracks = pkgs.writeText "noctalia-greeter-soundtracks.tsv" (
      lib.concatMapStrings ({
        file,
        title,
      }: "${stateDir}/${file}\t${title}\n") [
        {
          file = "soundtrack.wav";
          title = "Đuổi Kịp Nơi Em";
        }
        {
          file = "elaina-greeter.wav";
          title = "Elaina · Time Variation";
        }
        {
          file = "no-reason-greeter.wav";
          title = "No Reason";
        }
      ]
    );
    soundtrack = pkgs.writeShellScript "noctalia-greeter-soundtrack" ''
      playbackStatus="''${NOCTALIA_GREETER_PLAYBACK_STATUS:-}"
      player=
      stop_playback() {
        if [[ -n $player ]]; then
          kill "$player" 2>/dev/null || true
          wait "$player" 2>/dev/null || true
          player=
        fi
      }
      cleanup() {
        stop_playback
        if [[ -n $playbackStatus ]]; then
          rm -f -- "$playbackStatus"
        fi
      }
      trap 'exit 0' TERM
      trap cleanup EXIT

      # Cover the gap before setpriv armed the parent-death signal.
      [[ $PPID == "$1" ]] || exit 0

      tracks=()
      first=
      while IFS=$'\t' read -r file _; do
        tracks+=("$file")
        if [[ -z $first && -r $file ]]; then
          first=$file
        fi
      done < "${soundtracks}"
      [[ -n $first ]] || exit 0

      foreground() {
        local active
        IFS= read -r active < /sys/class/tty/tty0/active &&
          [[ $active == tty${toString config.services.greetd.settings.terminal.vt} ]]
      }
      current=
      wasPlaying=0
      pcmStatus=/proc/asound/Generic/pcm0p/sub0/status
      while true; do
        choice=0
        muted=0
        if [[ -r ${soundtrackState} ]]; then
          read -r choice muted < "${soundtrackState}" || true
        fi
        track=
        if [[ $muted != 1 ]] && foreground; then
          track=$first
          if [[ $choice =~ ^[0-9]$ && -r ''${tracks[$choice]} ]]; then
            track=''${tracks[$choice]}
          fi
        fi
        if [[ $track != "$current" ]]; then
          stop_playback
          current=$track
          if [[ -n $track ]]; then
            ${lib.getExe' pkgs.alsa-utils "aplay"} -q -D plughw:CARD=Generic,DEV=0 "$track" &
            player=$!
          fi
        fi
        if [[ -n $playbackStatus ]]; then
          playing=0
          if [[ -n $player && -r $pcmStatus ]] && {
            read -r _ pcmState
            read -r _ _ pcmOwner
            [[ $pcmState == RUNNING && $pcmOwner == "$player" ]]
          } < "$pcmStatus"; then
            playing=1
          fi
          if [[ $playing != "$wasPlaying" ]]; then
            printf '%s\n' "$playing" > "$playbackStatus"
            wasPlaying=$playing
          fi
        fi
        sleep 0.12
      done
    '';
    greeterSession = pkgs.writeShellScript "noctalia-greeter-with-soundtrack" ''
      export NOCTALIA_GREETER_SOUNDTRACKS=${soundtracks}
      export NOCTALIA_GREETER_SOUNDTRACK_STATE=${soundtrackState}
      if playbackStatus=$(${pkgs.coreutils}/bin/mktemp /tmp/noctalia-greeter-playback.XXXXXXXX); then
        export NOCTALIA_GREETER_PLAYBACK_STATUS="$playbackStatus"
      fi
      ${lib.getExe' pkgs.systemd "systemd-cat"} -t noctalia-greeter-soundtrack \
        ${lib.getExe' pkgs.util-linux "setpriv"} --pdeathsig TERM \
        ${soundtrack} "$$" &
      exec ${lib.getExe' cfg.package "noctalia-greeter-session"} ${lib.escapeShellArgs cfg.extraArgs}
    '';
    seed = (pkgs.formats.toml {}).generate "noctalia-greeter-first-login.toml" {
      appearance = {
        scheme = "Synced";
        theme_mode = "dark";
        inherit (shell) font_family corner_radius_scale;
        wallpaper = {
          path = "${./greeter-assets/lovequest.webp}";
          inherit (wallpaper) fill_mode;
        };
        palette = {
          primary = "#f2f0ee";
          on_primary = "#221e1c";
          secondary = "#f2f1ee";
          on_secondary = "#221e1c";
          tertiary = "#f2f1ee";
          on_tertiary = "#221e1c";
          error = "#fd4663";
          on_error = "#221e1c";
          surface = "#211e1c";
          on_surface = "#f3f2f2";
          surface_variant = "#2c2926";
          on_surface_variant = "#b5b2b0";
          outline = "#6d6862";
          shadow = "#211e1c";
          hover = "#a69f87";
          on_hover = "#000000";
        };
      };
      output.scales = "DP-2:${toString output."DP-2".scale}";
    };
  in {
    services.displayManager.noctalia-greeter = {
      enable = true;
      passwordlessSyncUsers = [user.alias];
      cursorTheme = {inherit (pointerCursor) name package;};

      settings = {
        user.default = user.alias;
        session.default = "Umbriel";
        cursor = {inherit (pointerCursor) size;};
        clock = {
          position = "top-center";
          date_format = "%a %d";
        };
        output = {
          name = "DP-2";
          refresh_rate = "DP-2:200";
        };
      };
    };

    services.greetd.settings.default_session.command = lib.mkIf cfg.enable (toString greeterSession);

    systemd.services.greetd.environment.XDG_DATA_DIRS = lib.mkIf cfg.enable "${config.services.displayManager.sessionData.desktops}/share";

    preservation.preserveAt."/persist".directories = lib.mkIf cfg.enable [
      {
        directory = stateDir;
        user = "greeter";
        group = "greeter";
        mode = "0750";
      }
    ];

    # Seed the first login. Subsequent appearance syncs own the mutable file.
    systemd.tmpfiles.settings."20-nyx-greeter" = lib.mkIf cfg.enable {
      "${stateDir}/sync.toml".C = {
        argument = toString seed;
        user = "greeter";
        group = "greeter";
        mode = "0640";
      };
      "/var/lib/AccountsService/users".d.mode = "0700";
      "/var/lib/AccountsService/users/${user.alias}".C = {
        argument = toString (pkgs.writeText "noctalia-greeter-account" ''
          [User]
          Icon=${./greeter-assets/doyeeun.png}
        '');
        mode = "0600";
      };
    };
  };
}
