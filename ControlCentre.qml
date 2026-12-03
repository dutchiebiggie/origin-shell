import QtQuick
import Quickshell
import Quickshell.Services.Pipewire
import Quickshell.Bluetooth

// Origin Shell: control centre
// Lives in the side bar's window, right under the bar, and grows open to the left.
// Animations follow the mockup: the panel reveals from the right, then the
// buttons fade and spring in one after another. Only opacity/scale/size move.
Item {
    id: cc

    readonly property bool open: ShellState.ccOpen
    readonly property int fullWidth: 406
    readonly property int contentWidth: fullWidth - Theme.barWidth - 36   // space left of the bar

    // Which button the mouse is on, for the label at the bottom
    property string hoverKey: ""

    width: fullWidth
    height: panel.height

    // ---------- Things the buttons control ----------

    readonly property var source: Pipewire.defaultAudioSource     // microphone
    PwObjectTracker { objects: cc.source ? [cc.source] : [] }
    readonly property var adapter: Bluetooth.defaultAdapter

    readonly property var toggles: [
        { key: "plane",    icon: "plane",    name: "Airplane mode" },
        { key: "dnd",      icon: "bell",     name: "Do not disturb" },
        { key: "night",    icon: "sun",      name: "Night light" },
        { key: "dark",     icon: "moon",     name: "Dark mode" },
        { key: "mic",      icon: "mic",      name: "Microphone" },
        { key: "kbd",      icon: "keyboard", name: "Keyboard light" },
        { key: "saver",    icon: "leaf",     name: "Battery saver" },
        { key: "rec",      icon: "record",   name: "Screen recording" },
        { key: "shot",     icon: "camera",   name: "Screenshot",  action: true },
        { key: "settings", icon: "gear",     name: "Settings",    action: true },
        { key: "lock",     icon: "lock",     name: "Lock",        action: true },
        { key: "power",    icon: "power",    name: "Power menu",  action: true }
    ]

    function isOn(key) {
        switch (key) {
        case "wifi":  return ShellState.wifiEnabled
        case "bt":    return cc.adapter ? cc.adapter.enabled : false
        case "plane": return ShellState.airplane
        case "dnd":   return ShellState.dnd
        case "night": return ShellState.nightLight
        case "dark":  return ShellState.darkMode
        case "mic":   return cc.source && cc.source.audio ? !cc.source.audio.muted : false
        case "kbd":   return ShellState.kbdLight
        case "saver": return ShellState.batterySaver
        case "rec":   return ShellState.recording
        }
        return false
    }

    function activate(key) {
        switch (key) {
        case "wifi":  ShellState.setWifi(!ShellState.wifiEnabled); break
        case "bt":    if (cc.adapter) cc.adapter.enabled = !cc.adapter.enabled; break
        case "plane": ShellState.setAirplane(!ShellState.airplane); break
        case "dnd":   ShellState.dnd = !ShellState.dnd; break
        case "night": ShellState.nightLight = !ShellState.nightLight; break
        case "dark":  ShellState.darkMode = !ShellState.darkMode; break
        case "mic":   if (cc.source && cc.source.audio) cc.source.audio.muted = !cc.source.audio.muted; break
        case "kbd":   ShellState.setKbdLight(!ShellState.kbdLight); break
        case "saver": ShellState.batterySaver = !ShellState.batterySaver; break
        case "rec":   ShellState.recording = !ShellState.recording; break
        case "shot":
            // Close first, so the panel isn't in the screenshot
            ShellState.ccOpen = false
            shotTimer.start()
            break
        case "settings":   // Settings app comes later
        case "lock":       // Lock screen comes later
        case "power":      // Power menu comes later
            ShellState.ccOpen = false
            break
        }
    }

    Timer {
        id: shotTimer
        interval: Theme.durSlow + 100
        onTriggered: ShellState.run(["sh", "-c", "mkdir -p ~/Pictures && grim ~/Pictures/Screenshot_$(date +%Y-%m-%d_%H-%M-%S).png"])
    }

    function label() {
        if (hoverKey === "") return "Quick settings"
        const all = [{ key: "wifi", name: "Wi-Fi" }, { key: "bt", name: "Bluetooth" }].concat(toggles)
        const t = all.find(x => x.key === hoverKey)
        if (!t) return "Quick settings"
        return t.action ? t.name : t.name + " · " + (isOn(t.key) ? "On" : "Off")
    }

    // ---------- Building blocks ----------

    // Appear animation shared by every button: wait for its turn, then fade + spring in.
    // On close everything leaves at once.
    component Appear: Item {
        id: ap
        property int order: 0
        property real shown: cc.open ? 1 : 0
        Behavior on shown {
            SequentialAnimation {
                PauseAnimation { duration: cc.open ? ap.order * Theme.stagger + 60 : 0 }
                NumberAnimation { duration: Theme.dur; easing.type: Easing.OutBack; easing.overshoot: 1.4 }
            }
        }
        opacity: Math.min(1, shown)
        scale: 0.85 + 0.15 * shown
    }

    component RoundToggle: Appear {
        id: rt
        required property var modelData
        required property int index
        readonly property bool on: cc.isOn(modelData.key)
        order: index + 2
        width: 60
        height: 60

        Rectangle {
            anchors.fill: parent
            radius: width / 2
            color: rt.on ? Theme.accent : rtMouse.containsMouse ? Theme.surfaceHover : Theme.surfaceRaised
            Behavior on color { ColorAnimation { duration: Theme.durFast } }
            scale: rtMouse.pressed ? 0.9 : 1
            Behavior on scale { NumberAnimation { duration: Theme.durFast; easing.type: Easing.OutBack } }

            Image {
                anchors.centerIn: parent
                width: 22
                height: 22
                sourceSize: Qt.size(44, 44)
                source: Qt.resolvedUrl("icons/" + (rt.on ? "dark/" : "") + rt.modelData.icon + ".svg")
            }
        }

        MouseArea {
            id: rtMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onEntered: cc.hoverKey = rt.modelData.key
            onClicked: cc.activate(rt.modelData.key)
        }
    }

    component WidePill: Appear {
        id: wp
        property string key
        property string icon
        property string title
        property string subtitle
        readonly property bool on: cc.isOn(key)
        width: (cc.contentWidth - 10) / 2
        height: 60

        Rectangle {
            anchors.fill: parent
            radius: height / 2
            color: wp.on ? Theme.accent : wpMouse.containsMouse ? Theme.surfaceHover : Theme.surfaceRaised
            Behavior on color { ColorAnimation { duration: Theme.durFast } }
            scale: wpMouse.pressed ? 0.95 : 1
            Behavior on scale { NumberAnimation { duration: Theme.durFast; easing.type: Easing.OutBack } }

            Row {
                anchors.verticalCenter: parent.verticalCenter
                x: 16
                spacing: 10
                Image {
                    anchors.verticalCenter: parent.verticalCenter
                    width: 22
                    height: 22
                    sourceSize: Qt.size(44, 44)
                    source: Qt.resolvedUrl("icons/" + (wp.on ? "dark/" : "") + wp.icon + ".svg")
                }
                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    Text {
                        text: wp.title
                        color: wp.on ? Theme.accentText : Theme.text
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.textSm
                        font.weight: Font.DemiBold
                    }
                    Text {
                        text: wp.subtitle
                        color: wp.on ? Theme.accentText : Theme.text
                        opacity: 0.75
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.textXs
                    }
                }
            }
        }

        MouseArea {
            id: wpMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onEntered: cc.hoverKey = wp.key
            onClicked: cc.activate(wp.key)
        }
    }

    // ---------- The panel ----------

    // Reveal: a clipping box that grows to the left; the panel inside stays put
    Item {
        id: reveal
        anchors.right: parent.right
        anchors.top: parent.top
        height: panel.height
        width: cc.open ? cc.fullWidth : 0
        clip: true
        visible: width > 0
        Behavior on width { NumberAnimation { duration: Theme.durSlow; easing.type: Easing.OutExpo } }

        Rectangle {
            id: panel
            anchors.right: parent.right
            anchors.top: parent.top
            width: cc.fullWidth
            height: content.implicitHeight + 18 + 14
            radius: Theme.radiusPanel
            color: Theme.surface

            // Clicks on empty parts of the panel must not close it
            MouseArea { anchors.fill: parent }
            HoverHandler { onHoveredChanged: if (!hovered) cc.hoverKey = "" }

            Column {
                id: content
                x: 18
                y: 18
                width: cc.contentWidth
                spacing: 10

                Row {
                    spacing: 10
                    WidePill {
                        order: 0
                        key: "wifi"
                        icon: "wifi"
                        title: "Wi-Fi"
                        subtitle: !ShellState.wifiEnabled ? "Off" : ShellState.wifiUp ? "Connected" : "Not connected"
                    }
                    WidePill {
                        order: 1
                        key: "bt"
                        icon: "bt"
                        title: "Bluetooth"
                        subtitle: !cc.adapter ? "Unavailable" : cc.adapter.enabled ? "On" : "Off"
                    }
                }

                Grid {
                    columns: 4
                    spacing: 10
                    Repeater {
                        model: cc.toggles
                        delegate: RoundToggle {}
                    }
                }

                Text {
                    topPadding: 2
                    text: cc.label()
                    color: Theme.textDim
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.textSm
                }
            }
        }
    }
}
