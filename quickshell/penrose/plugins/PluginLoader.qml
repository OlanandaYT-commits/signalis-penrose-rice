import QtQuick
import qs.config
import qs.services

// Runs one plugin's QML file. The plugin's top item may declare any of these
// properties, and gets them filled in:
//   theme        colours and fonts (see Plugins.theme)
//   screenName   the screen this copy sits on
//   lang         "ru" or "en"
//   pluginDir    the plugin's folder (to find its own files)
//   settings     the values of the plugin's own settings ({key: value}),
//                edited in the Penrose settings window, section "Плагины"
// A plugin that fails to load shows nothing; the shell goes on.
Loader {
    id: root

    required property var plugin
    property string screenName: ""

    source: "file://" + plugin.dir + "/" + plugin.entry
    asynchronous: false

    function _push() {
        const it = root.item;
        if (!it)
            return;
        if ("theme" in it)
            it.theme = Plugins.theme;
        if ("screenName" in it)
            it.screenName = root.screenName;
        if ("lang" in it)
            it.lang = Strings.lang;
        if ("settings" in it)
            it.settings = Plugins.settingsOf(root.plugin.id);
        if ("pluginDir" in it)
            it.pluginDir = root.plugin.dir;
    }

    onLoaded: _push()
    Connections {
        target: Plugins
        function onThemeChanged() { root._push(); }
    }
    Connections {
        target: Plugins
        function on_StoredChanged() { root._push(); }
        function onInstalledChanged() { root._push(); }
    }
    Connections {
        target: Strings
        function onLangChanged() { root._push(); }
    }
}
