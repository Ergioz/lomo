// The decided toggle tile (entry `tile`) as a real component: 38 high on one line, radius 12, an icon well of 22 (inset 8) at the left, the title (11 semibold) over the status (10, muted, accent when on) and, when it opens a sub-view, a 16 chevron at the right. Rest is `softCard`, on is `softAccent` with a `softAccentFill` well, an accent glyph and an accent status; the current item (pointer or keys, one look) is a tone only: `softHover` on an off tile, the soft accent mixed with 8 percent of `fg` on an on tile (an accepted exception, no line); a danger tile has the glyph and the status in danger; a hold in progress (`holdProgress`) is a fill sweeping from the left; pressed is a 10 percent layer and 0.98, disabled is 0.5 and takes the pointer and the keys away. A click on the body emits `toggled`, a click on the chevron `drilldown`. Two tiles share a row, or one fills it.
import QtQuick

FocusScope {
    id: tile

    // A NotchTheme: the window chrome passes the system theme, the specimen the sample theme.
    property var theme
    // The Material Symbols ligature name of the glyph.
    property string icon: ""
    property string title: ""
    // One short word or name ("Off", "Home 5G"); cut with an ellipsis first.
    property string status: ""
    // The tile is on: the soft accent fill, the accent well, the accent status.
    property bool active: false
    // Shows the chevron that opens a sub-view.
    property bool drillable: true
    // An irreversible action (Reboot, Shutdown): the glyph and the status in `danger`, as the danger button has its label (entry `button`).
    property bool danger: false
    // A hold-to-confirm in progress, 0 to 1 (the Power tiles): a fill sweeps from the left over the tile, soft red for a danger tile and soft accent otherwise (chosen 2026-12-23, option A of the tile-hold prototype). The owner runs the 750 ms timer.
    property real holdProgress: 0
    // The current item: under the pointer or reached with the keys. A specimen may set it.
    property bool current: false
    // Optional external pointer state when an owner overlays a custom MouseArea (e.g. hold-to-confirm Power tiles).
    property bool pointerHovered: false
    property bool pointerPressed: false
    signal toggled()
    signal drilldown()

    implicitWidth: 160
    implicitHeight: 38
    activeFocusOnTab: true
    readonly property bool bodyHot: enabled && (current || body.containsMouse || pointerHovered || activeFocus)
    readonly property bool chevronHot: enabled && drillable && chevron.containsMouse
    readonly property bool hot: bodyHot || chevronHot
    opacity: enabled ? 1 : 0.5
    scale: (body.pressed || pointerPressed) ? 0.98 : 1.0
    Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
    Accessible.role: Accessible.Button
    Accessible.name: title + (status !== "" ? ", " + status : "")

    Keys.onReturnPressed: toggled()
    Keys.onEnterPressed: toggled()
    Keys.onSpacePressed: toggled()
    Keys.onRightPressed: if (drillable) drilldown()

    Rectangle {
        anchors.fill: parent
        radius: 12
        color: tile.active ? (tile.bodyHot ? tile.theme.mixColors(tile.theme.softAccent, tile.theme.fg, 0.08) : tile.theme.softAccent) : (tile.bodyHot ? tile.theme.hoverFill(tile) : tile.theme.softCard)
    }
    // The hold in progress: the sweep.
    Item {
        visible: tile.holdProgress > 0
        width: tile.width * tile.holdProgress
        height: tile.height
        clip: true
        Rectangle { width: tile.width; height: tile.height; radius: 12; color: tile.danger ? tile.theme.softDangerFill : tile.theme.softAccentFill }
    }
    Rectangle {
        anchors.fill: parent
        radius: 12
        visible: body.pressed || tile.pointerPressed
        color: Qt.rgba(tile.theme.fg.r, tile.theme.fg.g, tile.theme.fg.b, 0.10)
    }
    Rectangle {
        visible: tile.enabled && (tile.current || tile.activeFocus)
        x: 0
        anchors.verticalCenter: parent.verticalCenter
        width: 2
        height: Math.min(20, Math.max(12, parent.height * 0.48))
        radius: 1
        color: tile.danger ? tile.theme.danger : tile.theme.accent
    }
    Rectangle {
        id: well
        x: 8
        anchors.verticalCenter: parent.verticalCenter
        width: 22
        height: 22
        radius: 8
        color: tile.active ? tile.theme.softAccentFill : tile.theme.softIconWell
        UiIcon { anchors.centerIn: parent; theme: tile.theme; name: tile.icon; size: 16; color: tile.danger ? tile.theme.danger : (tile.active ? tile.theme.accent : tile.theme.fgMuted) }
    }
    Column {
        x: 8 + 22 + 8
        anchors.verticalCenter: parent.verticalCenter
        width: tile.width - x - (tile.drillable ? 8 + 16 + 4 : 8)
        Text {
            width: parent.width
            text: tile.title
            elide: Text.ElideRight
            color: tile.theme.fg
            font.family: tile.theme.uiFontFamily
            font.pixelSize: 11
            font.weight: Font.DemiBold
        }
        Text {
            width: parent.width
            text: tile.status
            elide: Text.ElideRight
            color: tile.danger ? tile.theme.danger : (tile.active ? tile.theme.accent : tile.theme.fgMuted)
            font.family: tile.theme.uiFontFamily
            font.pixelSize: 10
            font.weight: Font.Medium
        }
    }
    // Chevron hover pill (entry `tile`, decided 2026-12-24 option B): 22x22 radius 8, symmetric with left icon well.
    // Lights only on chevron hover (not the tile body), distinguishing drilldown from toggle.
    Rectangle {
        visible: tile.drillable && tile.chevronHot
        x: tile.width - 8 - 16 - 3
        anchors.verticalCenter: parent.verticalCenter
        width: 22
        height: 22
        radius: 8
        color: tile.active
            ? Qt.rgba(tile.theme.fg.r, tile.theme.fg.g, tile.theme.fg.b, 0.18)
            : Qt.rgba(tile.theme.fg.r, tile.theme.fg.g, tile.theme.fg.b, 0.16)
    }
    UiIcon {
        visible: tile.drillable
        x: tile.width - 8 - 16
        anchors.verticalCenter: parent.verticalCenter
        theme: tile.theme
        name: "chevron_right"
        size: 16
        color: tile.hot ? tile.theme.fg : tile.theme.fgMuted
    }
    MouseArea {
        id: body
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: tile.toggled()
    }
    // The chevron's own target: 26 wide at the right edge, above the body.
    MouseArea {
        id: chevron
        visible: tile.drillable
        x: tile.width - 30
        width: 30
        height: parent.height
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: tile.drilldown()
    }
}
