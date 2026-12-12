{...}: {
  flake.modules.nixos.gaming = {pkgs, ...}: {
    environment.systemPackages = [pkgs.steam-run];

    programs = {
      steam = {
        enable = true;
        gamescopeSession.enable = true;
        extraCompatPackages = [pkgs.proton-ge-bin];
      };

      gamemode.enable = true;
    };
  };
}
