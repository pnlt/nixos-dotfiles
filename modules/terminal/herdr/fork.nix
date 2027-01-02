{...}: {
  flake.modules.homeManager.terminal = {
    config,
    pkgs,
    lib,
    ...
  }: let
    # A fork of a busy session looks cut off too and would repeat its work.
    fork = pkgs.writeShellApplication {
      name = "herdr-fork";
      runtimeInputs = [config.programs.herdr.package pkgs.jq];
      text = ''
        pane=$(herdr pane get "$HERDR_ACTIVE_PANE_ID" | jq -c .result.pane)
        id=$(jq -r 'select(.agent == "claude") | .agent_session.value // empty' <<<"$pane")
        if [ -z "$id" ]; then
          herdr notification show "fork" --body "focused pane has no claude session"
          exit 0
        fi
        new=$(herdr pane split "$HERDR_ACTIVE_PANE_ID" --direction right --cwd "$(jq -r .cwd <<<"$pane")" --env CLAUDE_CODE_RESUME_INTERRUPTED_TURN=0 --focus | jq -r .result.pane.pane_id)
        herdr pane run "$new" "claude --resume $id --fork-session"
      '';
    };
  in {
    programs.herdr.settings.keys.command = [
      {
        key = "prefix+f";
        type = "shell";
        command = lib.getExe fork;
        description = "fork the focused claude conversation into a split";
      }
    ];
  };
}
