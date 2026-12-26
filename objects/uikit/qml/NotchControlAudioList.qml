// PipeWire device picker sub-view shared by the Audio Output (sinks) and
// Microphone Input (sources) drill-downs of the battery panel's Control tab.
// The parent owns the device models, the default-device tracking and the
// keyboard focus index; this view only renders and reports clicks.
import QtQuick
import "ui"

NotchViewPane {
    id: view

    required property var theme
    // Device list (PipeWire nodes) and the currently selected default device.
    property var devices: []
    property var defaultDevice: null
    // Row icon for non-default devices, plus empty-state / fallback labels.
    property string iconName: "volume_up"
    property string emptyText: "No audio outputs available"
    property string fallbackName: "Audio Output"
    // True while this sub-view is the one receiving keyboard navigation.
    property bool viewFocused: false
    property int focusIndex: 0
    property int hoveredIndex: -1
    property bool hintsExpanded: false
    onFocusIndexChanged: hoveredIndex = -1
    onViewFocusedChanged: if (!viewFocused) hoveredIndex = -1
    // Optional small section label above the card, and an opt-out for the
    // built-in shortcut footer when a parent panel supplies its own.
    property string title: ""
    property bool showFooter: true
    // True when the list sits on a page card: a section instead of a card of its own.
    property bool asSection: false
    property int maxRows: 5
    // Row label and identity hooks so non-PipeWire lists (MPRIS players) can
    // reuse the same picker.
    property var labelOf: d => d.nickname || d.description || d.name || view.fallbackName
    property var sameDevice: (a, b) => a.id === b.id

    // 30px UiListRow + 4px gap, plus 6px top/bottom inset (30*n + 4*(n-1) + 12 = 34*n + 8).
    readonly property real listHeight: Math.min(Math.max(devices.length, 1), maxRows) * 34 + 8
    readonly property real titleHeight: title !== "" ? sectionLbl.implicitHeight + 4 : 0
    readonly property real contentHeight: titleHeight + listHeight
    readonly property alias listView: deviceList
    // Footer rows: a single row, only the keys that act on this list.
    readonly property var hintRows: [
        [
            { key: "↑↓", label: "Move" },
            { key: "␣/↵", label: "Select" },
            { key: "Esc", label: "Back" }
        ]
    ]

    signal deviceClicked(var device, int index)
    signal hintsToggleRequested()

    Column {
        anchors.fill: parent
        spacing: 4

        Rectangle {
            width: parent.width
            height: view.contentHeight
            // On a page card (entry `surfaces`) the list is a section; on a panel that is not on the structure yet it stays a card.
            radius: view.asSection ? 6 : 12
            color: view.asSection ? view.theme.sectionFill : view.theme.cardFill
            readonly property bool uiSection: view.asSection

            // The title sits inside the block it names.
            UiSectionLabel {
                id: sectionLbl
                visible: view.title !== ""
                x: 12
                y: 8
                theme: view.theme
                text: view.title
            }

            ListView {
                id: deviceList
                anchors.fill: parent
                anchors.margins: 6
                anchors.topMargin: 6 + view.titleHeight
                model: view.devices
                clip: true
                spacing: 4
                boundsBehavior: Flickable.StopAtBounds

                delegate: UiListRow {
                    id: row
                    required property var modelData
                    required property int index
                    width: ListView.view.width
                    theme: view.theme
                    icon: view.iconName
                    title: view.labelOf(modelData)
                    selected: view.defaultDevice !== null && view.sameDevice(modelData, view.defaultDevice)
                    current: view.hoveredIndex === index
                    keyboardFocused: view.viewFocused && view.focusIndex === index
                    onPointerMoved: view.hoveredIndex = index
                    onPointerLeft: if (view.hoveredIndex === index) view.hoveredIndex = -1
                    onClicked: view.deviceClicked(modelData, index)
                }

                Text {
                    anchors.centerIn: parent
                    visible: view.devices.length === 0
                    text: view.emptyText
                    color: view.theme.fgMuted
                    font.family: view.theme.uiFontFamily
                    font.pixelSize: NotchMetrics.fontBody
                }
            }
        }

        NotchHintFooter {
            visible: view.showFooter
            width: parent.width
            theme: view.theme
            expanded: view.hintsExpanded
            onToggleRequested: view.hintsToggleRequested()
            rows: view.hintRows
        }
    }
}
