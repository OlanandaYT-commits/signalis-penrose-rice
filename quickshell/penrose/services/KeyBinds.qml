pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config

// Key bindings read from the niri config (config.kdl and the other *.kdl
// files next to it, such as penrose.kdl). Each bind:
//   { combo: "Mod+Shift+H", mods: ["Mod", "Shift"], key: "H",
//     layer: "Mod+Shift", action: "spawn …", title: "…" }
// GUESS: a simple line-based parser; binds written over several lines are
// skipped. Run reload() after editing the config.
Singleton {
    id: root

    property var binds: []

    function reload() {
        reader.running = true;
    }

    readonly property var _modOrder: ["Mod", "Super", "Ctrl", "Shift", "Alt"]

    // Plain-language names for common niri actions.
    function describe(action) {
        const ru = Strings.ru;
        const a = action.trim();
        const spawn = /^spawn\s+(.*)$/.exec(a);
        if (spawn) {
            // The QML JS engine has no String.matchAll.
            const args = [];
            const argRe = /"([^"]*)"/g;
            let am;
            while ((am = argRe.exec(spawn[1])) !== null)
                args.push(am[1]);
            const cmd = args.join(" ");
            if (/ipc call launcher toggle/.test(cmd)) return ru ? "Лаунчер" : "Launcher";
            if (/ipc call lock lock/.test(cmd)) return ru ? "Заблокировать" : "Lock";
            if (/ipc call power toggle/.test(cmd)) return ru ? "Меню сеанса" : "Session menu";
            if (/ipc call theme toggle/.test(cmd)) return ru ? "Светлая или тёмная тема" : "Light or dark theme";
            if (/ipc call keys toggle/.test(cmd)) return ru ? "Эта шпаргалка" : "This cheatsheet";
            return (ru ? "Запустить " : "Run ") + (args[0] ?? cmd);
        }
        const name = a.split(/\s+/)[0];
        const arg = (/"([^"]*)"/.exec(a) ?? [])[1] ?? a.split(/\s+/)[1] ?? "";
        const table = {
            "close-window": ["Закрыть окно", "Close window"],
            "fullscreen-window": ["Полный экран", "Fullscreen"],
            "toggle-window-floating": ["Плавающее окно", "Toggle floating"],
            "toggle-overview": ["Обзор", "Overview"],
            "show-hotkey-overlay": ["Подсказка niri", "niri hotkey overlay"],
            "focus-column-left": ["Фокус влево", "Focus left"],
            "focus-column-right": ["Фокус вправо", "Focus right"],
            "focus-window-down": ["Фокус вниз", "Focus down"],
            "focus-window-up": ["Фокус вверх", "Focus up"],
            "focus-workspace-down": ["Стол ниже", "Workspace below"],
            "focus-workspace-up": ["Стол выше", "Workspace above"],
            "move-column-left": ["Сдвинуть колонку влево", "Move column left"],
            "move-column-right": ["Сдвинуть колонку вправо", "Move column right"],
            "switch-preset-column-width": ["Ширина колонки", "Column width"],
            "maximize-column": ["Развернуть колонку", "Maximize column"],
            "screenshot": ["Снимок экрана", "Screenshot"],
            "quit": ["Выйти из сеанса", "Log out"],
            "power-off-monitors": ["Выключить экраны", "Screens off"],
            "focus-column-first": ["К первой колонке", "First column"],
            "focus-column-last": ["К последней колонке", "Last column"],
            "focus-column-or-monitor-left": ["Фокус влево", "Focus left"],
            "focus-column-or-monitor-right": ["Фокус вправо", "Focus right"],
            "focus-window-or-workspace-down": ["Фокус вниз", "Focus down"],
            "focus-window-or-workspace-up": ["Фокус вверх", "Focus up"],
            "focus-workspace-previous": ["Прошлый стол", "Previous workspace"],
            "move-column-to-first": ["Колонку в начало", "Column to start"],
            "move-column-to-last": ["Колонку в конец", "Column to end"],
            "move-window-down": ["Окно вниз", "Move window down"],
            "move-window-up": ["Окно вверх", "Move window up"],
            "move-column-to-workspace-down": ["Колонку на стол ниже", "Column to workspace below"],
            "move-column-to-workspace-up": ["Колонку на стол выше", "Column to workspace above"],
            "consume-or-expel-window-left": ["Окно в колонку слева", "Window into left column"],
            "consume-or-expel-window-right": ["Окно в колонку справа", "Window into right column"],
            "consume-window-into-column": ["Забрать окно в колонку", "Consume window into column"],
            "expel-window-from-column": ["Вынуть окно из колонки", "Expel window from column"],
            "center-column": ["Колонку по центру", "Center column"],
            "center-visible-columns": ["Колонки по центру", "Center visible columns"],
            "maximize-window-to-edges": ["Развернуть до краёв", "Maximize to edges"],
            "switch-preset-window-height": ["Высота окна", "Window height"],
            "reset-window-height": ["Сбросить высоту", "Reset window height"],
            "expand-column-to-available-width": ["Растянуть колонку", "Expand column"],
            "toggle-column-tabbed-display": ["Вкладки в колонке", "Tabbed column"],
            "switch-focus-between-floating-and-tiling": ["Плавающие и обычные окна", "Floating / tiling focus"],
            "toggle-keyboard-shortcuts-inhibit": ["Отдать клавиши приложению", "Let app take shortcuts"],
            "screenshot-screen": ["Снимок всего экрана", "Screenshot screen"],
            "screenshot-window": ["Снимок окна", "Screenshot window"],
            "switch-layout": ["Сменить раскладку", "Switch layout"]
        };
        if (name === "set-column-width")
            return (ru ? "Ширина колонки " : "Column width ") + arg;
        if (name === "set-window-height")
            return (ru ? "Высота окна " : "Window height ") + arg;
        if (name === "focus-workspace")
            return (ru ? "Стол " : "Workspace ") + arg;
        if (name === "move-column-to-workspace")
            return (ru ? "Колонку на стол " : "Column to workspace ") + arg;
        const t = table[name];
        return t ? t[ru ? 0 : 1] : a;
    }

    function _parse(text) {
        const out = [];
        const seen = {};
        const re = /^\s*([A-Za-z0-9_]+(?:\+[A-Za-z0-9_]+)*)((?:\s+[a-z-]+=(?:"[^"]*"|\S+))*)\s*\{\s*([^{}]*?);?\s*\}\s*$/;
        for (const line of text.split("\n")) {
            if (/^\s*\/\//.test(line))
                continue;
            const m = re.exec(line);
            if (!m)
                continue;
            const combo = m[1];
            if (seen[combo])
                continue;
            const parts = combo.split("+");
            const key = parts.pop();
            if (parts.length === 0 && !/^(XF86|Print|F\d+)/.test(key))
                continue; // not a bind (e.g. a layout block)
            const mods = parts.map(p => p === "Control" ? "Ctrl" : (p === "Win" ? "Super" : p))
                .sort((a, b) => root._modOrder.indexOf(a) - root._modOrder.indexOf(b));
            const titleMatch = /hotkey-overlay-title="([^"]*)"/.exec(m[2]);
            seen[combo] = true;
            out.push({
                combo: mods.concat([key]).join("+"),
                mods: mods,
                key: key,
                layer: mods.join("+"),
                action: m[3],
                title: titleMatch ? titleMatch[1] : root.describe(m[3])
            });
        }
        root.binds = out;
    }

    Process {
        id: reader
        running: true
        command: ["sh", "-c", "d=\"${XDG_CONFIG_HOME:-$HOME/.config}/niri\"; cat \"$d/config.kdl\" \"$d\"/*.kdl 2>/dev/null"]
        stdout: StdioCollector {
            onStreamFinished: root._parse(text)
        }
    }
}
