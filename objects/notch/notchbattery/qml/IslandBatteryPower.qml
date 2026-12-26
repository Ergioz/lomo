// Power tab of the Battery panel: six `UiTile`s (38 high, entry `tile`) in two columns of one section, each running its action on a hold (instantly for Lock).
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

        component PowerTile: UiTile {
            id: pt
            required property int actionIndex
            readonly property var act: host.powerActions[actionIndex]
            readonly property bool holding: host.holdingIndex === actionIndex

            theme: tab.theme
            icon: tab.mapPowerIcon(act.icon)
            title: act.label
            status: (act.instant && !act.hold) ? "Instant" : (holding ? "Holding..." : "Hold 0.75s")
            danger: !!act.danger
            drillable: false
            current: host.powerFocusIndex === actionIndex
            holdProgress: holding ? host.holdProgress : 0
            pointerHovered: ptMouse.containsMouse
            pointerPressed: ptMouse.pressed

            // Above the tile's own click: an action here runs on a hold.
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

        UiSection {
            width: parent.width
            height: 138
            theme: tab.theme

            Grid {
                x: 6
                y: 6
                width: parent.width - 12
                columns: 2
                spacing: 6
                PowerTile { actionIndex: 0; width: (parent.width - 6) / 2 }
                PowerTile { actionIndex: 1; width: (parent.width - 6) / 2 }
                PowerTile { actionIndex: 2; width: (parent.width - 6) / 2 }
                PowerTile { actionIndex: 3; width: (parent.width - 6) / 2 }
                PowerTile { actionIndex: 4; width: (parent.width - 6) / 2 }
                PowerTile { actionIndex: 5; width: (parent.width - 6) / 2 }
            }
        }
    }
}
