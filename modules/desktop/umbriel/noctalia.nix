{inputs, ...}: {
  flake.modules.homeManager.desktop = {
    config,
    lib,
    pkgs,
    ...
  }: {
    imports = [inputs.noctalia.homeModules.default];

    home.packages = [
      inputs.kwepaperpicker.packages.${pkgs.stdenv.hostPlatform.system}.default
      pkgs.matugen
    ];

    programs.noctalia = {
      enable = true;
      systemd.enable = true;
      extraPackages = [
        pkgs.wireplumber
        pkgs.playerctl
      ];

      settings = {
        shell = {
          font_family = "IoskeleyMono Nerd Font Mono";
          corner_radius_scale = 1.15;
          polkit_agent = false;
          greeter_sync.auto_sync = true;
          telemetry_enabled = false;
          clipboard_enabled = true;
          avatar_path = "${config.home.homeDirectory}/.local/share/noctalia/icons/doyeeun-face.png";
          circular_avatar = true;
          umbriel_audio_provider_enabled = true;
          umbriel_overview_type_to_launch_enabled = true;
          umbriel_overview_close_on_launch_enabled = true;
          session.actions = [
            {
              action = "lock";
              shortcut = "1";
            }
            {
              action = "logout";
              shortcut = "2";
            }
            {
              action = "reboot_uefi";
              label = "BIOS";
              shortcut = "3";
            }
            {
              action = "reboot";
              shortcut = "4";
            }
            {
              action = "shutdown";
              shortcut = "5";
              variant = "destructive";
            }
          ];
          animation = {
            enabled = true;
            speed = 1.4;
          };
          panel = {
            transparency_mode = "glass";
            borders = true;
            border_color = "primary";
            border_width = 1.0;
            shadow = true;
          };
        };

        keybinds = {
          up = ["up" "ctrl+k"];
          down = ["down" "ctrl+j"];
        };

        audio = {
          spectrum_frame_rate = 60;
        };

        theme = {
          mode = "dark";
          source = "wallpaper";
          wallpaper_scheme = "muted";
          pure_black_dark = false;
          templates = {
            enable_builtin_templates = true;
            builtin_ids = ["umbriel" "luciole"];
          };
        };

        wallpaper = {
          enabled = true;
          fill_mode = "crop";
          transition_on_startup = false;
          directory = "${config.home.homeDirectory}/Pictures/lovequest";
          default.path = "${config.home.homeDirectory}/Pictures/lovequest/lovequest-v4-ensemble-chaeah.png";
        };

        bar.main = {
          layer = "top";
          position = "top";
          thickness = 40;
          background_opacity = 0.0;
          compositor_blur = false;
          radius = 0;
          margin_ends = 18;
          margin_edge = 8;
          padding = 4;
          widget_spacing = 10;
          shadow = false;
          contact_shadow = true;
          reserve_space = true;
          capsule = false;
          dead_zone.click_through = true;

          start = ["launcher" "workspaces" "taskbar" "active_window"];
          center = ["clock" "audio_visualizer"];
          end = ["tray" "cpu" "ram" "volume" "notifications" "control-center"];

          capsule_group = [
            {
              id = "identity";
              enabled = true;
              members = ["launcher" "workspaces"];
              fill = "surface_container";
              border = "primary";
              border_width = 1.0;
              opacity = 0.62;
              radius = 18.0;
              padding = 10.0;
              widget_spacing = 8;
            }
            {
              id = "window";
              enabled = true;
              members = ["taskbar" "active_window"];
              fill = "surface_container";
              border = "outline_variant";
              border_width = 1.0;
              opacity = 0.56;
              radius = 18.0;
              padding = 12.0;
              widget_spacing = 6;
            }
            {
              id = "pulse";
              enabled = true;
              members = ["clock" "audio_visualizer"];
              fill = "surface_container_high";
              border = "primary";
              border_width = 1.0;
              opacity = 0.72;
              radius = 18.0;
              padding = 14.0;
              widget_spacing = 10;
            }
            {
              id = "telemetry";
              enabled = true;
              members = ["tray" "cpu" "ram"];
              fill = "surface_container";
              border = "outline_variant";
              border_width = 1.0;
              opacity = 0.58;
              radius = 18.0;
              padding = 10.0;
              widget_spacing = 8;
              accordion = true;
            }
            {
              id = "controls";
              enabled = true;
              members = ["volume" "notifications" "control-center"];
              fill = "surface_container";
              border = "primary";
              border_width = 1.0;
              opacity = 0.64;
              radius = 18.0;
              padding = 10.0;
              widget_spacing = 8;
            }
          ];
        };

        widget = {
          launcher = {
            custom_image = "${config.home.homeDirectory}/.local/share/noctalia/icons/doyeeun-circle.png";
            custom_image_colorize = false;
            scale = 1.2;
          };
          workspaces = {
            show_labels = true;
            label_source = "name";
            style = "regular";
            hide_when_empty = false;
            pill_scale = 0.88;
            font_scale = 1.55;
            active_pill_size = 1.45;
            inactive_pill_size = 1.0;
            focused_color = "primary";
            occupied_color = "#ffffff18";
            empty_color = "#00000000";
          };
          active_window = {
            display = "icon_and_text";
            icon_size = 18;
            max_length = 220;
            title_scroll = "on_hover";
            show_empty_label = false;
          };
          clock = {
            format = "{:%H:%M}  ·  {:%a %d}";
            font_weight = 700;
          };
          cpu = {
            type = "sysmon";
            stat = "cpu_usage";
          };
          ram = {
            type = "sysmon";
            stat = "ram_pct";
          };
        };

        notification = {
          enable_daemon = true;
          layer = "top";
          background_opacity = 0.78;
          border = true;
          border_color = "primary";
          border_width = 1;
        };

        osd = {
          position = "top_right";
          hide_delay_ms = 1200;
          background_opacity = 0.78;
          border = true;
          border_color = "primary";
          border_width = 1;
        };

        dock = {
          enabled = false;
          layer = "overlay";
          reserve_space = false;
          background_opacity = 0.0;
          compositor_blur = false;
          shadow = false;
          show_dots = true;
          launcher_position = "start";
          launcher_custom_image = "${pkgs.scribbled-icons}/share/icons/Scribbled/512x512/apps/noctalia.png";
          pinned = [
            "dev.noctalia.luciole"
            "com.mitchellh.ghostty"
            "zen-beta"
            "helium"
            "discord"
            "com.obsproject.Studio"
            "steam"
          ];
        };
        desktop_widgets.enabled = false;
        calendar.enabled = false;
        weather.enabled = false;
      };
    };

    # Scope Noctalia strictly to Umbriel sessions so Hyprland keeps Quickshell.
    systemd.user.services.noctalia = {
      Unit = {
        PartOf = lib.mkForce ["umbriel-session.target"];
        After = lib.mkForce ["umbriel-session.target"];
      };
      Install.WantedBy = lib.mkForce ["umbriel-session.target"];
    };
  };
}
