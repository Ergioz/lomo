// The decided small text button (entry `button`) as a real component: 26 high (30 when not dense), radius 6, a `softDeep` fill and a `fg` label at rest; the current item (pointer or keys, one look) is the `softHover` tone only, with no line; Enter or Space press it from the keyboard. A `main` button is the main action of a view: the neutral fill with an accent label (chosen 2026-12-23, never a fill); a `danger` one has a red label and, when `armed`, the soft danger fill. Padding 8 on each side (chosen 2026-12-22); with an icon (`icon: "refresh"`, 16, at the left, the colour of the label) 6 at the icon side and a gap of 4 (chosen 2026-12-23). When `busy`, a rotating 16px `progress_activity` glyph replaces the content at the same width and full opacity, clicks are blocked, keyboard focus is skipped (like disabled, decided 2026-12-23), and a `UiTooltip` shows `busyText` (or `text`) on hover.
import QtQuick

FocusScope {
    id: btn

    // A NotchTheme: the window chrome passes the system theme, the specimen the sample theme.
    property var theme
    property string text: ""
    // The main action of a view: a neutral button with the label in accent (entry `button`); never a fill.
    property bool main: false
    // A destructive action: a red label at rest; `armed` (after the first press, the label asks for confirmation) adds the soft danger fill.
    property bool danger: false
    property bool armed: false
    // A waiting action (chosen 2026-12-23, option A of the busy prototype): spinner replaces content, width stays locked, opacity stays 1, tooltip names the button.
    property bool busy: false
    // Optional tooltip label while busy; defaults to `text`.
    property string busyText: ""
    // 26 high for dense places; 30 otherwise (the size scale).
    property bool dense: true
    // The current item: under the pointer or reached with the keys. A specimen may set it.
    property bool current: false
    property int hPad: 8
    // The optional icon at the left of the label (a Material Symbols name, 16, outlined).
    property string icon: ""
    // Chosen 2026-12-23 (option B of the button-icon prototype): 6 at the icon side, 4 between icon and label; 8 at the label side.
    property int iconPad: 6
    property int iconGap: 4
    readonly property bool hasIcon: icon !== ""
    readonly property real contentW: hasIcon ? 16 + iconGap + label.implicitWidth : label.implicitWidth
    readonly property string effectiveTip: busyText !== "" ? busyText : text
    property bool tipShown: false
    signal clicked()

    implicitWidth: hasIcon ? iconPad + contentW + hPad : contentW + 2 * hPad
    implicitHeight: dense ? 26 : 30
    readonly property bool interactive: enabled && !busy
    activeFocusOnTab: interactive
    readonly property bool hot: interactive && (current || pointer.containsMouse || activeFocus)
    // Disabled (`enabled: false`, entry `interaction-states`): half opacity, no hover, no click, not reachable with the keys (the item's own `enabled` takes the pointer and the focus away). Busy stays at full opacity and skips keyboard focus.
    opacity: enabled ? 1 : 0.5
    // Pressed (entry `interaction-states`): a 10 percent layer of `fg` over the fill and a scale of 0.98, 120 ms.
    scale: (interactive && pointer.pressed) ? 0.98 : 1.0
    Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }

    onBusyChanged: {
        if (!busy) {
            tipWait.stop();
            tipShown = false;
        }
    }
    onActiveFocusChanged: {
        if (!pointer.containsMouse) {
            tipWait.stop();
            tipShown = false;
        }
    }

    Keys.onReturnPressed: if (interactive) clicked()
    Keys.onEnterPressed: if (interactive) clicked()
    Keys.onSpacePressed: if (interactive) clicked()

    Rectangle {
        anchors.fill: parent
        radius: 6
        color: btn.danger && btn.armed ? btn.theme.softDanger
            : (btn.hot ? btn.theme.hoverFill(btn) : btn.theme.controlFill(btn))
    }
    Rectangle {
        anchors.fill: parent
        radius: 6
        visible: btn.interactive && pointer.pressed
        color: Qt.rgba(btn.theme.fg.r, btn.theme.fg.g, btn.theme.fg.b, 0.10)
    }
    Rectangle {
        visible: btn.interactive && (btn.current || btn.activeFocus)
        x: 0
        anchors.verticalCenter: parent.verticalCenter
        width: 2
        height: Math.min(20, Math.max(12, parent.height * 0.48))
        radius: 1
        color: btn.danger ? btn.theme.danger : btn.theme.accent
    }
    UiIcon {
        id: spinner
        visible: btn.busy
        anchors.centerIn: parent
        theme: btn.theme
        name: "progress_activity"
        size: 16
        color: label.color
        rotation: 40

        RotationAnimator on rotation {
            running: spinner.visible
            from: 40
            to: 400
            duration: 900
            loops: Animation.Infinite
        }
    }
    UiIcon {
        id: glyph
        visible: btn.hasIcon && !btn.busy
        x: btn.iconPad + (btn.width - btn.implicitWidth) / 2
        anchors.verticalCenter: parent.verticalCenter
        theme: btn.theme
        name: btn.icon
        size: 16
        color: label.color
    }
    Text {
        id: label
        visible: !btn.busy
        x: btn.hasIcon ? glyph.x + 16 + btn.iconGap : (btn.width - label.implicitWidth) / 2
        anchors.verticalCenter: parent.verticalCenter
        text: btn.text
        color: btn.main ? btn.theme.accent : (btn.danger ? btn.theme.danger : btn.theme.fg)
        font.family: btn.theme.uiFontFamily
        font.pixelSize: 11
        font.weight: Font.DemiBold
    }
    MouseArea {
        id: pointer
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: btn.interactive ? Qt.PointingHandCursor : Qt.ArrowCursor
        onEntered: {
            if (btn.busy) tipWait.restart();
        }
        onExited: {
            tipWait.stop();
            if (!btn.activeFocus) btn.tipShown = false;
        }
        onClicked: if (btn.interactive) btn.clicked()
    }
    Timer {
        id: tipWait
        interval: 500
        onTriggered: btn.tipShown = btn.busy && pointer.containsMouse
    }
    UiTooltip {
        theme: btn.theme
        shown: btn.busy && btn.tipShown && btn.effectiveTip !== ""
        label: btn.effectiveTip
        anchorX: 0
        anchorY: 0
        anchorW: btn.width
        anchorH: btn.height
        prefer: "below"
        gap: 4
    }
}
