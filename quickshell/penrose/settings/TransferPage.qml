import QtQuick
import Quickshell
import Quickshell.Io
import qs.config
import qs.services
import qs.popups

// Settings to a file and back. The work (what travels, checks, backup) is
// done by bin/penrose-settings, which runs only when a button is pressed.
Column {
    id: root

    // The file waiting for "Apply", and what it would change.
    property string pendingFile: ""
    property int pendingCount: 0
    property var pendingNotes: []
    property string message: ""
    property bool canUndo: false
    property string _command: ""

    onVisibleChanged: {
        if (visible) {
            message = "";
            pendingFile = "";
            run(["status"]);
        }
    }

    function run(args) {
        if (tool.running)
            return;
        root._command = args[0];
        tool.command = [Quickshell.shellPath("bin/penrose-settings")].concat(args);
        tool.running = true;
    }

    function errorText(code) {
        switch (code) {
        case "no-file": return Strings.t("Файл не найден.", "The file was not found.");
        case "not-penrose": return Strings.t("Это не файл настроек Penrose. Ничего не изменено.", "This is not a Penrose settings file. Nothing was changed.");
        case "not-ours": return Strings.t("Под этим именем уже лежит другой файл, он не тронут. Выберите другое имя.", "Another file has this name; it was left alone. Choose another name.");
        case "too-big": return Strings.t("Файл слишком большой для настроек. Ничего не изменено.", "The file is too big to be settings. Nothing was changed.");
        case "no-backup": return Strings.t("Возвращать нечего.", "Nothing to undo.");
        case "cannot-write": return Strings.t("Не получилось записать файл.", "The file could not be written.");
        default: return Strings.t("Не получилось.", "It did not work.");
        }
    }

    function noteText(code) {
        switch (code) {
        case "never-locks": return Strings.t("Внимание: с этим файлом экран перестанет блокироваться сам.", "Note: with this file the screen will no longer lock by itself.");
        case "no-lock-on-sleep": return Strings.t("Внимание: с этим файлом экран не будет блокироваться перед сном.", "Note: with this file the screen will not lock before sleep.");
        default: return "";
        }
    }

    function answer(text) {
        let out;
        try {
            out = JSON.parse(text);
        } catch (e) {
            root.message = root.errorText("");
            return;
        }
        root.canUndo = out.canUndo === true;
        if (!out.ok) {
            root.message = out.error === "cancelled" ? "" : root.errorText(out.error);
            return;
        }
        if (root._command === "export") {
            root.message = Strings.t("Сохранено: ", "Saved: ") + out.file;
        } else if (root._command === "check") {
            if (out.changed === 0) {
                root.message = Strings.t("Настройки уже такие же, как в файле.", "Your settings already match the file.");
                return;
            }
            root.message = "";
            root.pendingFile = out.file;
            root.pendingCount = out.changed;
            root.pendingNotes = out.notes;
        } else if (root._command === "import" || root._command === "undo") {
            root.pendingFile = "";
            root.message = root._command === "undo" ? Strings.t("Настройки вернулись к прежним.", "Your previous settings are back.")
                : Strings.t("Готово. Прежние настройки сохранены, их можно вернуть.", "Done. Your previous settings are saved and can be brought back.");
            // The shell follows the files by itself; other programs need telling.
            Theme.notifyPrograms(out.theme);
        }
    }

    Process {
        id: tool
        stdout: StdioCollector {
            onStreamFinished: root.answer(text)
        }
    }

    SettingRow {
        title: Strings.t("Сохранить настройки в файл", "Save settings to a file")
        description: Strings.t("Вид, панель, виджеты, питание, настройки плагинов. Пароли, токены, история буфера, заметки и ваши картинки в файл не попадают.", "Look, bar, widgets, power, plugin settings. Passwords, tokens, clipboard history, notes and your pictures stay out of the file.")
        FlatButton {
            text: Strings.t("Сохранить…", "Save…")
            onClicked: root.run(["export", ""])
        }
    }
    SettingRow {
        title: Strings.t("Загрузить из файла", "Load from a file")
        description: Strings.t("Сначала покажет, сколько настроек изменится. Сами плагины не устанавливаются: их можно поставить из маркета.", "First shows how many settings would change. Plugins themselves are not installed: get them from the market.")
        FlatButton {
            text: Strings.t("Выбрать файл…", "Choose a file…")
            onClicked: {
                root.pendingFile = "";
                root.run(["check", ""]);
            }
        }
    }
    SettingRow {
        visible: root.pendingFile !== ""
        title: Strings.t("Изменится настроек: ", "Settings that will change: ") + root.pendingCount
        description: [root.pendingFile].concat(root.pendingNotes.map(n => root.noteText(n))).join("\n")
        Row {
            spacing: 6
            FlatButton {
                text: Strings.t("Применить", "Apply")
                selected: true
                onClicked: root.run(["import", root.pendingFile])
            }
            FlatButton {
                text: Strings.t("Отмена", "Cancel")
                onClicked: root.pendingFile = ""
            }
        }
    }
    SettingRow {
        visible: root.canUndo
        title: Strings.t("Вернуть как было", "Undo the last load")
        description: Strings.t("Настройки до последней загрузки из файла.", "The settings from before the last load.")
        FlatButton {
            text: Strings.t("Вернуть", "Undo")
            onClicked: root.run(["undo"])
        }
    }
    Text {
        textFormat: Text.PlainText
        visible: root.message !== ""
        width: parent.width
        topPadding: 10
        wrapMode: Text.Wrap
        text: root.message
        color: Theme.fg
        font.family: Theme.fontSans
        font.pixelSize: 13
    }
}
