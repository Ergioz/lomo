// UI kit › Controls: things the user presses, switches, types into or drags.
// Each Specimen shows one shared component on the notch surface, one under the other.
import QtQuick
import QtQuick.Shapes
import "../../uikit/qml"
import "../../uikit/qml/ui"

Column {
    spacing: 44

    UiKitSpecimen { title: "NotchButton"; status: "shared"; where: "Content-sized: neutral, soft, primary; placed left, center or right by the container"; sample: cButton }
    UiKitSpecimen { title: "NotchPill"; status: "shared"; where: "Filter chips and compact text actions in sub-views (Wi-Fi, Bluetooth, VPN, Services, Network)"; sample: cPill }
    UiKitSpecimen { title: "NotchSegmentedControl"; status: "shared"; where: "Clock tabs, Theme polarity, Studio variant and contrast, Paper style"; sample: cSeg }
    UiKitSpecimen { title: "NotchTile"; status: "shared"; where: "Control Center: Wi-Fi and Bluetooth toggle tiles"; sample: cTile }
    UiKitSpecimen { title: "Slider card + UiSlider"; status: "shared"; where: "Control Center sliders; Media volume"; sample: cSlider }
    UiKitSpecimen { title: "NotchIconBar"; status: "shared"; where: "Media transport: one track of icon actions (focus ring moves on click here)"; sample: cTransport }
    UiKitSpecimen { title: "NotchIconButton"; status: "shared"; where: "Quiet icon actions: Studio name bar, service actions; emphasis = light gradient fill"; sample: cIconBtn }
    UiKitSpecimen { title: "NotchToggleSwitch"; status: "shared"; where: "Theme panel settings"; sample: cToggle }
    UiKitSpecimen { title: "NotchTextField"; status: "shared"; where: "Clock: quick add, event title, city search (empty and filled, focus = 1.5px accent)"; sample: cField }

    Component {
        id: cTile
        Item {
            id: s
            property var theme
            implicitHeight: 134
            Column {
                width: s.width
                spacing: 6
                Row {
                    width: parent.width
                    spacing: 6
                    NotchTile { theme: s.theme; icon: "wifi"; title: "Wi-Fi"; statusText: "S24 Ultra"; active: true }
                    NotchTile { theme: s.theme; icon: "bluetooth"; title: "Bluetooth"; statusText: "Off" }
                }
                Row {
                    width: parent.width
                    spacing: 6
                    NotchTile { theme: s.theme; icon: "wifi"; title: "Keyboard focus"; statusText: "On"; kbdFocused: true; active: true }
                    NotchTile { theme: s.theme; icon: "bluetooth"; title: "Unavailable"; statusText: "N/A"; available: false }
                }
            }
        }
    }

    Component {
        id: cSlider
        Item {
            id: s
            property var theme
            property real vol: 0.62
            implicitHeight: 116
            Rectangle {
                width: s.width
                height: 116
                radius: 14
                gradient: s.theme.cardGradient
                border.width: 1
                border.color: s.theme.softBorder
                Column {
                    anchors.fill: parent
                    anchors.margins: 10
                    anchors.leftMargin: 12
                    anchors.rightMargin: 12
                    spacing: 6
                    UiSlider {
                        width: parent.width
                        theme: s.theme
                        icon: "volume_up"
                        label: "Volume"
                        detailText: "Speaker"
                        detailClickable: true
                        canMute: true
                        value: s.vol
                        onValueEdited: v => s.vol = v
                    }
                    UiSlider {
                        width: parent.width
                        theme: s.theme
                        icon: "mic_off"
                        label: "Microphone"
                        detailText: "Digital Microphone"
                        detailClickable: true
                        canMute: true
                        muted: true
                        value: 0.4
                    }
                    UiSlider {
                        width: parent.width
                        theme: s.theme
                        icon: "sun"
                        label: "Brightness"
                        highlighted: true
                        value: 0.72
                    }
                }
            }
        }
    }

    Component {
        id: cTransport
        Item {
            id: s
            property var theme
            property int focusIdx: 2
            implicitHeight: 38
            NotchIconBar {
                anchors.horizontalCenter: parent.horizontalCenter
                theme: s.theme
                focusedIndex: s.focusIdx
                items: [
                    { icon: "shuffle", glyph: 15, toggled: true },
                    { icon: "skip_previous" },
                    { icon: "pause", highlight: true },
                    { icon: "skip_next", available: false },
                    { icon: "repeat", glyph: 15, badge: "1", toggled: true }
                ]
                onActivated: i => s.focusIdx = i
            }
        }
    }

    Component {
        id: cIconBtn
        Item {
            id: s
            property var theme
            implicitHeight: 70
            Column {
                spacing: 12
                Row {
                    spacing: 6
                    NotchIconButton { theme: s.theme; icon: "image" }
                    NotchIconButton { theme: s.theme; icon: "wifi"; tone: "accent"; toggled: true }
                    NotchIconButton { theme: s.theme; icon: "refresh"; tone: "accent" }
                    NotchIconButton { theme: s.theme; icon: "stop"; tone: "danger" }
                    NotchIconButton { theme: s.theme; icon: "play_arrow"; tone: "success" }
                    NotchIconButton { theme: s.theme; icon: "check"; tone: "accent"; emphasis: true }
                    NotchIconButton { theme: s.theme; icon: "folder"; focused: true }
                    NotchIconButton { theme: s.theme; icon: "image"; available: false }
                }
                Row {
                    spacing: 6
                    NotchIconButton { theme: s.theme; size: 24; icon: "refresh"; tone: "accent" }
                    NotchIconButton { theme: s.theme; size: 24; icon: "stop"; tone: "danger" }
                    NotchIconButton { theme: s.theme; size: 24; icon: "play_arrow"; tone: "success" }
                }
            }
        }
    }

    Component {
        id: cToggle
        Item {
            id: s
            property var theme
            property bool a: true
            property bool b: false
            implicitHeight: 20
            Row {
                spacing: 24
                NotchToggleSwitch {
                    theme: s.theme
                    checked: s.a
                    MouseArea { anchors.fill: parent; onClicked: s.a = !s.a }
                }
                NotchToggleSwitch {
                    theme: s.theme
                    checked: s.b
                    MouseArea { anchors.fill: parent; onClicked: s.b = !s.b }
                }
            }
        }
    }

    Component {
        id: cSeg
        Item {
            id: s
            property var theme
            property int idx: 0
            implicitHeight: 28
            NotchSegmentedControl {
                width: s.width
                theme: s.theme
                tabs: ["Dark", "Light"]
                currentIndex: s.idx
                onTabSelected: i => s.idx = i
            }
        }
    }

    Component {
        id: cField
        Column {
            id: s
            property var theme
            spacing: 8
            NotchTextField { width: s.width; theme: s.theme; icon: "plus"; placeholder: "dinner tomorrow 20:00" }
            NotchTextField { width: s.width; height: 34; theme: s.theme; icon: "search"; placeholder: "Add a city…"; text: "Lis" }
        }
    }

    Component {
        id: cPill
        Item {
            id: s
            property var theme
            implicitHeight: 56
            Column {
                spacing: 8
                Row {
                    spacing: 6
                    NotchPill { theme: s.theme; label: "All" }
                    NotchPill { theme: s.theme; label: "Active"; active: true }
                    NotchPill { theme: s.theme; label: "Stop"; danger: true }
                    NotchPill { theme: s.theme; label: "Start"; success: true }
                    NotchPill { theme: s.theme; label: "Focused"; focused: true }
                    NotchPill { theme: s.theme; label: "Off"; enabledBtn: false }
                }
                Row {
                    spacing: 6
                    NotchPill { theme: s.theme; icon: "wifi"; label: "Icon"; active: true }
                    NotchPill { theme: s.theme; label: "Compact"; compact: true }
                    NotchPill { theme: s.theme; label: "In a card"; inCard: true }
                }
            }
        }
    }

    Component {
        id: cButton
        Item {
            id: s
            property var theme
            implicitHeight: 118
            Column {
                width: s.width
                spacing: 10
                Row {
                    spacing: 10
                    NotchButton { theme: s.theme; kind: "neutral"; icon: "image"; text: "Add file" }
                    NotchButton { theme: s.theme; kind: "soft"; icon: "plus"; text: "New" }
                    NotchButton { theme: s.theme; kind: "primary"; text: "Save Theme" }
                }
                Row {
                    spacing: 10
                    NotchButton { theme: s.theme; kind: "neutral"; icon: "image"; text: "Keyboard focus"; focused: true }
                    NotchButton { theme: s.theme; kind: "primary"; text: "Saving…"; busy: true }
                }
                Item {
                    width: parent.width
                    height: 32
                    NotchButton { anchors.left: parent.left; theme: s.theme; icon: "image"; text: "Left" }
                    NotchButton { anchors.horizontalCenter: parent.horizontalCenter; theme: s.theme; kind: "soft"; text: "Center" }
                    NotchButton { anchors.right: parent.right; theme: s.theme; kind: "primary"; text: "Right" }
                }
            }
        }
    }

    // ------------------------------------------------------------------
    // Clock panel redesign proposals (temporary: delete once one is picked)
}
