import QtQuick
import qs.config

// A picture that changes without a blink: the old one stays on screen until
// the new one has loaded, then the new one fades in over it. With reduced
// motion it swaps at once, still with no empty frame in between.
Item {
    id: root

    property url source
    // The new picture could not be read; the old one stays.
    signal failed(url failedSource)

    property Image _shown: null

    onSourceChanged: _load()
    Component.onCompleted: _load()

    // url values do not compare with ===.
    function _same(image) {
        return String(image.source) === String(root.source);
    }

    function _load() {
        if (fade.running)
            fade.complete();
        const next = root._shown === first ? second : first;
        next.opacity = 0;
        next.z = 1;
        if (root._shown)
            root._shown.z = 0;
        if (root._shown && _same(root._shown)) {
            next.source = "";
            return;
        }
        if (_same(next))
            _ready(next);
        else
            next.source = root.source;
    }

    function _ready(image) {
        if (image === root._shown || !_same(image))
            return;
        if (image.status === Image.Error) {
            root.failed(root.source);
        } else if (image.status === Image.Ready) {
            if (!root._shown || !Theme.motion) {
                image.opacity = 1;
                _keep(image);
            } else {
                fade.target = image;
                fade.restart();
            }
        }
    }

    function _keep(image) {
        const old = root._shown;
        root._shown = image;
        if (old && old !== image) {
            old.opacity = 0;
            old.source = "";
        }
    }

    component Layer: Image {
        anchors.fill: parent
        opacity: 0
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        cache: false
        smooth: true
        onStatusChanged: root._ready(this)
    }

    Layer { id: first }
    Layer { id: second }

    NumberAnimation {
        id: fade
        property: "opacity"
        from: 0
        to: 1
        duration: 900
        easing.type: Easing.InOutQuad
        onFinished: root._keep(target)
    }
}
