{...}: {
  flake.modules.homeManager.git = {
    programs.github-tools = {
      enable = true;
      act = true;
      cli = true; # gh
      tui = true; # ght
    };

    programs.gh = {
      gitCredentialHelper.enable = false;
      settings = {
        git_protocol = "https";
        aliases.co = "pr checkout";
      };
    };
  };
}
