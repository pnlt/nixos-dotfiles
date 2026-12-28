{...}: {
  flake.modules.homeManager.browser = {
    config,
    pkgs,
    ...
  }: {
    xdg.mimeApps = let
      associations = {
        "x-scheme-handler/http" = ["software.Browsers.desktop"];
        "x-scheme-handler/https" = ["software.Browsers.desktop"];
      };
    in {
      defaultApplications = associations;
      associations.added = associations;
    };

    programs.browsers = {
      enable = true;

      # Claude Desktop drops the profile from PATH, so entries with a bare
      # Exec (zen-beta) fail to spawn from the picker without any error.
      package = pkgs.browsers.overrideAttrs (old: {
        preFixup =
          (old.preFixup or "")
          + ''
            gappsWrapperArgs+=(--suffix PATH : "${config.home.profileDirectory}/bin")
          '';
      });

      settings = {
        profile_order = ["zen-beta#default" "helium#Default"];
        hidden_profiles = ["zen-beta#"]; # private

        rules =
          map (host: {
            url_pattern = host;
            opener.profile = "zen-beta#default";
          })
          [
            "app.betaflight.com"
            "esc-configurator.com"
            "buddy.edgetx.org"
          ];

        ui = {
          theme = "Dark";
          text_size = "Large";
        };
        behavior.unwrap_urls = true;
      };
    };
  };
}
