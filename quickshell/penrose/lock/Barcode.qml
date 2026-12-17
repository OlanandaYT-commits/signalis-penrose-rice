import QtQuick

// Decorative barcode drawn from a string, so it stays the same between
// runs. Static, no motion.
Row {
    id: root

    property string seed: "PENROSE-512"
    property color color: "#101413"
    property int barHeight: 40
    property int count: 40

    clip: true

    function _bars() {
        let h = 2166136261;
        const out = [];
        for (let i = 0; i < count; i++) {
            const c = seed.charCodeAt(i % Math.max(1, seed.length)) + i;
            h = Math.imul(h ^ c, 16777619) >>> 0;
            out.push({ w: 1 + (h % 3), gap: 1 + ((h >> 3) % 3) });
        }
        return out;
    }

    Repeater {
        model: root._bars()

        Item {
            required property var modelData
            width: modelData.w + modelData.gap
            height: root.barHeight

            Rectangle {
                width: parent.modelData.w
                height: parent.height
                color: root.color
            }
        }
    }
}
