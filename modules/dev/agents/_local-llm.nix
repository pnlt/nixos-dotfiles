{...}: {
  flake.modules.homeManager.agents = {
    config,
    pkgs,
    lib,
    ...
  }: let
    # Download both files here from huggingface.co/ISTA-DASLab/Qwen4-35B-A3B-GSQ-RCO-GGUF
    # at revision 38e9fe264223145a2c0b52e77d569da0a1161e9f.
    models = "${config.xdg.dataHome}/llama-models/qwen4-35b-a3b";

    preset = pkgs.writeText "llama-models.ini" ''
      version = 1

      [qwen4-35b-a3b]
      model = ${models}/Qwen4-35B-A3B-GSQ-RCO-IQ3_XXS-00001-of-00002.gguf
      ple = ${models}/Qwen4-35B-A3B-ngram-Q8_0.gguf
      ctx-size = 65536
      fit-target = 512
      parallel = 1
      flash-attn = on
      cache-type-k = q8_0
      cache-type-v = q8_0
      ubatch-size = 1024
      cache-ram = 2048
      sleep-idle-seconds = 600
      temp = 1.0
      top-p = 0.95
      top-k = 20
      min-p = 0.0
    '';

    qwen = pkgs.writeShellApplication {
      name = "qwen";
      runtimeInputs = [pkgs.llm-agents.pi];
      text = ''
        exec pi --model local/qwen4-35b-a3b --thinking low \
          --tools read,bash,edit,write,grep,find,ls --no-mcp --no-skills --no-extensions \
          -e ${pkgs.rtk}/share/rtk/hooks/pi/rtk.ts "$@"
      '';
    };

    qwen-review = pkgs.writeShellApplication {
      name = "qwen-review";
      runtimeInputs = [pkgs.git qwen];
      text = ''
        diff=$(git diff -W "''${@:-HEAD}")
        [[ -n $diff ]] || { echo "qwen-review: empty diff" >&2; exit 1; }
        # With tools or thinking on, the model spends minutes exploring before it answers.
        qwen --thinking off --no-session --exclude-tools '*' --no-context-files \
          --system-prompt "You are a code reviewer. The diff you are given is all you can see. Answer in one message." \
          -p "Review this diff for bugs. List only defects the diff itself proves, as file:line, what breaks, and the fix. Do not guess about external tools, flags or APIs. If there are none, say: no defects." <<<"$diff"
      '';
    };

    qwen-watch = pkgs.writeShellApplication {
      name = "qwen-watch";
      runtimeInputs = [pkgs.herdr qwen];
      text = ''
        target=''${1:?usage: qwen-watch <herdr agent>}
        while herdr agent wait "$target" >/dev/null; do
          printf '\n== %(%H:%M)T %s\n' -1 "$target"
          # herdr only serves scrollback while the agent is idle, not when it is blocked.
          { herdr agent read "$target" --source recent-unwrapped --lines 200 2>/dev/null ||
            herdr agent read "$target" --source visible; } |
            qwen --no-session --exclude-tools '*' --no-context-files \
              -p "This is another coding agent's terminal. In at most 5 short lines: what it did, its current state, errors, and what it needs from the user."
          herdr agent wait "$target" --until working >/dev/null
        done
      '';
    };
  in {
    home.packages = [qwen qwen-review qwen-watch];

    programs.pi-coding-agent.models.providers.local = {
      baseUrl = "http://127.0.0.1:9931/v1";
      api = "openai-completions";
      apiKey = "local";
      models = [
        {
          id = "qwen4-35b-a3b";
          reasoning = true;
          contextWindow = 65536;
          maxTokens = 16384;
          thinkingLevelMap = {
            minimal = null;
            medium = null;
            xhigh = "xhigh";
          };
          compat = {
            thinkingFormat = "chat-template";
            chatTemplateKwargs = {
              enable_thinking."$var" = "thinking.enabled";
              reasoning_effort."$var" = "thinking.effort";
            };
          };
        }
      ];
    };

    systemd.user.services.llama = {
      Unit = {
        Description = "llama.cpp model router";
        ConditionPathExists = models;
      };
      Service = {
        ExecStart = "${lib.getExe' pkgs.llama-cpp-vulkan "llama-server"} --host 127.0.0.1 --port 9931 --models-preset ${preset} --models-max 1 --offline --cors-origins localhost";
        Restart = "on-failure";
      };
      Install.WantedBy = ["default.target"];
    };
  };
}
