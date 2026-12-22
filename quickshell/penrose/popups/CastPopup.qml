import QtQuick
import qs.config
import qs.services

// What is being captured, by whom (when known), and a Stop button for each.
Card {
    id: root

    title: Strings.t("Захват экрана", "Screen capture")
    width: 360

    function target(cast) {
        const t = cast.target ?? {};
        if (t.Output)
            return Strings.t("Экран ", "Screen ") + t.Output.name;
        if (t.Window) {
            const w = Niri.windows[t.Window.id];
            return Strings.t("Окно: ", "Window: ") + (w?.title || w?.app_id || t.Window.id);
        }
        return Strings.t("Пока ничего не выбрано", "Nothing selected yet");
    }

    Repeater {
        model: Casts.list

        Column {
            id: entry
            required property var modelData
            width: parent.width
            spacing: 4

            PopupText {
                width: parent.width
                text: root.target(entry.modelData)
            }

            PopupText {
                width: parent.width
                color: Theme.fgVariant
                font.pixelSize: 12
                text: {
                    const c = entry.modelData;
                    const who = Casts.appName(c) || (c.kind === "PipeWire"
                        ? Strings.t("трансляция из программы", "shared by an app")
                        : Strings.t("программа записи", "recording program"));
                    return c.is_active ? who : who + Strings.t(", на паузе", ", paused");
                }
            }

            FlatButton {
                visible: Casts.canStop(entry.modelData)
                width: parent.width
                text: Strings.t("Остановить", "Stop")
                onClicked: Casts.stop(entry.modelData)
            }

            PopupText {
                visible: !Casts.canStop(entry.modelData)
                width: parent.width
                wrapMode: Text.WordWrap
                color: Theme.textMuted
                font.pixelSize: 12
                text: Strings.t("Остановите в самой программе: отсюда это сделать нельзя.",
                                "Stop it in the program itself: it cannot be stopped from here.")
            }
        }
    }

    PopupText {
        visible: Casts.list.length === 0
        text: Strings.t("Захват закончился.", "The capture has ended.")
        color: Theme.textMuted
    }
}
