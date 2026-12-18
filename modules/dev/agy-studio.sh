"$studioMcp" --check
project=$PWD
workspace=$(mktemp -d "$XDG_RUNTIME_DIR/agy-studio.XXXXXXXX")
cleanup() {
  rm -f -- "$workspace/.agents/mcp_config.json"
  rmdir -- "$workspace/.agents" "$workspace" 2>/dev/null ||
    echo "Kept additional Studio workspace files in $workspace" >&2
}
trap cleanup EXIT
cd "$workspace" || exit 1
mkdir .agents
printf '{"mcpServers":{"roblox-studio":{"command":"%s"}}}\n' "$studioMcp" > .agents/mcp_config.json
agy --add-dir "$project" "$@"
