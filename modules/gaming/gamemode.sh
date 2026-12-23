is_watched_game() {
  local pid=$1 exe name game
  shift

  # Wine can truncate process names. Read the full executable path from argv[0].
  IFS= read -r -d '' exe 2>/dev/null < "/proc/$pid/cmdline" || return 1
  name=${exe##*[\\/]}

  for game in "$@"; do
    [[ -n $game && $name == "$game" ]] && return 0
  done
  return 1
}

watch_games() {
  local launcher=$1 group scope pid
  local -a games
  local -A registered
  IFS=, read -ra games <<< "$2"
  unset LD_PRELOAD

  while sleep 1; do
    # Stop when the launcher exits. Only scan its Steam scope.
    read -r group 2>/dev/null < "/proc/$launcher/cgroup" || break
    scope=${group#0::}
    [[ $scope == */app-steam-*.scope ]] || continue

    while read -r pid; do
      # GameMode's -r toggles registration. Only boost each game once.
      [[ ${registered[$pid]} ]] && continue
      is_watched_game "$pid" "${games[@]}" || continue
      "$gamemoded" -r"$pid" && registered[$pid]=1
    done < "/sys/fs/cgroup$scope/cgroup.procs"
  done
}

# Put NO_GAMEMODE=1 or GAMEMODE_WATCH=Game.exe,Other.exe before %command%.
read -ra options <<< "$1"
for option in "${options[@]}"; do
  case $option in
    NO_GAMEMODE=1) NO_GAMEMODE=1 ;;
    GAMEMODE_WATCH=*) GAMEMODE_WATCH=${option#*=} ;;
  esac
done

if [[ $NO_GAMEMODE == 1 ]]; then
  exec /bin/sh -c "$1"
elif [[ -n $GAMEMODE_WATCH ]]; then
  watch_games "$$" "$GAMEMODE_WATCH" &
else
  "$gamemoded" -r$$
fi
exec /bin/sh -c "$1"
