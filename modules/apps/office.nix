{...}: {
  flake.modules.homeManager.office = {pkgs, ...}: {
    home.packages = with pkgs; [
      appflowy
      onlyoffice-desktopeditors
      zenity
    ];
  };
}
