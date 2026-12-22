pragma Singleton

import QtQuick
import Quickshell
import qs.config

// Everything the launcher can find for one query line:
//   calculator  "2+2", "=sqrt(16)"        -> Enter copies the answer
//   apps        by name                    -> Enter starts it
//   windows     by title or app id         -> Enter focuses it
//   emoji       by Russian/English word    -> Enter copies it
// A leading ":" shows emoji only, a leading "=" the calculator only.
// Each result: { kind, title, sub, glyph, entry, run } where `kind` is
// "app" | "calc" | "window" | "emoji".
Singleton {
    id: root

    function search(query, limit) {
        const raw = String(query).trim();
        if (raw === "")
            return [];
        const max = limit ?? 8;

        if (raw.startsWith(":"))
            return root._emoji(raw.slice(1), max);
        if (raw.startsWith("=")) {
            const c = root._calc(raw);
            return c ? [c] : [];
        }

        const out = [];
        const calc = root._calc(raw);
        if (calc)
            out.push(calc);
        for (const e of Apps.search(raw, max))
            out.push({ kind: "app", title: e.name ?? "", sub: e.genericName ?? "", entry: e });
        for (const w of root._windows(raw, 3))
            out.push(w);
        if (raw.length >= 2)
            for (const m of root._emoji(raw, 3))
                out.push(m);
        return out.slice(0, max);
    }

    function _calc(raw) {
        const r = Calc.evaluate(raw);
        if (!r.ok)
            return null;
        return { kind: "calc", title: r.text, sub: Strings.kindCalc, text: r.text };
    }

    function _emoji(q, limit) {
        if (q.trim() === "")
            return [];
        return Emoji.search(q, limit).map(m => ({ kind: "emoji", title: (Strings.ru ? m.ru : m.en).split(" ").slice(0, 2).join(" "), sub: Strings.kindEmoji, glyph: m.glyph, text: m.glyph }));
    }

    // Open windows from the niri state.
    function _windows(q, limit) {
        const needle = q.toLowerCase();
        const list = [];
        for (const id in Niri.windows) {
            const w = Niri.windows[id];
            const title = w.title ?? "";
            const appId = w.app_id ?? "";
            const t = title.toLowerCase();
            const a = appId.toLowerCase();
            let score = 0;
            if (a.startsWith(needle) || t.startsWith(needle))
                score = 3;
            else if (t.includes(needle) || a.includes(needle))
                score = 2;
            if (score === 0)
                continue;
            const de = DesktopEntries.heuristicLookup(appId);
            list.push({
                score: score + (w.is_focused ? 0 : 0.5),
                item: { kind: "window", title: title !== "" ? title : (de?.name ?? appId), sub: de?.name ?? appId, id: w.id, icon: de?.icon ?? "" }
            });
        }
        list.sort((a, b) => b.score - a.score);
        return list.slice(0, limit).map(x => x.item);
    }

    // Do what Enter means for this result.
    function run(item) {
        if (!item)
            return;
        if (item.kind === "app")
            Apps.launch(item.entry);
        else if (item.kind === "window")
            Niri.action(["focus-window", "--id", String(item.id)]);
        else
            // The text goes in as an argument, not into the shell line.
            Quickshell.execDetached(["sh", "-c", "printf '%s' \"$1\" | wl-copy", "sh", item.text]);
    }
}
