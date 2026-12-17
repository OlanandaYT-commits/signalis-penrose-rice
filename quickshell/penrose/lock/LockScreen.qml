import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pam
import Quickshell.Wayland
import qs.services

// Session lock with PAM. Used by lock.qml, which runs as its own process.
// PAM uses /etc/pam.d/login by default (GUESS: works on Arch/CachyOS).
Scope {
    id: root

    // Shared by the lock surfaces on all screens.
    QtObject {
        id: lockContext

        property string text: ""
        property bool busy: false
        property bool failed: false

        function tryUnlock() {
            if (busy || text === "")
                return;
            failed = false;
            busy = true;
            pam.start();
        }

        onTextChanged: if (text !== "") failed = false
    }

    PamContext {
        id: pam

        // Only for tests in a nested session: a PAM folder with a service
        // that always accepts (or always refuses), so no real password is
        // typed and no failed attempt counts against the account.
        configDirectory: Quickshell.env("PENROSE_TEST_PAM_DIR") || "/etc/pam.d"
        config: Quickshell.env("PENROSE_TEST_PAM_DIR") ? "penrose-test" : "login"

        onResponseRequiredChanged: {
            if (responseRequired)
                respond(lockContext.text);
        }

        onCompleted: result => {
            lockContext.busy = false;
            if (result === PamResult.Success) {
                lockContext.text = "";
                Lock.locked = false;
            } else {
                lockContext.text = "";
                lockContext.failed = true;
            }
        }

        onError: error => {
            console.warn("Penrose lock: PAM error", error);
            lockContext.busy = false;
            lockContext.failed = true;
        }
    }

    WlSessionLock {
        locked: Lock.locked
        onSecureChanged: Lock.secure = secure

        WlSessionLockSurface {
            LockSurface {
                anchors.fill: parent
                context: lockContext
            }
        }
    }

    IpcHandler {
        target: "lock"

        function lock(): void {
            Lock.lock();
        }
    }
}
