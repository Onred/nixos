#!/usr/bin/env bash
set -e

read -r event turn < <(jq -r '[.hook_event_name, .turn_id] | @tsv')
job="codex-$turn"

case "$event" in
  PreModelRequest)
    # Renew the deadline without interrupting the active inhibitor.
    if systemctl --user restart "$job.timer" 2>/dev/null; then
      exit 0
    fi

    systemd-run --user --quiet --collect --unit="$job" --on-active=24h \
      --timer-property=RemainAfterElapse=no --timer-property=AccuracySec=1s \
      systemctl --user stop "$job-awake.service"

    systemd-run --user --quiet --collect --unit="$job-awake" \
      systemd-inhibit --what=idle --who=Codex --why="Processing a request" sleep infinity
    ;;
  Stop|Interrupt|SubagentStop)
    systemctl --user stop "$job-awake.service" "$job.timer" 2>/dev/null || true
    ;;
esac
