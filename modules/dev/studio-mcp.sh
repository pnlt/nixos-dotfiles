uid=$(id -u)
prefix="${XDG_DATA_HOME:-$HOME/.local/share}/vinegar/prefixes/studio"
mapfile -t studios < <(pgrep -u "$uid" -if '^/[^[:space:]]*/RobloxStudioBeta\.exe([[:space:]]|$)')
if ((${#studios[@]} != 1)); then
  echo "Open exactly one Studio instance with vinegar before connecting an agent." >&2
  exit 1
fi
proc=/proc/${studios[0]}
work=$(grep -z '^work=' "$proc/environ" | tr -d '\0') || work=
work=${work#work=}
if [[ ${work%/*} != "$XDG_RUNTIME_DIR" || ${work##*/} != vinegar.???????? ||
  ! -O $work || ! -f $work/transport.pid ]] ||
  ! grep -zFxq "WINEPREFIX=$prefix" "$proc/environ"; then
  echo "Studio is outside the expected Vinegar session." >&2
  exit 1
fi

# The outer user namespace owns Studio's network and mount namespaces.
read -r transport < "$work/transport.pid"
loader=$(readlink "$proc/exe")
wine=${loader%/lib/wine/*}/bin/wine
if [[ ! $transport =~ ^[0-9]+$ || ! -O /proc/$transport || ! -x $wine ||
  $proc/ns/net -ef /proc/self/ns/net || $proc/ns/mnt -ef /proc/self/ns/mnt ]]; then
  echo "Invalid or expired Studio session." >&2
  exit 1
fi
if [[ ${1-} == --check ]]; then
  exit 0
fi
export WINEPREFIX="$prefix" WINEDEBUG=-all
exec nsenter --preserve-credentials --user="/proc/$transport/ns/user" \
  --net="$proc/ns/net" --mount="$proc/ns/mnt" -- \
  unshare --user --map-user="$uid" --map-group="$(id -g)" -- \
  "$wine" cmd.exe /c '%LOCALAPPDATA%\Roblox\mcp.bat'
