{inputs, ...}: {
  flake.modules.homeManager.terminal = {pkgs, ...}: {
    shared.ghostty = {
      enable = true;
      package = inputs.ghostty.packages.${pkgs.stdenv.hostPlatform.system}.default.overrideAttrs (old: {
        patches =
          (old.patches or [])
          ++ [
            ./patches/tmux-osc7-passthrough.patch
          ];
      });
      settings = {
        font-family = "PlemolJP Console NF";
        font-size = "18";
        font-codepoint-map = "U+E1A0-U+E1BA,U+E1C0-U+E1C5=Herdr Agent Icons Max";
        gtk-titlebar = "false";
        window-show-tab-bar = "never";
        custom-shader = "/home/pnlt/nixos-dotfiles/config/ghostty/shaders/lantern-cursor-linux.glsl";
      };
    };
  };
}
