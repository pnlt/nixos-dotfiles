{inputs, ...}: {
  flake.modules.homeManager.desktop = args @ {
    config,
    pkgs,
    lib,
    ...
  }: let
    herdrHub = toString (pkgs.writeShellScript "umbriel-ghostty-herdr-hub" ''
      exec ${lib.getExe config.programs.ghostty.package} --class=ghostty.herdr \
        --keybind=clear \
        --keybind=super+shift+c=copy_to_clipboard \
        --keybind=super+shift+v=paste_from_clipboard \
        --keybind=ctrl+shift+v=paste_from_clipboard \
        '--keybind=shift+enter=text:\x1b\r' \
        -e ${lib.getExe pkgs.herdr} --session hub
    '');

    tmuxDrop = "${lib.getExe config.programs.ghostty.package} --class=ghostty.tmux -e ${pkgs.writeShellScript "umbriel-tmux-drop" ''
      export TMUX_TMPDIR="$XDG_RUNTIME_DIR"
      exec ${lib.getExe pkgs.tmux} new-session -A -s drop
    ''}";

    floatingDialog = appId: {
      match.app_id = "^${lib.escapeRegex appId}$";
      default_floating = true;
      default_floating_size = {
        width = 0.45;
        height = 0.45;
      };
    };
  in {
    imports = [inputs.umbriel.homeModules.default];

    # Expose full community shader pack + custom Cursor Pro rhombus shader under ~/.config/umbriel/shaders/.
    xdg.configFile."umbriel/shaders/community".source = inputs.community-umbriel-shaders;
    xdg.configFile."umbriel/shaders/cursor-pro.glsl".source = ./cursor-pro.glsl;

    programs.umbriel = {
      enable = true;

      settings = {
        include = {
          files = [
            "${config.programs.umbriel.package}/share/umbriel/effects/border/audio/effect.toml"
            "shaders/community/border/spectrum/effect.toml"
            "shaders/community/border/oscilloscope/effect.toml"
            "shaders/community/border/accent-pulse/effect.toml"
            "shaders/community/border/accent-runner/effect.toml"
            "shaders/community/border/dual-orbit/effect.toml"
            "shaders/community/border/singularity-ring/effect.toml"
            "shaders/community/cursor/starlight/effect.toml"
            "shaders/community/animation/workspace-glitch-phase/effect.toml"
          ];
          optional.files = [
            "noctalia.toml"
          ];
        };

        effects = {
          border = "dual-orbit";
          cursor = "cursor-pro";
          max_fps = 60;
          in_capture = false;
          preset."cursor-pro" = {
            kind = "cursor";
            shader = "shaders/cursor-pro.glsl";
            palette = true;
            radius = 56;
          };
          pool = {
            audio_borders = {
              kind = "border";
              choose = ["dual-orbit" "accent-runner" "singularity-ring" "accent-pulse" "spectrum" "oscilloscope" "audio"];
              selection = "round_robin";
            };
            cursor_fx = {
              kind = "cursor";
              choose = ["cursor-pro" "cursor.starlight"];
              selection = "round_robin";
            };
          };
        };

        general = {
          mod_key = "Super";
          xwayland = true;
          # Sharp XWayland apps (Unity, Steam) on scaled 1.25 DP-2; mirrors Hyprland force_zero_scaling.
          xwayland_native_resolution = true;
          xwayland_primary_output = "DP-2";
          focus_on_activate = false;
          show_cheatsheet = false;
          autostart = [
            "${pkgs.easyeffects}/bin/easyeffects --gapplication-service"
            "fcitx5 -d --replace"
            "${lib.getExe inputs.kwepaperpicker.packages.${pkgs.stdenv.hostPlatform.system}.default}"
          ];
        };

        layout = {
          mode = "scrolling";
          gap = 8;
          extent_presets = [0.333 0.5 0.667 1.0];
          scrolling = {
            default_extent_fraction = 0.5;
            center_underfull_strip = false;
            center_focused = "on_overflow";
          };
        };

        colors = {
          background = "#141419FF";
          text_primary = "#E8E8EAFF";
          text_muted = "#ADBAD5FF";
          accent_primary = "#83AAFFFF";
          accent_secondary = "#07AEE5FF";
          warning = "#F5C96BFF";
          error = "#F7768EFF";
          border = {
            focused = "#83AAFFCC";
            unfocused = "#595959AA";
          };
        };

        appearance = {
          prefer_no_csd = true;
          border_width = 2;
          corner_radius = 12;
          opaque_fullscreen = true;
          blur = {
            enabled = true;
            optimized = true;
            passes = 2;
            radius = 5;
          };
          shadow = {
            enabled = true;
            softness = 6;
            offset_x = 0;
            offset_y = 2;
          };
        };

        animation = {
          enabled = true;
          windows_in = {
            enabled = true;
            curve = "spring:1,1100";
            style = "popin";
            scale = 0.85;
          };
          windows_out = {
            enabled = true;
            curve = "spring:1,1500";
            style = "popin";
            scale = 0.85;
          };
          windows_move = {
            enabled = true;
            curve = "spring:1,1000";
          };
          windows_resize = {
            enabled = true;
            curve = "spring:1,1100";
          };
          windows_opacity = {
            enabled = true;
            curve = "spring:1,1100";
          };
          workspaces = {
            enabled = true;
            style = "reveal";
            effect = "workspace-glitch-phase";
            duration_ms = 260;
            curve = "easeout";
          };
          overview = {
            enabled = true;
            curve = "spring:0.9,1100";
            workspace_curve = "spring:0.92,1200";
          };
          scratchpad = {
            enabled = true;
            curve = "spring:1,1100";
            dim = 0.5;
            blur = false;
          };
          border = {
            enabled = true;
            curve = "spring:1,1100";
          };
          dim_unfocused = {
            enabled = true;
            dim = 0.12;
          };
          layers.enabled = false;
          windows_drag = {
            physics = true;
            stiffness = 48.0;
            damping = 7.5;
            coupling = 110.0;
            pointer_response = 1.8;
            max_displacement_px = 180.0;
            settle_after_pause_s = 0.25;
          };
        };

        input = {
          middle_click_paste = false;
          keyboard = {
            layout = "us";
            numlock_toggle = true;
            repeat_delay = 200;
            repeat_rate = 25;
          };
          mouse.accel_profile = "flat";
          focus.follows_mouse = "sloppy";
          cursor = {
            hide_when_typing = true;
            hide_timeout_ms = 2000;
            follows_focus = false;
          };
        };

        output = {
          "DP-2" = {
            mode = "2560x1440@200";
            position = [0 0];
            scale = 1.25;
            focus_at_startup = true;
            hdr = "off";
            vrr = "disabled";
            direct_scanout = true;
            workspaces = ["♥" "♦" "♠"];
          };
          "HDMI-A-1" = {
            mode = "1920x1080@74.97";
            position = [2048 0];
            scale = 1.0;
            transform = "90";
            workspaces = ["♩"];
          };
        };

        workspaces.back_and_forth = true;

        overview = {
          zoom = 0.55;
          background_blur = true;
          workspace_wallpaper = true;
          shortcuts = true;
          shortcut_keys = "1234567890";
          titles = true;
          close_buttons = true;
          spread = {
            all_workspaces = true;
            all_outputs = true;
          };
        };

        workspace =
          lib.imap1 (i: name: {
            inherit name;
            home_output = "DP-2";
            persistent = false;
            order = i + 3;
          }) ["♣" "♛" "♜" "☾" "♪" "♫"]
          ++ [
            {
              name = "dev";
              home_output = "DP-2";
              persistent = false;
            }
            {
              name = "music";
              home_output = "HDMI-A-1";
              persistent = false;
            }
          ];

        scratchpad = [
          {
            name = "herdr";
            spawn_when_empty = herdrHub;
            hide_when_empty = true;
          }
          {
            name = "tmux";
            spawn_when_empty = tmuxDrop;
            hide_when_empty = true;
          }
        ];

        window_rule =
          [
            {
              blur = true;
              blur_optimized = true;
            }
            {
              match.is_alone = true;
              default_maximize = true;
            }
            {
              match.app_id = "^kiln$";
              default_floating = true;
              default_floating_size_px = {
                width = 960;
                height = 640;
              };
            }
            {
              match.app_id = "^dev\\.noctalia\\.Noctalia$";
              default_floating = true;
              default_floating_size_px = {
                width = 1020;
                height = 860;
              };
            }
            {
              match.app_id = "^(zen-beta|calibre-gui)$";
              default_scrolling_extent = 1.0;
            }
            {
              match = {
                app_id = "^zen-beta$";
                is_focused = true;
              };
              opacity = 0.9;
            }
            {
              match = {
                app_id = "^zen-beta$";
                title = "^Little Zen$";
              };
              default_floating = true;
            }
            {
              match.title = "^(Picture in picture|Picture-in-Picture)$";
              default_floating = true;
              default_pinned = true;
              default_focused = false;
              default_floating_size_px = {
                width = 640;
                height = 360;
              };
            }
            {
              match.title = ".*Extension.*Bitwarden.*";
              default_floating = true;
            }
            {
              match.app_id = "^Emulator$";
              opacity = 1.0;
            }
            {
              match.title = "^Android Emulator -";
              default_floating = true;
            }
            {
              match.app_id = "^ghostty\\.btop$";
              default_floating = true;
              default_floating_size = {
                width = 0.95;
                height = 0.8;
              };
            }
            {
              match.app_id = "^dev\\.terminal$";
              default_workspace = "dev";
              default_scrolling_extent = 1.0;
            }
            {
              match.app_id = "^ghostty\\.drift$";
              default_workspace = "music";
              default_scrolling_extent = 1.0;
              border_effect_unfocused = true;
            }
            {
              match.app_id = "^ghostty\\.herdr$";
              default_scratchpad = "herdr";
              default_floating = true;
              default_floating_size_px = {
                width = 1800;
                height = 1000;
              };
            }
            {
              match.app_id = "^ghostty\\.tmux$";
              default_scratchpad = "tmux";
              default_floating = true;
              default_floating_size_px = {
                width = 1280;
                height = 720;
              };
            }
            {
              match.app_id = "^steam_app_[0-9]+$";
              confine_pointer = true;
              border_effect = "off";
            }
            {
              match = {
                app_id = "^(zenity|org\\.gnome\\.Zenity)$";
                title = "^Copy color to Clipboard$";
              };
              default_floating = true;
            }
          ]
          ++ map floatingDialog [
            "confirm"
            "pavucontrol"
            "org.pulseaudio.pavucontrol"
            "nm-connection-editor"
            "org.gnome.PowerStats"
            "cpupower"
            "easyeffects"
            "Hello"
            "xdg-desktop-portal-gtk"
            "ghostty_journalctl"
            "brave-keep"
          ];

        keybinds = import ./_binds.nix args;
      };
    };
  };
}
