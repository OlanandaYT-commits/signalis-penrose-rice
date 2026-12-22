#!/bin/sh
# Stand-in for `niri` in tools/headless/media-test.sh: the event stream is a
# file the test appends to, and every `niri msg action ...` goes to a log.
case "$*" in
  *event-stream*) exec tail -n +1 -f "$FAKE_NIRI_EVENTS" ;;
  *action*) echo "$*" >> "$FAKE_NIRI_LOG" ;;
esac
