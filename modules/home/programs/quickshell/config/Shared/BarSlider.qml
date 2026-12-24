import QtQuick
import QtQuick.Controls

import qs.Shared

Slider {
    id: root

    height: Theme.itemHeight

    background: Rectangle {
        x: root.leftPadding
        y: (root.height - height) / 2
        width: root.availableWidth
        height: 4
        radius: 2
        color: Theme.border

        Rectangle {
            width: root.visualPosition * parent.width
            height: parent.height
            radius: parent.radius
            color: Theme.accent
        }
    }
    handle: Rectangle {
        x: root.leftPadding + root.visualPosition * (root.availableWidth - width)
        y: (root.height - height) / 2
        width: 12
        height: 12
        radius: 6
        color: root.enabled ? Theme.accent : Theme.muted
    }
}
