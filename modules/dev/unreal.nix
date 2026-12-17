{...}: {
  flake.modules.homeManager.dev = {
    config,
    pkgs,
    ...
  }: let
    engine = "${config.home.homeDirectory}/Engines/Unreal/Engine";
    # Share /tmp so editor, build tools and Zen can find each other across launches.
    runtime =
      (pkgs.steam.override {
        privateTmp = false;
        extraPkgs = p: [p.nspr p.nss p.at-spi2-core p.libxcomposite];
        extraBwrapArgs = ["--ro-bind /etc/protocols /etc/protocols"];
      }).run;
    runner = pkgs.writeShellScript "kiln-ue-run" ''
      if [[ "$1" == */UnrealEditor && -n "$WAYLAND_DISPLAY" ]]; then
        export SDL_VIDEO_DRIVER="''${SDL_VIDEO_DRIVER:-wayland}"
      elif [[ "$1" == */Build.sh ]]; then
        export TZ=UTC
      fi
      exec ${runtime}/bin/steam-run "$@"
    '';
    command = name: path:
      pkgs.writeShellScriptBin name ''
        exec ${runner} "${engine}/${path}" "$@"
      '';
    editor = command "UnrealEditor" "Binaries/Linux/UnrealEditor";
  in {
    xdg.mimeApps.defaultApplications."application/x-uproject" = ["unreal-editor.desktop"];
    xdg.configFile."kiln/ue-run".source = runner;
    home.packages = [
      editor
      (command "UnrealEditor-Cmd" "Binaries/Linux/UnrealEditor-Cmd")
      (command "ue-build" "Build/BatchFiles/Linux/Build.sh")
      (command "ue-uat" "Build/BatchFiles/RunUAT.sh")
      (pkgs.writeTextDir "share/mime/packages/unreal-editor.xml" ''
        <mime-info xmlns="http://www.freedesktop.org/standards/shared-mime-info">
          <mime-type type="application/x-uproject">
            <comment>Unreal Engine project</comment>
            <glob pattern="*.uproject"/>
          </mime-type>
        </mime-info>
      '')
      (pkgs.makeDesktopItem {
        name = "unreal-editor";
        desktopName = "Unreal Editor";
        icon = "${engine}/Source/Runtime/Launch/Resources/Linux/UnrealEngine.png";
        mimeTypes = ["application/x-uproject"];
        exec = "${editor}/bin/UnrealEditor %f";
        categories = ["Development"];
      })
    ];
  };
}
