{
  lib,
  stdenvNoCC,
  fetchFromGitHub,
}: let
  icons = {
    discord = "Applications/Scribbled-Discord.png";
    "com.obsproject.Studio" = "Applications/Scribbled-OBS-Studio.png";
    steam = "Applications/Scribbled-Steam.png";
    "dev.lizardbyte.app.Sunshine" = "Applications/Scribbled-Sunshine.png";
    helium = "Browsers/Scribbled-Helium-Browser.png";
    kwepaperpicker = "Linux Projects/Scribbled-Kwee.png";
    "dev.noctalia.luciole" = "Linux Projects/Scribbled-Luciole.png";
    noctalia = "Linux Projects/Scribbled-Noctalia.png";
    umbriel = "Linux Projects/Scribbled-Umbriel.png";
    "com.mitchellh.ghostty" = "Linux Specific Packages/Scribble-Ghostty.png";
    foot = "Linux Specific Packages/Scribbled-Foot.png";
    herdr = "Linux Specific Packages/Scribbled-Herdr.png";
    zed = "Linux Specific Packages/Scribbled-Zed.png";
  };
in
  stdenvNoCC.mkDerivation {
    pname = "scribbled-icons";
    version = "unstable-2026-11-26";

    src = fetchFromGitHub {
      owner = "xYukiLove";
      repo = "Scribbled-Icons";
      rev = "fcb2c1533661910df421fa81442fbd5acd5aa8b7";
      hash = "sha256-TGRWOYle/FSacNg5fiPs/8uwXvv8lb892nWotCkkrsc=";
    };

    dontBuild = true;

    installPhase = ''
      runHook preInstall
      theme="$out/share/icons/Scribbled"
      mkdir -p "$theme/512x512/apps"
      ${lib.concatStringsSep "\n" (lib.mapAttrsToList (name: icon: ''
          install -m644 ${lib.escapeShellArg icon} "$theme/512x512/apps/${name}.png"
        '')
        icons)}
      cat > "$theme/index.theme" <<'EOF'
      [Icon Theme]
      Name=Scribbled
      Inherits=Adwaita,hicolor
      Directories=512x512/apps

      [512x512/apps]
      Size=512
      Context=Applications
      Type=Fixed
      EOF
      runHook postInstall
    '';

    meta = {
      description = "Hand-drawn application icons by xYukiLove";
      homepage = "https://github.com/xYukiLove/Scribbled-Icons";
    };
  }
