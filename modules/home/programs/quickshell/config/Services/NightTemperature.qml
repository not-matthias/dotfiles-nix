pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.Shared

Singleton {
    id: root

    readonly property int minimum: 1000
    // wlsunset requires the night temperature to stay below the day temperature.
    readonly property int maximum: Commands.dayTemp - 1
    property int kelvin: Commands.nightTemp

    function setKelvin(value) {
        value = Math.max(minimum, Math.min(maximum, value));
        if (value === kelvin)
            return;
        kelvin = value;
        save.restart();
    }

    function adjust(steps) {
        setKelvin(kelvin + 250 * steps);
    }

    FileView {
        id: state
        path: Commands.nightTempFile
        blockLoading: true
        printErrors: false
        onLoaded: {
            const match = /^WLSUNSET_NIGHT_ARGS=-t(\d+)\s*$/.exec(text());
            root.kelvin = match ? Number(match[1]) : Commands.nightTemp;
        }
        onSaved: Quickshell.execDetached([Commands.systemctl, "--user", "restart", "wlsunset.service"])
        onSaveFailed: error => console.error("Cannot save night temperature:", error)
    }

    Timer {
        id: save
        interval: 200
        onTriggered: state.setText(root.kelvin === Commands.nightTemp ? "" : `WLSUNSET_NIGHT_ARGS=-t${root.kelvin}\n`)
    }
}
