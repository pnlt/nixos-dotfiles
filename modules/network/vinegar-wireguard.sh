if [[ ${1-} == roblox-studio-auth:* ]]; then
  exec "$studio" "$@"
fi

umask 077
if [[ ! -r $profile ]]; then
  echo "Missing Studio WireGuard profile: $profile" >&2
  exit 1
fi

# Move the interface, leaving its encrypted UDP socket in the transport namespace.
transport() {
  echo "$BASHPID" > "$work/transport"
  read -r -t 5 -N 1 <> "$work/ready"
  ip link add wg0 type wireguard
  # NixOS zsh exports UID, which makes wg-quick think it is not root here and call sudo.
  if ! env -u UID wg-quick strip "$profile" | wg setconf wg0 /dev/stdin 2>/dev/null; then
    echo "Invalid Studio WireGuard profile" >&2
    exit 1
  fi
  unshare --net --mount bash -euo pipefail -c 'inside "$@"' studio "$@" &
  local app=$!
  read -r -t 5 <> "$work/created"
  ip link set wg0 netns "$app"
  echo ready > "$work/moved"
  wait "$app"
}

inside() {
  echo ready > "$work/created"
  read -r -t 5 <> "$work/moved"
  ip link set lo up
  while read -r address; do
    ip address add "$address" dev wg0
  done < <(awk '/^Address / {gsub(",", " "); for (i=3; i<=NF; i++) print $i}' "$profile")
  ip link set wg0 mtu 1280 up
  ip route add default dev wg0
  ip route get 1.1.1.1 | grep -q 'dev wg0'
  if ip -6 address show dev wg0 scope global | grep -q inet6; then
    ip -6 route add default dev wg0
  fi

  # The host resolver and nscd would otherwise answer outside the tunnel.
  awk '/^DNS / {sub(",", ""); print "nameserver " $3}' "$profile" > "$work/resolv.conf"
  sed 's/^hosts:.*/hosts: files dns/' /etc/nsswitch.conf > "$work/nsswitch.conf"
  mount --bind "$work/resolv.conf" "$(readlink -f /etc/resolv.conf)"
  mount --bind "$work/nsswitch.conf" "$(readlink -f /etc/nsswitch.conf)"
  if [[ -d /run/nscd ]]; then mount -t tmpfs tmpfs /run/nscd; fi

  export BROWSER="$studioBrowser" XDG_CONFIG_HOME="${XDG_CONFIG_HOME:-$HOME/.config}/studio"
  exec unshare --user --map-user="$hostUid" --map-group="$hostGid" bash -euo pipefail -c 'run_studio "$@"' studio "$@"
}

run_studio() {
  unset -f transport inside run_studio
  if [[ ${1-} == browser ]]; then
    shift
    if (($# == 0)); then
      exec "$studioBrowser" https://create.roblox.com
    fi
    exec "$studioBrowser" "$@"
  fi
  socat TCP4-LISTEN:34872,bind=127.0.0.1,reuseaddr,fork UNIX-CONNECT:"$work/rojo" &
  relay=$!
  trap 'kill "$relay" 2>/dev/null || true' EXIT
  "$studio" "$@"
}

hostUid=$(id -u)
hostGid=$(id -g)
prefix="${XDG_DATA_HOME:-$HOME/.local/share}/vinegar/prefixes/studio"

wineserver_pid() {
  [[ -d $prefix ]] || return 0
  local dev ino lock maj min lino key pid comm
  read -r dev ino < <(stat -L -c '%d %i' "$prefix" 2>/dev/null) || return 0
  lock="/tmp/.wine-$hostUid/server-$(printf '%x-%x' "$dev" "$ino")/lock"
  [[ -e $lock ]] || return 0
  read -r maj min lino < <(stat -L -c '%Hd %Ld %i' "$lock" 2>/dev/null) || return 0
  key=$(printf '%02x:%02x:%s' "$maj" "$min" "$lino")
  pid=$(awk -v key="$key" '$2 == "POSIX" && $4 == "WRITE" && $6 == key { print $5; exit }' /proc/locks)
  if [[ -n $pid ]] && read -r comm 2>/dev/null < "/proc/$pid/comm" && [[ $comm == wineserver ]]; then
    printf '%s\n' "$pid"
  fi
}

stop_wineserver() {
  local pid i
  pid=$(wineserver_pid)
  [[ -n $pid ]] || return 0
  kill -INT "$pid" 2>/dev/null || return 0
  for ((i = 0; i < 50; i++)); do
    kill -0 "$pid" 2>/dev/null || return 0
    sleep 0.1
  done
  kill -TERM "$pid" 2>/dev/null || true
  for ((i = 0; i < 20; i++)); do
    kill -0 "$pid" 2>/dev/null || return 0
    sleep 0.1
  done
  kill -KILL "$pid" 2>/dev/null || true
  for ((i = 0; i < 10; i++)); do
    kill -0 "$pid" 2>/dev/null || return 0
    sleep 0.1
  done
}

locked=0
if [[ ${1-} != browser ]]; then
  exec 9>"$XDG_RUNTIME_DIR/vinegar.lock"
  while ! flock -n 9; do
    if [[ $(busctl --user call org.freedesktop.DBus /org/freedesktop/DBus org.freedesktop.DBus NameHasOwner s org.vinegarhq.Vinegar 2>/dev/null || true) == 'b true' ]]; then
      exec 9>&-
      exec "$studio" "$@"
    fi
    sleep 0.1
  done
  locked=1
  stop_wineserver
fi

work=$(mktemp -d "$XDG_RUNTIME_DIR/vinegar.XXXXXXXX")
export hostUid hostGid work
export -f transport inside run_studio
plugin=
cleanup() {
  trap - EXIT INT TERM
  if ((locked)); then
    stop_wineserver
  fi
  for pid in ${relay-} ${link-} ${child-}; do
    kill "$pid" 2>/dev/null || true
  done
  if [[ -n $plugin && $(readlink "$plugin" 2>/dev/null || true) == "$rojoPlugin" ]]; then
    rm -f -- "$plugin"
  fi
  rm -rf -- "$work"
}
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM

# Studio discovers local plugins on drive C, separate from Vinegar's redirected AppData.
plugins="$prefix/drive_c/users/$(id -un)/AppData/Local/Roblox/Plugins"
if [[ ${1-} != manage && ${1-} != browser ]]; then
  mkdir -p "$plugins"
  shopt -s nullglob nocaseglob
  existing=("$plugins"/*rojo*.{rbxm,rbxmx,lua,luau})
  shopt -u nullglob nocaseglob
  if ((${#existing[@]} == 0)) && ln -sT "$rojoPlugin" "$plugins/Rojo.rbxm"; then
    plugin="$plugins/Rojo.rbxm"
  fi
fi

if [[ ${1-} != browser ]]; then
  socat UNIX-LISTEN:"$work/rojo",fork TCP4:127.0.0.1:34872 9>&- &
  relay=$!
fi
mkfifo "$work"/{transport,ready,created,moved}
unshare --map-root-user --net bash -euo pipefail -c 'transport "$@"' studio "$@" 9>&- &
child=$!
read -r -t 5 netpid <> "$work/transport"
printf '%s\n' "$netpid" > "$work/transport.pid"
slirp4netns --disable-dns --disable-host-loopback -c --ready-fd=3 "$netpid" tap0 3>"$work/ready" 9>&- &
link=$!
wait "$child"
