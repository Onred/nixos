#!@bash@/bin/bash

# Releasing a brief profile hold restores Plasma's energy preference on AMD P-State.
if [[ $1 == --restore-power ]]; then
  exec @power-profiles-daemon@/bin/powerprofilesctl launch -- @coreutils@/bin/true
fi

watch_games() {
  local launcher=$1
  local -a games
  local -A registered
  IFS=, read -ra games <<< "$2"
  unset LD_PRELOAD

  # Wait for Steam to give the launcher its own scope, then watch only that scope.
  while sleep 1 && [[ -r /proc/$launcher/cgroup ]]; do
    read -r group < "/proc/$launcher/cgroup" || break
    scope=${group#0::}
    [[ $scope == */app-steam-*.scope ]] || continue

    while read -r pid; do
      [[ ${registered[$pid]} ]] && continue
      # Wine's process name can be truncated. Read the executable from argv[0].
      IFS= read -r -d '' exe 2>/dev/null < "/proc/$pid/cmdline" || continue
      name=${exe##*[\\/]}
      for game in "${games[@]}"; do
        [[ -n $game && $name == "$game" ]] || continue
        # -r toggles GameMode, so only request it once per game process.
        @gamemode@/bin/gamemoded -r"$pid" && registered[$pid]=1
        break
      done
    done < "/sys/fs/cgroup$scope/cgroup.procs"
  done
}

# Skip GameMode with NO_GAMEMODE=1 %command%.
if [[ $NO_GAMEMODE == 1 || " $1 " == *" NO_GAMEMODE=1 "* ]]; then
  exec /bin/sh -c "$1"
fi

# Boost only the listed games with GAMEMODE_WATCH=Game.exe,Other.exe %command%.
watch=$GAMEMODE_WATCH
if [[ $1 =~ (^|[[:space:]])GAMEMODE_WATCH=([^[:space:]]+) ]]; then
  watch=${BASH_REMATCH[2]}
fi

if [[ -n $watch ]]; then
  watch_games "$$" "$watch" &
else
  @gamemode@/bin/gamemoded -r$$
fi
exec /bin/sh -c "$1"
