pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.Shared

Singleton {
    id: root

    property bool enabled: false
    property bool ready: false
    readonly property int startHour: 22
    readonly property int endHour: 7
    readonly property bool night: clock.hours >= startHour || clock.hours < endHour

    onNightChanged: {
        if (ready)
            apply(night);
    }

    function toggle() {
        apply(!enabled);
    }

    function apply(enable) {
        if (action.running)
            return;
        action.enable = enable;
        action.running = true;
    }

    SystemClock {
        id: clock
        precision: SystemClock.Hours
    }

    // At night, turning grayscale off is only a short break.
    Timer {
        interval: 5 * 60 * 1000
        running: root.night && !root.enabled
        onTriggered: root.apply(true)
    }

    Process {
        id: action

        property bool enable: false

        command: [Commands.niri, "msg", "action", "set-grayscale", String(enable)]
        onExited: exitCode => {
            if (exitCode !== 0) {
                console.error("Cannot set grayscale, niri exited with", exitCode);
                return;
            }
            root.enabled = enable;
            state.setText(String(enable && !root.night));
        }
    }

    FileView {
        id: state
        path: Quickshell.statePath("grayscale")
        blockLoading: true
        printErrors: false
        onSaveFailed: error => console.error("Cannot save grayscale state:", error)
    }

    // Niri starts in color. The saved state is only true if enabled by hand during the day.
    Component.onCompleted: {
        ready = true;
        apply(night || state.text().trim() === "true");
    }
}
