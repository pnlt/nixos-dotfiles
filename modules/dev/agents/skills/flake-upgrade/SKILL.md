---
name: flake-upgrade
description: Upgrade inputs in these NixOS dotfiles, resolve overlay or module breakage, and verify the nyx system and pnlt Home Manager generations. Use for flake input and system upgrades.
---

# Flake upgrade

1. Check `git status --short` and record the current input revisions. Inspect
   `flake.nix`, `overlays/nixpkgs.nix`, and the modules tied to the inputs being
   updated. Check space with `df -h /nix` before a system build.
2. Update the requested inputs with `nix flake update <inputs>`. For a base
   system upgrade, update nixpkgs and Home Manager together. Inspect the lock
   diff for transitive input changes. Check packages against the new nixpkgs
   pin before adding a local override for a fix it may already carry.
3. For a system upgrade, build both standalone generations from the repository
   root and keep the result links until activation:

   ```sh
   nix build --keep-going --out-link /tmp/nyx-upgrade \
     .#nixosConfigurations.nyx.config.system.build.toplevel \
     .#homeConfigurations.pnlt.activationPackage
   ```

   For an app-only bump, build the owning output. Use `nix-triage` to locate
   failures and `nix-patch` for local patches. Check whether upstream actually
   preserves a patch's behavior before removing it.
4. When activation is requested, switch the system and then Home Manager:

   ```sh
   sudo nixos-rebuild switch --flake .#nyx
   home-manager switch --flake .#pnlt
   ```

   For a Zen update, close the browser before activating Home Manager so the
   profile writers can run. If the update changes managed IDs, verify the
   evaluated joined-tab references and check the existing profile's spaces
   and pins after activation. Check the active generation links and failed
   systemd units, then verify the changed apps.
5. Report the moved inputs, local fixes, build results, and activation status.
   For a system update, compare the old and new closures with
   `nix store diff-closures`. If activation regresses, use the previous system
   generation and activate the previous Home Manager generation independently.
