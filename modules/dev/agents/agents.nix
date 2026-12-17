{...}: {
  flake.modules.homeManager.agents = {
    nixosConfig,
    config,
    pkgs,
    lib,
    ...
  }: {
    _module.args = import ./_lib.nix {
      inherit nixosConfig pkgs lib config;
      libx = import ../../../lib {inherit pkgs;};
    };

    # luisquin also enables `services.strikedddd` here. It comes from his private
    # flake input (git+ssh://github.com/0xc000022070/striked) and cannot be
    # fetched from this repo, so the statusline and engine hooks that used it are
    # wired straight to cccstatusline / dropped in ./cli/claude.
  };
}
