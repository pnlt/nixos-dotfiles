{...}: {
  flake.modules.homeManager.dev = {
    lib,
    pkgs,
    nixosConfig,
    ...
  }: let
    app = "org.vinegarhq.Sober";
    tunnel = pkgs.writeShellApplication {
      name = "sober-tunnel";
      runtimeInputs = with pkgs; [bash coreutils gawk gnugrep gnused iproute2 slirp4netns util-linux wireguard-tools];
      runtimeEnv = {
        profile = nixosConfig.sops.secrets."wireguard/roblox.conf".path;
        studioBrowser = pkgs.writeShellScript "sober-run" ''
          exec ${pkgs.flatpak}/bin/flatpak --user run ${app} "$@"
        '';
        studio = "";
        rojoPlugin = "";
      };
      text = builtins.readFile ../network/vinegar-wireguard.sh;
    };
    sober = pkgs.writeShellApplication {
      name = "sober";
      runtimeInputs = with pkgs; [coreutils flatpak procps util-linux];
      text = ''
        flatpak --user remote-add --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo || true
        flatpak --user install -y --noninteractive --or-update flathub ${app} || true

        # Two tunnels with one WireGuard key take the connection from each other, so join the
        # one Studio or the Roblox Browser has open. Closing that program ends the connection.
        for file in "$XDG_RUNTIME_DIR"/vinegar.*/transport.pid; do
          if transport=$(cat "$file" 2>/dev/null) && inside=$(pgrep -P "$transport"); then
            exec nsenter -t "$transport" -U --preserve-credentials nsenter -t "$inside" -n -m \
              unshare --user --map-user="$(id -u)" --map-group="$(id -g)" \
              flatpak --user run ${app} "$@"
          fi
        done
        exec ${tunnel}/bin/sober-tunnel browser "''${@:-roblox://navigation/home}"
      '';
    };
  in {
    home.packages = [sober];
    # Same id as the entry Flatpak exports, which would start outside the tunnel.
    xdg.desktopEntries.${app} = {
      name = "Roblox";
      comment = "Play Roblox through the WireGuard tunnel";
      exec = "${sober}/bin/sober %u";
      icon = app;
      categories = ["Game"];
      mimeType = ["x-scheme-handler/roblox" "x-scheme-handler/roblox-player"];
    };
    xdg.mimeApps.defaultApplications = {
      "x-scheme-handler/roblox" = ["${app}.desktop"];
      "x-scheme-handler/roblox-player" = ["${app}.desktop"];
    };
    xdg.configFile."studio/mimeapps.list".text = lib.mkAfter ''
      x-scheme-handler/roblox=${app}.desktop
      x-scheme-handler/roblox-player=${app}.desktop
    '';
  };
}
