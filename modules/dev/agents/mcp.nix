{inputs, ...}: {
  flake.modules.homeManager.agents = {
    nixosConfig,
    pkgs,
    lib,
    ...
  }: let
    encore = inputs.encore.packages.${pkgs.stdenv.hostPlatform.system}.encore;
  in {
    home.packages = [pkgs.codebase-memory-mcp];

    # One shared process per server (or per workspace), multiplexed to every
    # agent session by pkgs/mcp-gateway. The gateway module also registers each
    # entry in programs.mcp.servers, which claude picks up through
    # enableMcpIntegration + kit.mkMcpServers.
    services.mcp-gateway = {
      enable = true;
      servers = [
        {
          name = "encore";
          package = encore;
          command = lib.getExe' encore "encore";
          args = ["mcp" "run"];
          scope = "workspace";
          requires.anyFileExists = ["encore.app"];
          disabledTools = [
            "query_database"
            "get_secrets"
          ];
        }
        {
          name = "codebase-memory-mcp";
          package = pkgs.codebase-memory-mcp;
          scope = "workspace";
        }
        {
          name = "chrome-devtools";
          package = pkgs.chrome-devtools-mcp;
          args = [
            "--executablePath"
            (lib.getExe nixosConfig.programs.helium.package)
            "--isolated"
          ];
          reapWhenIdle = true;
        }
        # Not ported: davinci-resolve (needs DaVinci Resolve) and
        # firefox-devtools (needs his marionette-enabled browser profile).
      ];
    };

    systemd.user.services.mcp-gateway.Service.ExecStartPre = "-${lib.getExe pkgs.codebase-memory-mcp} config set auto_index true";

    programs.mcp = {
      enable = true;
      servers = {
        context7.url = "https://mcp.context7.com/mcp";
      };
    };
  };
}
