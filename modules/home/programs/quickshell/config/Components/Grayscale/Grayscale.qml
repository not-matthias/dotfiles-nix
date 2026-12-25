import QtQuick
import qs.Services as Services
import qs.Shared

BarButton {
    readonly property bool active: Services.Grayscale.enabled

    text: "◐"
    tooltipText: active ? "Grayscale: on" : "Grayscale: off"
    foreground: Theme.statusColor(active ? "active" : "inactive")
    background: "transparent"
    borderColor: "transparent"

    onClicked: button => {
        if (button === Qt.LeftButton)
            Services.Grayscale.toggle();
    }
}
