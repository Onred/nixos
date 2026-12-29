#!/usr/bin/env bash
[[ $1 == work && $3 == begin ]] || exit 0

case "$2" in
  started|reconnect)
    # A failed reconnect hook can terminate the running VM.
    systemctl --no-block start work-awake.service || true
    ;;
esac
