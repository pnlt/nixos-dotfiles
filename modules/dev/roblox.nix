{...}: {
  flake.modules.homeManager.dev = {
    pkgs,
    nixosConfig,
    ...
  }: let
    browser = pkgs.writeShellScript "studio-browser" ''
      exec /run/current-system/sw/bin/helium --user-data-dir="''${XDG_STATE_HOME:-$HOME/.local/state}/studio-helium" "$@"
    '';
    rojoPlugin = pkgs.fetchurl {
      url = "https://github.com/rojo-rbx/rojo/releases/download/v7.7.1/Rojo.rbxm";
      hash = "sha256-UKjYPbh96rTWX9YQDrdDlt4jI1WxronGQQNdAsSdtvQ=";
    };
    studioMcp = pkgs.writeShellApplication {
      name = "studio-mcp";
      runtimeInputs = with pkgs; [coreutils gnugrep procps util-linux];
      text = builtins.readFile ./studio-mcp.sh;
    };
    agyStudio = pkgs.writeShellApplication {
      name = "agy-studio";
      runtimeInputs = [pkgs.coreutils];
      runtimeEnv.studioMcp = "${studioMcp}/bin/studio-mcp";
      text = builtins.readFile ./agy-studio.sh;
    };
    studioMcpConfig = pkgs.writeText "studio-mcp.json" (builtins.toJSON {
      mcpServers.roblox-studio.command = "${studioMcp}/bin/studio-mcp";
    });
    claudeStudio = pkgs.writeShellApplication {
      name = "claude-studio";
      text = ''
        ${studioMcp}/bin/studio-mcp --check
        exec claude --mcp-config=${studioMcpConfig} "$@"
      '';
    };
    launcher = pkgs.writeShellApplication {
      name = "vinegar";
      runtimeInputs =
        [nixosConfig.systemd.package]
        ++ (with pkgs; [bash coreutils gawk gnugrep gnused iproute2 slirp4netns socat util-linux wireguard-tools]);
      runtimeEnv = {
        inherit rojoPlugin;
        profile = nixosConfig.sops.secrets."wireguard/roblox.conf".path;
        studio = "${pkgs.vinegar}/bin/vinegar";
        studioBrowser = browser;
      };
      text = builtins.readFile ../network/vinegar-wireguard.sh;
    };
  in {
    home.packages = [
      agyStudio
      claudeStudio
      (pkgs.symlinkJoin {
        name = "vinegar-proton";
        paths = [launcher pkgs.vinegar];
      })
    ];
    xdg.mimeApps.defaultApplications."x-scheme-handler/roblox-studio-auth" = ["org.vinegarhq.Vinegar.desktop"];
    xdg.desktopEntries.studio-helium = {
      name = "Helium (Studio login)";
      exec = "${browser} %u";
      noDisplay = true;
      mimeType = ["x-scheme-handler/https" "x-scheme-handler/http"];
    };
    xdg.desktopEntries.roblox-browser = {
      name = "Roblox Browser";
      comment = "Roblox Creator Hub through the WireGuard tunnel";
      exec = "${launcher}/bin/vinegar browser";
      icon = "org.vinegarhq.Vinegar.studio";
      categories = ["Network" "WebBrowser"];
    };
    xdg.configFile."studio/mimeapps.list".text = ''
      [Default Applications]
      x-scheme-handler/https=studio-helium.desktop
      x-scheme-handler/http=studio-helium.desktop
      x-scheme-handler/roblox-studio-auth=org.vinegarhq.Vinegar.desktop
    '';
  };
}
