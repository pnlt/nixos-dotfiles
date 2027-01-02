{inputs, ...}: {
  flake.modules.homeManager.agents = {lib, ...}: let
    # Upgrade matches this command verbatim to tell whether its hooks are installed.
    hook = timeout: [
      {
        hooks = [
          {
            type = "command";
            command = "upgraded hook claude";
            inherit timeout;
          }
        ];
      }
    ];
  in {
    imports = [inputs.upgrade.homeModules.default];

    services.upgraded.enable = true;

    # Tailscale SSH skips PAM for commands, so phone dictation found no sound server.
    programs.zsh.envExtra = ''
      if [[ ! -v XDG_RUNTIME_DIR && -d "/run/user/$UID" ]]; then
        export XDG_RUNTIME_DIR="/run/user/$UID"
      fi
    '';

    programs.claude-code.settings.hooks =
      lib.genAttrs [
        "SessionStart"
        "UserPromptSubmit"
        "PostToolUse"
        "PostToolUseFailure"
        "Notification"
        "Stop"
        "StopFailure"
        "SessionEnd"
      ] (_: hook 10)
      // {PermissionRequest = hook 90;};
  };
}
