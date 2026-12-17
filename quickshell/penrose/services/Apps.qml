pragma Singleton

import QtQuick
import Quickshell
import qs.config

// Application search over desktop entries, plus the pinned list.
Singleton {
    id: root

    readonly property var all: DesktopEntries.applications.values

    // Pinned entries in Profile order; ids that do not resolve are skipped.
    readonly property var pinned: {
        // DesktopEntries fills in after start-up and byId() does not notify,
        // so read the list here to re-run this binding once it has loaded.
        if (root.all.length === 0)
            return [];
        const out = [];
        for (const ids of Profile.pinned) {
            for (const id of ids) {
                const entry = DesktopEntries.byId(id);
                if (entry) {
                    out.push(entry);
                    break;
                }
            }
        }
        return out.slice(0, 6);
    }

    // Simple ranking: name prefix > word prefix in name > substring in
    // name > generic name / keywords. Case-insensitive.
    function search(query, limit) {
        const q = query.trim().toLowerCase();
        if (!q)
            return [];
        const scored = [];
        for (const e of root.all) {
            const name = (e.name ?? "").toLowerCase();
            const extra = [e.genericName ?? "", e.comment ?? "", (e.keywords ?? []).join(" "), e.id ?? ""].join(" ").toLowerCase();
            let score = 0;
            if (name.startsWith(q))
                score = 400;
            else if (name.split(/[\s\-_.]+/).some(w => w.startsWith(q)))
                score = 300;
            else if (name.includes(q))
                score = 200;
            else if (extra.includes(q))
                score = 100;
            if (score > 0)
                scored.push({ entry: e, score: score - name.length / 100 });
        }
        scored.sort((a, b) => b.score - a.score);
        return scored.slice(0, limit ?? 8).map(s => s.entry);
    }

    function launch(entry) {
        if (entry)
            entry.execute();
    }
}
