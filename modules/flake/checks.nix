{config, ...}: let
  inherit (config) meta;
  nixos = config.flake.nixosConfigurations.${meta.host.name}.config;
  home = config.flake.homeConfigurations.${meta.user.alias}.config;
in {
  # Slow builds no public cache has; .github/workflows/cache.yml publishes them,
  # so only freely licensed packages belong here.
  perSystem = {pkgs, ...}: {
    checks = {
      inherit (pkgs) nib rtk zoxide;
      bat = home.programs.bat.package;
      browsers = home.programs.browsers.package;
      codex = home.programs.codex.package;
      ghostty = home.programs.ghostty.package;
      herdr = home.programs.herdr.package;
      hex = home.programs.hex.package;
      hyprland = nixos.programs.hyprland.package;
      luciole = home.programs.luciole.package;
      sunshine = nixos.services.sunshine.package;
      upgraded = home.services.upgraded.package;
      vicinae = home.programs.vicinae.package;
    };
  };
}
