import QtQuick
import Quickshell
import Quickshell.Io
import qs.config
import qs.services

// First-run window: language, colour profile and the main keys.
// It opens by itself only while the file welcome-pending exists, which
// penrose-shell.sh creates on a new install (never on an update). Closing the
// window in any way removes the file. Open it again from Settings → About, or
//   qs -c penrose ipc call welcome open
Scope {
    id: root

    readonly property string flag: {
        const xdg = Quickshell.env("XDG_STATE_HOME");
        return (xdg ? xdg : Quickshell.env("HOME") + "/.local/state") + "/signalis-penrose/welcome-pending";
    }

    FileView {
        path: root.flag
        printErrors: false
        onLoaded: Settings.welcomeOpen = true
    }

    Connections {
        target: Settings
        function onWelcomeOpenChanged() {
            if (!Settings.welcomeOpen)
                Quickshell.execDetached(["rm", "-f", root.flag]);
        }
    }

    IpcHandler {
        target: "welcome"

        function open(): void {
            Settings.welcomeOpen = true;
        }
        function hide(): void {
            Settings.welcomeOpen = false;
        }
    }

    LazyLoader {
        active: Settings.welcomeOpen

        FloatingWindow {
            visible: true
            color: Theme.surface
            title: "Penrose — " + Strings.t("первый запуск", "first run")
            // A fixed size, so niri opens it as a floating window.
            implicitWidth: 720
            implicitHeight: 600
            minimumSize: Qt.size(720, 600)
            maximumSize: Qt.size(720, 600)

            onVisibleChanged: if (!visible) Settings.welcomeOpen = false

            WelcomePanel {
                anchors.fill: parent
                onCloseRequested: Settings.welcomeOpen = false
            }
        }
    }
}
