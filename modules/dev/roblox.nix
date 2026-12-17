{...}: {
  flake.modules.homeManager.dev = {
    pkgs,
    nixosConfig,
    ...
  }: let
    browser = pkgs.writeShellScript "studio-browser" ''
      exec /run/current-system/sw/bin/helium --user-data-dir="$XDG_RUNTIME_DIR/studio-helium" "$@"
    '';
    launcher = pkgs.writeShellApplication {
      name = "vinegar";
      runtimeInputs = with pkgs; [bash coreutils gawk gnugrep gnused iproute2 slirp4netns socat util-linux wireguard-tools];
      runtimeEnv = {
        profile = nixosConfig.sops.secrets."wireguard/roblox.conf".path;
        studio = "${pkgs.vinegar}/bin/vinegar";
        studioBrowser = browser;
      };
      text = builtins.readFile ../network/vinegar-wireguard.sh;
    };
  in {
    home.packages = [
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
    xdg.configFile."studio/mimeapps.list".text = ''
      [Default Applications]
      x-scheme-handler/https=studio-helium.desktop
      x-scheme-handler/http=studio-helium.desktop
      x-scheme-handler/roblox-studio-auth=org.vinegarhq.Vinegar.desktop
    '';
  };
}
