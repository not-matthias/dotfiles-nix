import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.Services as Services
import qs.Shared

BarButton {
    id: root
    required property var screen
    required property real popupCenterX
    readonly property int popupMargin: 8
    property bool popupOpen: false

    readonly property var temperature: Services.NightTemperature
    visible: Commands.nightTempFile !== ""
    text: "☾"
    tooltipText: `Night temperature: ${temperature.kelvin} K\nClick: open slider\nScroll: cooler / warmer\nMiddle click: reset to ${Commands.nightTemp} K`
    background: "transparent"
    borderColor: "transparent"

    onWheel: steps => temperature.adjust(steps)
    onClicked: button => {
        if (button === Qt.LeftButton)
            popupOpen = !popupOpen;
        else if (button === Qt.MiddleButton)
            temperature.setKelvin(Commands.nightTemp);
    }

    PanelWindow {
        id: popup

        screen: root.screen
        anchors.top: true
        anchors.bottom: true
        anchors.left: true
        anchors.right: true
        exclusiveZone: 0
        color: "transparent"
        visible: root.popupOpen
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
        WlrLayershell.layer: WlrLayer.Overlay
        onVisibleChanged: {
            if (visible)
                panel.forceActiveFocus();
        }

        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.AllButtons
            onClicked: root.popupOpen = false
        }

        Rectangle {
            id: panel

            width: Math.min(320, popup.width - 2 * root.popupMargin)
            height: content.implicitHeight + 32
            x: Math.max(root.popupMargin, Math.min(root.popupCenterX - width / 2, popup.width - width - root.popupMargin))
            y: root.popupMargin
            radius: 12
            color: Theme.barBackground
            border.color: Theme.border
            focus: true
            Keys.onEscapePressed: root.popupOpen = false

            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.AllButtons
            }

            Column {
                id: content
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: 16
                spacing: 8

                Item {
                    width: parent.width
                    height: title.implicitHeight

                    Text {
                        id: title
                        text: "Night temperature"
                        color: Theme.foreground
                        font.family: "sans-serif"
                        font.pixelSize: Theme.fontSize + 1
                        font.bold: true
                    }
                    Text {
                        anchors.right: parent.right
                        anchors.baseline: title.baseline
                        text: `${root.temperature.kelvin} K`
                        color: Theme.foreground
                        font.family: "sans-serif"
                        font.pixelSize: Theme.fontSize
                    }
                }

                BarSlider {
                    width: parent.width
                    from: root.temperature.minimum
                    to: root.temperature.maximum
                    stepSize: 50
                    value: root.temperature.kelvin
                    onMoved: root.temperature.setKelvin(Math.round(value / 50) * 50)
                }

                Item {
                    width: parent.width
                    height: warmer.implicitHeight

                    Text {
                        id: warmer
                        text: "Warmer"
                        color: Theme.muted
                        font.family: "sans-serif"
                        font.pixelSize: Theme.fontSize - 2
                    }
                    Text {
                        anchors.right: parent.right
                        text: "Cooler"
                        color: Theme.muted
                        font.family: "sans-serif"
                        font.pixelSize: Theme.fontSize - 2
                    }
                }
            }
        }
    }
}
