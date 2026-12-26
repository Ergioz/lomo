// The decided single-line text field (entry `text-field`) as a real component: 38 high (26 when `dense`), borderless `softDeep` well, concentric radius (6 in notch cards, 4 in window cards), leading 16px `UiIcon`, optional trailing `shortcutKey` keycap (`r4`, `softCard`), and a 2px round-ended accent line along the bottom edge while focused.
import QtQuick

Rectangle {
    id: field

    required property var theme
    property string icon: ""
    property string placeholder: ""
    property string shortcutKey: ""
    property bool dense: false
    property alias text: input.text
    property int fontSize: 12
    property int fieldRadius: 6
    property int maximumLength: 32767
    property bool placeholderWhenFocused: false
    // Optional preview flag so specimens can show the focus line without stealing keyboard focus.
    property bool previewFocused: false
    property bool echoPassword: false
    property int trailingInset: 0
    property var nextFocusItem: null
    // A warning about this field or its form: it takes the text's place, after a `warning` icon, until the owner clears it (on `edited`). The text is kept.
    property string message: ""
    readonly property bool warned: message !== ""
    property real offset: 0
    property bool moving: false
    readonly property bool hasFocus: input.activeFocus || previewFocused
    readonly property bool inputActiveFocus: input.activeFocus

    signal accepted()
    signal escaped()
    signal edited()
    signal upPressed()
    signal downPressed()
    // Every key press, before the field's own handling: set `event.accepted` to take it (the launcher uses this for arrows, Tab, Shift+Enter, Ctrl+G).
    signal keyPressed(var event)

    // Type into the field on behalf of the user (keys that arrived elsewhere): append at the end, or drop the last character, then report an edit.
    function insertText(t) {
        input.forceActiveFocus();
        input.cursorPosition = input.length;
        input.insert(input.cursorPosition, t);
        field.edited();
    }
    function backspace() {
        input.forceActiveFocus();
        if (input.length === 0) return;
        input.remove(input.length - 1, input.length);
        field.edited();
    }

    function focusField() {
        input.forceActiveFocus();
    }

    // Focus after a pane slide-in settles (120 ms), only if `guard` still says so.
    property var deferredFocusGuard: null
    function focusDeferred(guard) {
        deferredFocusGuard = guard || null;
        focusDelay.restart();
    }
    Timer {
        id: focusDelay
        interval: 120
        onTriggered: if (!field.deferredFocusGuard || field.deferredFocusGuard()) field.focusField()
    }

    function clearFocus() {
        input.focus = false;
    }

    function selectAll() {
        input.selectAll();
    }

    implicitWidth: 260
    implicitHeight: dense ? 26 : 38
    height: dense ? 26 : 38
    radius: fieldRadius
    color: theme.controlFill(field)
    opacity: enabled ? 1.0 : 0.5

    // 2px round-ended bottom accent line while focused (inset 6px from the corners).
    Rectangle {
        visible: field.enabled && field.hasFocus
        anchors.bottom: parent.bottom
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.leftMargin: 6
        anchors.rightMargin: 6
        height: 2
        radius: 1
        color: field.theme.accent
    }

    UiIcon {
        id: lead
        x: field.dense ? 8 : 12
        anchors.verticalCenter: parent.verticalCenter
        visible: field.warned || field.icon !== ""
        theme: field.theme
        name: field.warned ? "warning" : field.icon
        size: 16
        color: field.enabled && field.hasFocus && !field.warned ? field.theme.accent : field.theme.fgMuted
    }

    Rectangle {
        id: keycap
        visible: field.shortcutKey !== "" && !field.hasFocus && input.text === ""
        anchors.right: parent.right
        anchors.rightMargin: 6
        anchors.verticalCenter: parent.verticalCenter
        width: Math.max(18, keycapTxt.implicitWidth + 10)
        height: 16
        radius: 4
        color: field.theme.softCard

        Text {
            id: keycapTxt
            anchors.centerIn: parent
            text: field.shortcutKey
            color: field.theme.fgMuted
            font.family: field.theme.uiFontFamily
            font.pixelSize: 9
            font.weight: Font.Bold
        }
    }

    TextInput {
        id: input
        anchors.left: lead.visible ? lead.right : parent.left
        anchors.leftMargin: lead.visible ? (field.dense ? 6 : 8) : (field.dense ? 8 : 12)
        anchors.right: keycap.visible ? keycap.left : parent.right
        anchors.rightMargin: (keycap.visible ? 6 : (field.dense ? 8 : 12)) + field.trailingInset
        anchors.verticalCenter: parent.verticalCenter
        enabled: field.enabled
        color: field.theme.fg
        selectionColor: field.theme.withAlpha(field.theme.accent, 0.35)
        font.family: field.theme.uiFontFamily
        font.pixelSize: field.fontSize
        echoMode: field.echoPassword ? TextInput.Password : TextInput.Normal
        maximumLength: field.maximumLength
        clip: true
        opacity: field.warned ? 0 : 1
        onTextEdited: field.edited()
        // One handler, so `keyPressed` sees the key first: a specific `Keys.onReturnPressed` would take the event before it.
        Keys.onPressed: event => {
            field.keyPressed(event);
            if (event.accepted) return;
            switch (event.key) {
            case Qt.Key_Return:
            case Qt.Key_Enter: field.accepted(); break;
            case Qt.Key_Up: field.upPressed(); break;
            case Qt.Key_Down: field.downPressed(); break;
            case Qt.Key_Tab:
                if (!field.nextFocusItem || !field.nextFocusItem.focusField) return;
                field.nextFocusItem.focusField();
                break;
            default: return;
            }
            event.accepted = true;
        }
        // Escape has its own handler (every field must handle it): it goes through `keyPressed` first too.
        Keys.onEscapePressed: event => {
            field.keyPressed(event);
            if (!event.accepted) field.escaped();
            event.accepted = true;
        }

        Text {
            anchors.fill: parent
            verticalAlignment: Text.AlignVCenter
            visible: input.text === "" && (field.placeholderWhenFocused || !input.activeFocus)
            text: field.placeholder
            color: field.theme.fgMuted
            opacity: 0.7
            font.family: field.theme.uiFontFamily
            font.pixelSize: field.fontSize
            elide: Text.ElideRight
        }
    }

    // The warning: one too long scrolls once, then is cut, like the title of `cover-plate`.
    Item {
        id: warning
        anchors.fill: input
        visible: field.warned
        clip: true

        Text {
            id: warningText
            x: -field.offset
            width: field.moving ? implicitWidth : warning.width
            anchors.verticalCenter: parent.verticalCenter
            text: field.message
            color: field.theme.fgMuted
            font.family: field.theme.uiFontFamily
            font.pixelSize: field.fontSize
            elide: field.moving ? Text.ElideNone : Text.ElideRight
        }
        Text {
            visible: field.moving
            x: warningText.x + warningText.implicitWidth + 24
            anchors.verticalCenter: parent.verticalCenter
            text: field.message
            color: warningText.color
            font: warningText.font
        }
    }

    // One pass of the warning, if it does not fit: when it appears, and again on the pointer over the field.
    function replay() {
        run.stop();
        offset = 0;
        moving = false;
        if (warned && warningText.implicitWidth > warning.width) run.start();
    }
    onMessageChanged: Qt.callLater(replay)
    Component.onCompleted: Qt.callLater(replay)

    HoverHandler {
        onHoveredChanged: if (hovered && !run.running) field.replay()
    }

    SequentialAnimation {
        id: run
        PauseAnimation { duration: 1200 }
        ScriptAction { script: field.moving = true }
        NumberAnimation { target: field; property: "offset"; from: 0; to: warningText.implicitWidth + 24; duration: (warningText.implicitWidth + 24) / 30 * 1000 }
        ScriptAction { script: { field.moving = false; field.offset = 0; } }
    }

    MouseArea {
        anchors.fill: parent
        enabled: field.enabled && !input.activeFocus
        cursorShape: Qt.IBeamCursor
        onPressed: mouse => {
            input.forceActiveFocus();
            mouse.accepted = false;
        }
    }
}
