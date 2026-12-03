import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower

// Origin Shell: side bar (top right)
// Clock, date, wifi, volume, battery and the control centre arrow.
PanelWindow {
    id: root

    // Opens the control centre later; for now it only turns the arrow
    property bool expanded: false

    // A full-height strip on the right edge, so tiled windows keep clear of it.
    // Only the bar itself takes clicks (see mask); the rest of the strip is see-through.
    anchors { top: true; right: true; bottom: true }
    implicitWidth: Theme.barWidth + Theme.edge
    exclusiveZone: Theme.barWidth + Theme.edge
    color: "transparent"
    mask: Region { item: bar }

    // ---------- Data ----------

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    // Wifi: is any wireless network card connected? Checked every 10 seconds.
    property bool wifiUp: false
    Process {
        id: wifiCheck
        command: ["sh", "-c", "for i in /sys/class/net/*; do [ -d \"$i/wireless\" ] && cat \"$i/operstate\"; done"]
        stdout: StdioCollector {
            onStreamFinished: root.wifiUp = text.indexOf("up") !== -1
        }
    }
    Timer {
        interval: 10000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: wifiCheck.running = true
    }

    // Volume (PipeWire)
    readonly property var sink: Pipewire.defaultAudioSink
    PwObjectTracker { objects: root.sink ? [root.sink] : [] }
    readonly property bool muted: root.sink && root.sink.audio ? root.sink.audio.muted : false

    // Battery (UPower); hidden on machines without one, like the VM
    readonly property var battery: UPower.displayDevice
    readonly property bool hasBattery: battery !== null && battery.isLaptopBattery
    readonly property int batteryPct: hasBattery
        ? Math.round(battery.percentage <= 1 ? battery.percentage * 100 : battery.percentage) : 0
    readonly property bool charging: hasBattery && battery.state === UPowerDeviceState.Charging

    // ---------- Pieces ----------

    component BarIcon: Image {
        property bool dim: false
        property int size: 22
        anchors.horizontalCenter: parent ? parent.horizontalCenter : undefined
        width: size
        height: size
        sourceSize: Qt.size(size * 2, size * 2)
        smooth: true
        opacity: dim ? 0.35 : 1
        Behavior on opacity { NumberAnimation { duration: Theme.dur } }
    }

    component BarText: Text {
        anchors.horizontalCenter: parent ? parent.horizontalCenter : undefined
        color: Theme.text
        font.family: Theme.fontFamily
    }

    // ---------- The bar ----------

    Rectangle {
        id: bar
        anchors.top: parent.top
        anchors.topMargin: Theme.edge
        anchors.right: parent.right
        anchors.rightMargin: Theme.edge
        width: Theme.barWidth
        height: column.implicitHeight + 22 + 14
        radius: Theme.radiusPanel
        color: mouse.containsMouse ? Theme.surfaceRaised : Theme.surface
        Behavior on color { ColorAnimation { duration: Theme.durFast } }

        // Press feedback: shrink a little
        scale: mouse.pressed ? 0.96 : 1
        Behavior on scale { NumberAnimation { duration: Theme.durFast; easing.type: Easing.OutBack } }

        // Slide in from the right when the shell starts
        opacity: 0
        transform: Translate { id: slide; x: 40 }
        Component.onCompleted: intro.start()
        ParallelAnimation {
            id: intro
            NumberAnimation { target: bar; property: "opacity"; to: 1; duration: Theme.durSlow; easing.type: Easing.OutCubic }
            NumberAnimation { target: slide; property: "x"; to: 0; duration: Theme.durSlow; easing.type: Easing.OutBack; easing.overshoot: 1.2 }
        }

        MouseArea {
            id: mouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.expanded = !root.expanded
            // Scroll on the bar to change the volume
            onWheel: (wheel) => {
                if (!root.sink || !root.sink.audio) return
                const step = wheel.angleDelta.y > 0 ? 0.05 : -0.05
                root.sink.audio.volume = Math.max(0, Math.min(1, root.sink.audio.volume + step))
            }
        }

        Column {
            id: column
            anchors.top: parent.top
            anchors.topMargin: 22
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 14

            // Clock: hours bold, minutes light, stacked
            Column {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: -6
                BarText {
                    text: Qt.formatDateTime(clock.date, "HH")
                    font.pixelSize: Theme.clockBar
                    font.weight: Font.Bold
                }
                BarText {
                    text: Qt.formatDateTime(clock.date, "mm")
                    font.pixelSize: Theme.clockBar
                    font.weight: Font.Light
                }
            }

            // Date, e.g. "Thu 3"
            BarText {
                text: Qt.formatDateTime(clock.date, "ddd d")
                font.pixelSize: Theme.textSm
            }

            BarIcon {
                source: Qt.resolvedUrl(root.wifiUp ? "icons/wifi.svg" : "icons/wifi-off.svg")
                dim: !root.wifiUp
            }

            BarIcon {
                source: Qt.resolvedUrl(root.muted ? "icons/volume-mute.svg" : "icons/volume.svg")
            }

            // Battery: white pill with the percentage, nub on the left
            Item {
                visible: root.hasBattery
                anchors.horizontalCenter: parent.horizontalCenter
                width: 34
                height: 17
                Rectangle {
                    x: 0; y: 5; width: 3; height: 7; radius: 1
                    color: batteryBody.color
                }
                Rectangle {
                    id: batteryBody
                    x: 4
                    width: 30
                    height: 17
                    radius: 5
                    color: root.charging ? Theme.cGreen : (root.batteryPct <= 15 ? Theme.danger : Theme.text)
                    Behavior on color { ColorAnimation { duration: Theme.dur } }
                    Text {
                        anchors.centerIn: parent
                        text: root.batteryPct
                        color: Theme.surface
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.textXs
                        font.weight: Font.Bold
                    }
                }
            }

            // Arrow: turns when the control centre opens
            BarIcon {
                source: Qt.resolvedUrl("icons/chevron.svg")
                size: 18
                dim: true
                rotation: root.expanded ? 90 : 0
                Behavior on rotation { NumberAnimation { duration: Theme.dur; easing.type: Easing.OutBack } }
            }
        }
    }
}
