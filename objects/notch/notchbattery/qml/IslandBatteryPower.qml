// Power tab of the Battery panel: 2x3 vertical action grid (64px tall, radius 12,
// centered 26px icon well above title + status, holdProgress sweep clipped to r12,
// danger glyph & status on Reboot/Shutdown, no solid accent fill).
// Split out of IslandBatteryPanel.qml; all state lives in the panel (`host`).
import QtQuick
import "../../../uikit/qml"
import "../../../uikit/qml/ui"

NotchViewPane {
    id: tab

    // The Battery panel that owns state, keyboard focus and daemon commands.
    required property var host
    readonly property var theme: host.theme

    anchors.fill: parent
    active: host.tabIndex === host.tabPower
    slideDirection: host.viewSlideDir

    readonly property var hintRows: [
        [
            { key: "↑↓←→", label: "Move" },
            { key: "↵", label: "Run / Hold" },
            { key: "U/L/S/E/R/P", label: "Direct" }
        ],
        NotchFormat.tabsHintRow
    ]

    function mapPowerIcon(n) {
        const m = {
            "suspend": "bedtime",
            "reboot": "restart_alt",
            "power": "power_settings_new"
        };
        return m[n] || n;
    }

    Column {
        anchors.fill: parent
        spacing: 6

        component PowerTile: Rectangle {
            id: pt
            required property int actionIndex
            readonly property var act: host.powerActions[actionIndex]
            readonly property bool holding: host.holdingIndex === actionIndex
            readonly property bool danger: !!act.danger
            readonly property bool kbdFocused: host.powerFocusIndex === actionIndex
            readonly property bool hot: kbdFocused || ptMouse.containsMouse
            readonly property real progress: holding ? host.holdProgress : 0

            height: 64
            radius: 12
            color: hot ? tab.theme.softHover : tab.theme.softCard
            scale: ptMouse.pressed ? 0.98 : 1.0
            Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }

            // Hold-to-confirm sweep clipped cleanly to the card's r12 shape.
            Item {
                visible: pt.progress > 0
                width: pt.width * pt.progress
                height: pt.height
                clip: true

                Rectangle {
                    width: pt.width
                    height: pt.height
                    radius: 12
                    color: pt.danger ? tab.theme.softDangerFill : tab.theme.softAccentFill
                }
            }

            // Pressed overlay (entry `interaction-states`).
            Rectangle {
                anchors.fill: parent
                radius: 12
                visible: ptMouse.pressed
                color: Qt.rgba(tab.theme.fg.r, tab.theme.fg.g, tab.theme.fg.b, 0.10)
            }

            // 2px left focus bar (entry `interaction-states`: :focus-visible).
            Rectangle {
                visible: pt.kbdFocused
                x: 0
                anchors.verticalCenter: parent.verticalCenter
                width: 2
                height: Math.max(12, parent.height - 24)
                radius: 1
                color: pt.danger ? tab.theme.danger : tab.theme.accent
            }

            Column {
                anchors.centerIn: parent
                spacing: 3

                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: 26
                    height: 26
                    radius: 8 // audit-ok: icon well picked in Open issues (option C); tooltip not needed, every card has a text label
                    color: tab.theme.softIconWell

                    UiIcon {
                        anchors.centerIn: parent
                        theme: tab.theme
                        name: tab.mapPowerIcon(pt.act.icon)
                        size: 16
                        color: pt.danger ? tab.theme.danger : (pt.hot ? tab.theme.fg : tab.theme.fgMuted)
                    }
                }

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: pt.act.label
                    color: tab.theme.fg
                    font.family: tab.theme.uiFontFamily
                    font.pixelSize: 11
                    font.weight: Font.DemiBold
                }

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: (pt.act.instant && !pt.act.hold) ? "Instant"
                        : (pt.holding ? "Holding..." : "Hold 0.75s")
                    color: pt.danger ? tab.theme.danger : tab.theme.fgMuted
                    font.family: tab.theme.uiFontFamily
                    font.pixelSize: 10
                    font.weight: Font.Medium
                }
            }

            MouseArea {
                id: ptMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onPressed: host.startHold(pt.actionIndex, true)
                onReleased: host.cancelHold()
                onCanceled: host.cancelHold()
            }
        }

        Row {
            width: parent.width
            spacing: 6
            PowerTile { actionIndex: 0; width: (parent.width - 6) / 2 }
            PowerTile { actionIndex: 1; width: (parent.width - 6) / 2 }
        }
        Row {
            width: parent.width
            spacing: 6
            PowerTile { actionIndex: 2; width: (parent.width - 6) / 2 }
            PowerTile { actionIndex: 3; width: (parent.width - 6) / 2 }
        }
        Row {
            width: parent.width
            spacing: 6
            PowerTile { actionIndex: 4; width: (parent.width - 6) / 2 }
            PowerTile { actionIndex: 5; width: (parent.width - 6) / 2 }
        }

        NotchHintFooter {
            width: parent.width
            theme: host.theme
            expanded: host.hintsExpanded
            onToggleRequested: host.hintsExpanded = !host.hintsExpanded
            rows: tab.hintRows
        }
    }
}
