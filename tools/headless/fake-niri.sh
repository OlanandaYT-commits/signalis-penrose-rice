#!/bin/sh
# Stand-in for `niri` in the headless test: the event stream reports three
# windows, and every `niri msg action ...` is written to $FAKE_NIRI_LOG.
case "$*" in
  *event-stream*)
    echo '{"WindowsChanged":{"windows":[{"id":11,"title":"Signalis walkthrough - Mozilla Firefox","app_id":"firefox","workspace_id":1,"is_focused":false},{"id":12,"title":"~/penrose","app_id":"foot","workspace_id":1,"is_focused":true},{"id":13,"title":"notes.md - Kate","app_id":"org.kde.kate","workspace_id":2,"is_focused":false}]}}'
    exec sleep 100000 ;;
  *action*) echo "$*" >> "${FAKE_NIRI_LOG:-/dev/null}" ;;
esac
