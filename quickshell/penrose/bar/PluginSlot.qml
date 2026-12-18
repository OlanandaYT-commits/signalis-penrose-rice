import QtQuick
import qs.config
import qs.plugins
import qs.services

// Bar widgets from plugins, in one row. A plugin's item sets its own
// implicitWidth and fills the bar's height.
Row {
    id: root

    required property string screenName

    spacing: 2
    visible: Plugins.bar.length > 0

    Repeater {
        model: Plugins.bar

        PluginLoader {
            required property var modelData
            plugin: modelData
            screenName: root.screenName
            anchors.verticalCenter: parent.verticalCenter
            width: item ? item.implicitWidth : 0
            height: Theme.barHeight
            onLoaded: if (item) item.height = Theme.barHeight
        }
    }
}
