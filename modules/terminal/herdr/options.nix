{...}: {
  flake.modules.homeManager.terminal = {
    config,
    pkgs,
    lib,
    ...
  }: let
    cfg = config.programs.herdr;

    pluginEntry = pkg: let
      manifest = builtins.fromTOML (builtins.unsafeDiscardStringContext (builtins.readFile "${pkg}/herdr-plugin.toml"));
    in {
      plugin_id = manifest.id;
      name = manifest.name;
      version = manifest.version;
      min_herdr_version = manifest.min_herdr_version or "";
      manifest_path = "${pkg}/herdr-plugin.toml";
      plugin_root = "${pkg}";
      enabled = true;
      source.kind = "local";
    };

    pluginRegistry = pkgs.writeText "herdr-plugins.json" (
      builtins.toJSON (map pluginEntry cfg.plugins)
    );
  in {
    options.programs.herdr = {
      plugins = lib.mkOption {
        type = lib.types.listOf lib.types.package;
        default = [];
        description = "Plugins to register, each with a herdr-plugin.toml at its root (read at eval time).";
      };

      sessionVariables = lib.mkOption {
        type = lib.types.attrsOf lib.types.str;
        default = {};
        description = "Variables exported by zsh in herdr panes. A value set with `herdr pane split --env` wins.";
      };
    };

    config = {
      # Real file, not a symlink: herdr rewrites plugins.json under a lock.
      home.activation.herdrPluginRegistry = lib.hm.dag.entryAfter ["writeBoundary"] ''
        run install -Dm644 ${pluginRegistry} "$HOME/.config/herdr/plugins.json"
      '';

      programs.zsh.initContent = lib.mkAfter ''
        if [[ -n "''${HERDR_ENV:-}" ]]; then
        ${lib.concatMapAttrsStringSep "\n" (name: value: "  [[ -v ${name} ]] || export ${lib.toShellVar name value}") cfg.sessionVariables}
        fi
      '';
    };
  };
}
