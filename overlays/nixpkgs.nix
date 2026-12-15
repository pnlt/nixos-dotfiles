[
  (_final: prev: {
    bat = prev.bat.overrideAttrs (old: {
      patches =
        (old.patches or [])
        ++ [
          ./patches/bat/idempotent-cache-build.patch
        ];
    });
    # Backport https://github.com/NixOS/nixpkgs/pull/596044 until it reaches nixos-unstable.
    hadolint = let
      inherit (prev.haskell.lib.compose) doJailbreak justStaticExecutables;
      inherit (prev) haskellPackages;
    in
      justStaticExecutables (haskellPackages.hadolint.override {
        spdx = doJailbreak haskellPackages.spdx;
        language-docker = doJailbreak haskellPackages.language-docker;
      });
    fastfetch-unwrapped = prev.fastfetch-unwrapped.overrideAttrs (old: {
      patches = (old.patches or []) ++ [./patches/fastfetch/keep-kitty-direct-cursor-aligned-in-tmux.patch];
    });
    herdr-tmux-bridge = prev.herdr-tmux-bridge.overrideAttrs (old: {
      patches = (old.patches or []) ++ [./patches/herdr-tmux-bridge/mirror-both-tmux-sockets.patch];
    });
    hyprland = prev.hyprland.overrideAttrs (old: {
      patches =
        (old.patches or [])
        ++ [
          ./patches/hyprland/scrolling-fs-restore-offset.patch
        ];
    });
    hyprstfu = prev.hyprstfu.overrideAttrs (finalAttrs: old: {
      version = "1.2.7";
      src = prev.fetchFromGitHub {
        owner = "luisnquin";
        repo = "hyprstfu";
        rev = "v${finalAttrs.version}";
        hash = "sha256-8odAfoRvTRFyhjBQsvk00DhIXArZY30iMkfz8Rc1H84=";
      };
      vendorHash = "sha256-lKH9AHt4K3ohBq2fOiRwutUNm+OmC/dF7CYCLHzOGdM=";
      ldflags = ["-X main.version=v${finalAttrs.version}"];
      patches = (old.patches or []) ++ [./patches/hyprstfu/support-umbriel-focused-window.patch];
    });
    drift = prev.drift.overrideAttrs (old: {
      patches = (old.patches or []) ++ [./patches/drift/search-videos-too.patch];
    });
    noctalia-greeter = prev.noctalia-greeter.overrideAttrs (old: {
      patches =
        (old.patches or [])
        ++ [
          ./patches/noctalia-greeter/soundtrack-controls.patch
          ./patches/noctalia-greeter/show-soundtrack-waveform.patch
        ];
    });
    sunshine = prev.sunshine.overrideAttrs (old: {
      patches = (old.patches or []) ++ [./patches/sunshine/replace-repaired-client.patch];
    });
    zoxide = prev.zoxide.overrideAttrs (old: {
      patches = (old.patches or []) ++ [./patches/zoxide/acronym-matching.patch];
    });
  })
  (final: _prev: {
    rtk = final.llm-agents.rtk.overrideAttrs (_oldAttrs: {
      postInstall = ''
        mkdir -p $out/share/rtk/hooks
        cp -r hooks/* $out/share/rtk/hooks/
      '';
    });
  })
  (_final: prev: rec {
    codex =
      (prev.llm-agents.codex.override {
        version = "0.177.4";
        hash = "sha256-KPYgvk+sJ68urq3E+J/HlvAhv18s21kSCJ0f+z62ABA=";
      }).overrideAttrs (old: let
        devServerInstruction = "When building a site or app that needs a dev server to run properly, you start the local dev server after implementation and give the user the URL so they can try it. If there's already a server on that port, you use another one. For a website where just opening the HTML will work, you don't start a dev server, and instead give the user a link to the HTML file that can open in their browser.\\n\\n";
      in {
        patches =
          (old.patches or [])
          ++ [
            ./patches/codex/recursive-project-trust.patch
            ./patches/codex/git-remote-show-no-fetch.patch
            ./patches/codex/curated-plugins-disable-sync.patch
            ./patches/codex/presentation-card.patch
            ./patches/codex/terminal-terminfo-dirs.patch
            ./patches/codex/custom-input-bar.patch
            ./patches/codex/default-bypass-hook-trust.patch
            ./patches/codex/disable-update-advice.patch
            ./patches/codex/session-only-directory-trust.patch
            ./patches/codex/disable-config-toml-writes.patch
            ./patches/codex/default-yolo.patch
            ./patches/codex/status-line-short-cwd.patch
            ./patches/codex/status-line-effective-reasoning.patch
            ./patches/codex/unload-unsubscribed-threads.patch
            ./patches/codex/rename-name-alias.patch
            ./patches/codex/thread-title-on-composer-rail.patch
            ./patches/codex/default-no-daemon.patch
            ./patches/codex/redact-command-output.patch
          ];

        postPatch =
          (old.postPatch or "")
          + ''
            substituteInPlace models-manager/models.json \
              --replace-fail ${prev.lib.escapeShellArg devServerInstruction} ""
          '';
      });

    ccstatusline = prev.llm-agents.ccstatusline.overrideAttrs (old: {
      patches =
        (old.patches or [])
        ++ [
          ./patches/ccstatusline/responsive-width-profiles.patch
        ];

      # Upstream installs only the entry point straight out of $src, which both
      # steps over the patched copy and drops the chunks it imports
      # (dist/ccstatusline-*.js, hooks-*.js, index-*.js ...).
      installPhase = ''
        runHook preInstall
        mkdir -p $out/lib $out/bin
        cp -r dist $out/lib/ccstatusline
        chmod +x $out/lib/ccstatusline/ccstatusline.js
        patchShebangs $out/lib/ccstatusline/ccstatusline.js
        ln -s $out/lib/ccstatusline/ccstatusline.js $out/bin/ccstatusline
        runHook postInstall
      '';
    });

    # Bump ahead of llm-agents.nix for #1641 O_TRUNC task log write-amplification fix.
    antigravity-cli = prev.llm-agents.antigravity-cli.overrideAttrs (_old: {
      version = "1.5.31";
      src = prev.fetchurl {
        url = "https://storage.googleapis.com/antigravity-public/antigravity-cli/1.5.31-6688508300099584/linux-x64/cli_linux_x64.tar.gz";
        hash = "sha512-uaxVGNEXqDoueFqdjoL5I6O5D8K6v0EvzpDTdNgmJ6G0DjtUiWQg5wsssuy92SuoPxSxQAylQ9N32hreNDe7mw==";
      };
    });

    freebuff = prev.callPackage ../pkgs/third-party/freebuff {};

    llm-agents = prev.llm-agents // {inherit antigravity-cli codex ccstatusline freebuff;};
  })
  (_final: prev: {
    mako = prev.mako.overrideAttrs (old: {
      patches =
        (old.patches or [])
        ++ [
          ./patches/mako/notification-metadata.patch
          ./patches/mako/restore-history-by-id.patch
          ./patches/mako/history-actions-and-removal.patch
        ];
    });
  })
  (_final: prev: {
    lazygit = prev.lazygit.overrideAttrs (old: {
      patches =
        (old.patches or [])
        ++ [
          ./patches/lazygit/hide-personal-authors.patch
          ./patches/lazygit/shift-delete-in-text-inputs.patch
          ./patches/lazygit/submodules-dashboard.patch
          ./patches/lazygit/show-worktree-path.patch
        ];
    });
  })
  (_final: prev: {
    browsers = prev.browsers.overrideAttrs (old: {
      patches =
        (old.patches or [])
        ++ [
          ./patches/browsers/zen-linux-app.patch
          ./patches/browsers/larger-picker-window.patch
          ./patches/browsers/fix-url-argument-injection.patch
        ];
      postFixup =
        (old.postFixup or "")
        + ''
          substituteInPlace "$out/share/applications/software.Browsers.desktop" \
            --replace-fail "Exec=browsers %u" "Exec=$out/bin/browsers %u"
        '';
    });
  })
  (_final: prev: {
    pythonPackagesExtensions =
      prev.pythonPackagesExtensions
      ++ [
        (_pythonFinal: pythonPrev: {
          libtmux = pythonPrev.libtmux.overridePythonAttrs (old: {
            patches =
              (old.patches or [])
              ++ [
                ./patches/libtmux/pin-attached-server-socket.patch
              ];
          });
        })
      ];
  })
  (_final: prev: {
    #  Backports ghostty-org/ghostty#14832; drop once herdr vendors past
    #  ghostty bcfe5775.
    herdr = prev.llm-agents.herdr.overrideAttrs (old: {
      patches =
        (old.patches or [])
        ++ [
          ./patches/herdr/larger-sidebar-toggle-hit-area.patch
          ./patches/herdr/freebuff-agent-session.patch
          ./patches/herdr/stage-agent-resume-command.patch
          ./patches/herdr/default-bg-follows-child-ownership.patch
          ./patches/herdr/drop-kitty-images-in-erased-history.patch
        ];
    });
  })
  (_final: prev: {
    gnome-keyring = prev.gnome-keyring.overrideAttrs (old: {
      patches =
        (old.patches or [])
        ++ [
          ./patches/gnome-keyring/open-session-missing-session-error.patch
          ./patches/gnome-keyring/create-client-record-on-demand.patch
        ];
    });
  })
  (_final: prev: {
    linear-tui = prev.linear-tui.overrideAttrs (old: {
      patches =
        (old.patches or [])
        ++ [
          ./patches/linear-tui/terminal-image-rendering.patch
          ./patches/linear-tui/issue-table-layout.patch
          ./patches/linear-tui/issue-table-status-icons.patch
        ];
    });
  })
  (_final: prev: {
    vicinae = prev.vicinae.overrideAttrs (old: {
      patches =
        (old.patches or [])
        ++ [
          ./patches/vicinae/open-clipboard-image-preview-on-click.patch
        ];
    });
  })
]
