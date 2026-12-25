pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.Shared

Singleton {
    id: root

    property bool enabled: false

    function toggle() {
        apply(!enabled);
    }

    function apply(enable) {
        if (action.running)
            return;
        action.enable = enable;
        action.running = true;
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
            state.setText(String(enable));
        }
    }

    FileView {
        id: state
        path: Quickshell.statePath("grayscale")
        blockLoading: true
        printErrors: false
        onSaveFailed: error => console.error("Cannot save grayscale state:", error)
    }

    // Niri starts in color, so restore the saved state.
    Component.onCompleted: {
        if (state.text().trim() === "true")
            apply(true);
    }
}
