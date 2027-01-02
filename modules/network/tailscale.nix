{...}: {
  flake.modules.nixos.network = {...}: {
    services.tailscale = {
      enable = true;
      # Tailscale SSH: tailnet identity replaces sshd and keys, reachable only over the tailnet.
      extraSetFlags = ["--ssh"];
    };

    # Roaming shells for the Upgrade phone app; its engine uses 60001-60999 of the same range.
    programs.mosh = {
      enable = true;
      openFirewall = false;
    };
    networking.firewall.interfaces.tailscale0.allowedUDPPortRanges = [
      {
        from = 60000;
        to = 61000;
      }
    ];

    networking.networkmanager.unmanaged = ["interface-name:tailscale*"];

    preservation.preserveAt."/persist".directories = [
      {
        directory = "/var/lib/tailscale";
        mode = "0700";
      }
    ];
  };
}
