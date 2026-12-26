// The decided icon button (entry `icon-button`) as a real component: a square 26 (dense) or 30, radius 6, a `softDeep` fill at rest, a 16px outlined glyph in `fgMuted`; the current item (pointer or keys, one look) is the `softHover` tone with the glyph in `fg`; the keys add a 2px accent line on the left edge. Pressed, disabled and the tooltip follow the entries `interaction-states` and `tooltip`: a 10 percent layer and 0.98 while held, `enabled: false` is 0.5 and takes the pointer and the keys away, and `label` (the accessible name) is also the tooltip, after 500 ms for the pointer and at once for the keys. The glyph colour is the only thing a tone changes (muted, accent, danger, success), nothing is ever filled; the toggled state and the glyph size are still open.
import QtQuick

FocusScope {
    id: btn

    // A NotchTheme: the window chrome passes the system theme, the specimen the sample theme.
    property var theme
    // The Material Symbols ligature name of the glyph.
    property string icon: ""
    // What the button does: its accessible name and its tooltip.
    property string label: ""
    // Optional keyboard shortcut(s) shown as keycaps after the tooltip label ("R", "Ctrl K", ...).
    property string keys: ""
    // The glyph colour, the only thing a tone changes (entry `icon-button`): "muted" (default), "accent" (the main action or a highlighted one), "danger" (a destructive action; arms first, the owner sets `armed`), "success" (a start).
    property string tone: "muted"
    // A destructive button after its first press: the soft danger fill. The owner arms and confirms.
    property bool armed: false
    // The on state of a view switch (the sidebar is open, a list is grouped, a radio is on): a `softAccent` fill and the glyph in accent (entry `icon-button`). The owner sets it.
    property bool on: false
    // 26 for dense places (a notch card, a header strip), 30 otherwise (the size scale).
    property bool dense: true
    // The current item: under the pointer or reached with the keys. A specimen may set it.
    property bool current: false
    signal clicked()

    implicitWidth: dense ? 26 : 30
    implicitHeight: dense ? 26 : 30
    width: implicitWidth
    height: implicitHeight
    activeFocusOnTab: true
    readonly property bool hot: enabled && (current || pointer.containsMouse || activeFocus)
    opacity: enabled ? 1 : 0.5
    scale: pointer.pressed ? 0.98 : 1.0
    Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
    Accessible.role: Accessible.Button
    Accessible.name: label

    Keys.onReturnPressed: clicked()
    Keys.onEnterPressed: clicked()
    Keys.onSpacePressed: clicked()

    Rectangle {
        anchors.fill: parent
        radius: 6
        color: btn.armed ? btn.theme.softDanger : btn.hot ? btn.theme.hoverFill(btn) : btn.on ? btn.theme.softAccent : btn.theme.controlFill(btn)
    }
    Rectangle {
        anchors.fill: parent
        radius: 6
        visible: pointer.pressed
        color: Qt.rgba(btn.theme.fg.r, btn.theme.fg.g, btn.theme.fg.b, 0.10)
    }
    Rectangle {
        visible: btn.enabled && (btn.current || btn.activeFocus)
        x: 0
        anchors.verticalCenter: parent.verticalCenter
        width: 2
        height: Math.min(20, Math.max(12, parent.height * 0.48))
        radius: 1
        color: btn.tone === "danger" ? btn.theme.danger : btn.theme.accent
    }
    UiIcon {
        anchors.centerIn: parent
        theme: btn.theme
        name: btn.icon
        size: 16
        color: (btn.tone === "accent" || btn.on) ? btn.theme.accent
            : btn.tone === "danger" ? btn.theme.danger
            : btn.tone === "success" ? btn.theme.success
            : (btn.hot ? btn.theme.fg : btn.theme.fgMuted)
    }
    MouseArea {
        id: pointer
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: btn.clicked()
    }

    // The tooltip (entry `tooltip`): 500 ms for the pointer, at once for the keys.
    property bool tipShown: false
    readonly property bool wantTip: hot && label !== ""
    onWantTipChanged: {
        tipWait.stop();
        if (!wantTip) tipShown = false;
        else if (!pointer.containsMouse) tipShown = true;
        else tipWait.start();
    }
    Timer {
        id: tipWait
        interval: 500
        onTriggered: btn.tipShown = btn.wantTip
    }
    UiTooltip {
        theme: btn.theme
        shown: btn.tipShown && btn.wantTip
        label: btn.label
        keys: btn.keys
        anchorX: 0
        anchorY: 0
        anchorW: btn.width
        anchorH: btn.height
    }
}
