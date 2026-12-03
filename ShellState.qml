pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Origin Shell: shared state
// Everything more than one component needs to know lives here,
// so the side bar and the control centre always agree.
Singleton {
    id: state

    // Panels
    property bool ccOpen: false

    // Quick settings that are only state for now (wired up in later steps)
    property bool dnd: false
    property bool darkMode: true
    property bool batterySaver: false
    property bool airplane: false
    property bool recording: false

    // Night light: runs wlsunset with a warm colour while on
    property bool nightLight: false
    Process {
        running: state.nightLight
        command: ["wlsunset", "-t", "4000", "-T", "4001"]
    }

    // Keyboard backlight (MacBook): on = 60%, off = 0
    property bool kbdLight: false
    function setKbdLight(on) {
        kbdLight = on
        run(["brightnessctl", "-q", "-d", "*kbd_backlight*", "set", on ? "60%" : "0"])
    }

    // Wifi: is any wireless network card connected? Checked every 10 seconds.
    property bool wifiUp: false
    property bool wifiEnabled: true
    Process {
        id: wifiCheck
        command: ["sh", "-c", "for i in /sys/class/net/*; do [ -d \"$i/wireless\" ] && cat \"$i/operstate\"; done; rfkill list wifi | grep -q 'Soft blocked: yes' && echo blocked"]
        stdout: StdioCollector {
            onStreamFinished: {
                state.wifiUp = text.indexOf("up") !== -1
                state.wifiEnabled = text.indexOf("blocked") === -1
            }
        }
    }
    Timer {
        id: wifiTimer
        interval: 10000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: wifiCheck.running = true
    }
    function setWifi(on) {
        wifiEnabled = on
        run(["sh", "-c", "rfkill " + (on ? "unblock" : "block") + " wifi || sudo -n rfkill " + (on ? "unblock" : "block") + " wifi"])
        wifiTimer.restart()
    }
    function setAirplane(on) {
        airplane = on
        run(["sh", "-c", "rfkill " + (on ? "block" : "unblock") + " all || sudo -n rfkill " + (on ? "block" : "unblock") + " all"])
        wifiTimer.restart()
    }

    // Windows fade while the control centre is open (like the mockup)
    onCcOpenChanged: run(["swaymsg", "-q", "[all]", "opacity", ccOpen ? "0.35" : "1"])

    // Fire-and-forget helper for one-off commands
    function run(cmd) {
        Quickshell.execDetached(cmd)
    }
}
