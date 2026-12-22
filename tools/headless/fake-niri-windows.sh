#!/bin/sh
# Stand-in for `niri` for the window list test: three workspaces, seven
# windows with layouts. Actions are written to $FAKE_NIRI_LOG; close-window
# and lines appended to $FAKE_NIRI_EVENTS come back through the event stream.
win() {  # id title app workspace column tile width floating stamp
    pos="[$5,$6]"; [ "$8" = true ] && pos=null
    printf '{"id":%s,"title":"%s","app_id":"%s","workspace_id":%s,"is_focused":%s,"is_floating":%s,"is_urgent":false,"layout":{"pos_in_scrolling_layout":%s,"tile_size":[%s,1000]},"focus_timestamp":{"secs":%s,"nanos":0}}' \
        "$1" "$2" "$3" "$4" "$([ "$1" = 12 ] && echo true || echo false)" "$8" "$pos" "$7" "$9"
}
case "$*" in
  *event-stream*)
    echo '{"WorkspacesChanged":{"workspaces":[{"id":1,"idx":1,"name":"Код","output":"HEADLESS-1","is_active":true,"is_focused":true,"is_urgent":false,"active_window_id":12},{"id":2,"idx":2,"name":"Веб","output":"HEADLESS-1","is_active":false,"is_focused":false,"is_urgent":false,"active_window_id":11},{"id":3,"idx":3,"name":null,"output":"HEADLESS-1","is_active":false,"is_focused":false,"is_urgent":false,"active_window_id":15}]}}'
    echo "{\"WindowsChanged\":{\"windows\":[$(win 12 'penrose — shell' foot 1 1 1 940 false 500),$(win 13 'notes.md — Kate' org.kde.kate 1 2 1 630 false 400),$(win 14 'htop' foot 1 3 1 630 false 100),$(win 11 'Signalis walkthrough — Mozilla Firefox' firefox 2 1 1 1900 false 300),$(win 15 'Очень длинное название окна, которое не помещается в две строки карточки и должно обрезаться многоточием в конце' org.kde.dolphin 3 1 1 940 false 200),$(win 16 'Калькулятор' org.gnome.Calculator 3 1 1 500 true 50),$(win 17 'Telegram' org.telegram.desktop 2 2 1 630 false 250)]}}"
    : >> "$FAKE_NIRI_EVENTS"
    exec tail -n +1 -f "$FAKE_NIRI_EVENTS" ;;
  *action*)
    echo "$*" >> "${FAKE_NIRI_LOG:-/dev/null}"
    case "$*" in
      *close-window*) last="$*"; echo "{\"WindowClosed\":{\"id\":${last##* }}}" >> "$FAKE_NIRI_EVENTS" ;;
    esac ;;
esac
