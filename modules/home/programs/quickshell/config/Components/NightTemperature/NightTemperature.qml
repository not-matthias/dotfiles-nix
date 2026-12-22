import QtQuick
import qs.Services as Services
import qs.Shared

BarButton {
    id: root

    readonly property var temperature: Services.NightTemperature
    visible: Commands.nightTempFile !== ""
    text: "☾"
    tooltipText: `Night temperature: ${temperature.kelvin} K\nScroll or left/right click: cooler / warmer\nMiddle click: reset to ${Commands.nightTemp} K`
    background: "transparent"
    borderColor: "transparent"

    onWheel: steps => temperature.adjust(steps)
    onClicked: button => {
        if (button === Qt.MiddleButton)
            temperature.setKelvin(Commands.nightTemp);
        else if (button === Qt.LeftButton || button === Qt.RightButton)
            temperature.adjust(button === Qt.LeftButton ? 1 : -1);
    }
}
