import QtQuick

import qs.Components.AiUsage
import qs.Components.Battery
import qs.Components.Clock
import qs.Components.DoNotDisturb
import qs.Components.Flashgen
import qs.Components.Grayscale
import qs.Components.IdleInhibit
import qs.Components.Language
import qs.Components.Media
import qs.Components.NightTemperature
import qs.Components.PowerProfiles
import qs.Components.SystemTray
import qs.Components.Volume
import qs.Components.Workspaces
import qs.Shared

Item {
    id: bar
    required property var screen

    implicitHeight: Theme.barHeight
    anchors.fill: parent

    Workspaces {
        id: workspaces
        anchors.left: parent.left
        anchors.leftMargin: 8
        anchors.verticalCenter: parent.verticalCenter
    }

    Clock {
        id: clock
        anchors.centerIn: parent
    }

    Row {
        id: rightItems
        anchors.right: parent.right
        anchors.rightMargin: 8
        anchors.verticalCenter: parent.verticalCenter
        spacing: 4

        PillGroup {
            visible: flashgen.statusText.length > 0
            Flashgen {
                id: flashgen
            }
        }
        AiUsage {}

        PillGroup {
            id: statusGroup
            IdleInhibit {}
            DoNotDisturb {}
            PowerProfiles {
                id: powerProfiles
                screen: bar.screen
                popupCenterX: rightItems.x + statusGroup.x + powerProfiles.parent.x + powerProfiles.x + powerProfiles.width / 2
            }
        }

        PillGroup {
            id: controls
            Language {}
            NightTemperature {
                id: nightTemperature
                screen: bar.screen
                popupCenterX: rightItems.x + controls.x + nightTemperature.parent.x + nightTemperature.x + nightTemperature.width / 2
            }
            Grayscale {}
            Media {
                id: media
                screen: bar.screen
                popupCenterX: rightItems.x + controls.x + media.parent.x + media.x + media.width / 2
            }
            Volume {
                id: volume
                screen: bar.screen
                popupCenterX: rightItems.x + controls.x + volume.parent.x + volume.x + volume.width / 2
            }
            Battery {}
        }

        SystemTray {
            anchors.verticalCenter: parent.verticalCenter
        }
    }
}
