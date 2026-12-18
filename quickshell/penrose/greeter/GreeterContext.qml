import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Greetd

// Login logic shared by the greeter surfaces on all screens: the account
// list, the password, and the greetd conversation
// (create session -> answer the password prompt -> launch the session).
// PENROSE_GREETER_MOCK=1 replaces greetd with a fake (password "penrose")
// so the screen can be tried and tested without a display manager.
Scope {
    id: root

    readonly property bool mock: Quickshell.env("PENROSE_GREETER_MOCK") === "1"
    // Session command; the wrapper in tools/penrose-login sets it.
    readonly property var sessionCommand: (Quickshell.env("PENROSE_GREETER_SESSION") || "niri-session").split(" ")
    readonly property string stateFile: Quickshell.env("PENROSE_GREETER_STATE") || "/var/cache/penrose-greeter/last-user"

    property var users: []
    property int userIndex: 0
    readonly property string user: users[userIndex] ?? ""

    property string text: ""
    property bool busy: false
    property bool failed: false
    property string message: ""
    // The session is starting: keep the screen as it is until niri takes over.
    property bool launching: false

    function nextUser(step) {
        if (users.length < 2 || busy)
            return;
        userIndex = (userIndex + step + users.length) % users.length;
        text = "";
        failed = false;
    }

    function tryLogin() {
        if (busy || user === "" || text === "")
            return;
        failed = false;
        busy = true;
        if (mock) {
            mockTimer.restart();
        } else {
            Greetd.createSession(user);
        }
    }

    function finish(ok) {
        busy = false;
        text = "";
        if (!ok)
            failed = true;
    }

    function remember() {
        writer.command = ["sh", "-c", "mkdir -p \"$(dirname \"$1\")\" 2>/dev/null; printf '%s\\n' \"$2\" > \"$1\"", "sh", root.stateFile, root.user];
        writer.running = true;
    }

    onTextChanged: if (text !== "") failed = false

    Timer {
        id: mockTimer
        interval: 700
        onTriggered: {
            if (root.text === "penrose") {
                root.launching = true;
                root.busy = false;
            } else {
                root.finish(false);
            }
        }
    }

    Connections {
        target: Greetd
        enabled: !root.mock

        function onAuthMessage(message, error, responseRequired, echoResponse) {
            if (responseRequired) {
                Greetd.respond(root.text);
            } else {
                // Info or error lines from PAM that need no answer.
                Greetd.respond("");
            }
        }

        function onAuthFailure(message) {
            root.finish(false);
            Greetd.cancelSession();
        }

        function onReadyToLaunch() {
            root.remember();
            root.launching = true;
            root.text = "";
            Greetd.launch(root.sessionCommand, [], true);
        }
    }

    Process {
        id: writer
    }

    // Accounts: real people from /etc/passwd (uid 1000..59999, a login shell).
    FileView {
        path: "/etc/passwd"
        printErrors: false
        onLoaded: root.readUsers(text())
    }

    FileView {
        id: last
        path: root.stateFile
        printErrors: false
        onLoaded: root.pickLast()
    }

    property string lastUser: ""

    function readUsers(passwd) {
        if (root.mock) {
            root.users = ["olga", "guest"];
            return;
        }
        const names = [];
        for (const line of passwd.split("\n")) {
            const f = line.split(":");
            if (f.length < 7)
                continue;
            const uid = Number(f[2]);
            const shell = f[6];
            if (uid >= 1000 && uid < 60000 && !/(nologin|false)$/.test(shell))
                names.push(f[0]);
        }
        root.users = names;
        pickLast();
    }

    function pickLast() {
        const i = root.users.indexOf(last.text().trim());
        if (i >= 0)
            root.userIndex = i;
    }
}
