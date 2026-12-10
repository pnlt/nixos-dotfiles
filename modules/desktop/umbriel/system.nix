{inputs, ...}: {
  flake.modules.nixos.desktop = {lib, ...}: {
    imports = [inputs.umbriel.nixosModules.default];

    programs.umbriel.enable = true;

    services.upower.enable = lib.mkDefault true;
    services.power-profiles-daemon.enable = lib.mkDefault true;
  };
}
