pkgs:
{
  agent-picker = pkgs.callPackage ./agent-picker {};
  heft = pkgs.callPackage ./heft {};
  herdr-autoname = pkgs.callPackage ./herdr-autoname {};
  herdr-freezer = pkgs.callPackage ./herdr-freezer {};
  mcp-gateway = pkgs.callPackage ./mcp-gateway {};
  redact-secrets = pkgs.callPackage ./redact-secrets {};
  winnow = pkgs.callPackage ./winnow {};
}
// import ./third-party pkgs
