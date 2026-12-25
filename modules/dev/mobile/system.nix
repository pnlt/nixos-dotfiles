{...}: {
  flake.modules.nixos.mobile = {pkgs, ...}: {
    # gradle-fetched aapt2 and the sdk's prebuilt binaries are dynamically linked
    programs.nix-ld.enable = true;

    environment = {
      systemPackages = [pkgs.android-tools];
      # 30 min, for every user; overrides any gradle.properties.
      sessionVariables.GRADLE_OPTS = "-Dorg.gradle.daemon.idletimeout=1800000";
    };
  };
}
