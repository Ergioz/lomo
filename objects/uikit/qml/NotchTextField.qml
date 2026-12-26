// Shared single-line text field: `theme.controlFill` well, 1px border that becomes a
// 1.5px accent outline while focused, optional leading icon and a placeholder.
// Escape is always handled: the owner decides what it does through `escaped`
// (clear the text, go back, release focus).
import QtQuick

Rectangle {
    id: field

    required property var theme
    property string icon: ""
    property string placeholder: ""
    property int fontSize: NotchMetrics.fontField
    property int maximumLength: 32767
    // Keep the placeholder visible while the field has focus but no text.
    property bool placeholderWhenFocused: false
    property alias text: input.text
    readonly property bool hasFocus: input.activeFocus

    signal accepted()
    signal escaped()
    signal edited()
    signal upPressed()
    signal downPressed()
    // Every key press, before the specific handlers: set `event.accepted` to
    // take it (the launcher uses this for arrows, Tab, Shift+Enter, Ctrl+G).
    signal keyPressed(var event)

    property var deferredFocusGuard: null

    function focusField() {
        input.forceActiveFocus();
    }

    // Focus after a pane slide-in settles (120ms), optionally guarded by a
    // predicate so a tab switch mid-transition does not steal focus back.
    function focusDeferred(guardFn) {
        deferredFocusGuard = guardFn || null;
        focusDelayTimer.restart();
    }

    Timer {
        id: focusDelayTimer
        interval: 120
        onTriggered: {
            if (!field.deferredFocusGuard || field.deferredFocusGuard()) {
                field.focusField();
            }
        }
    }

    // Type into the field on behalf of the user (keys that arrived elsewhere):
    // append at the end, or drop the last character, then report an edit.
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

    implicitHeight: 38
    radius: 10
    color: theme.controlFill(field)
    border.width: input.activeFocus ? 1.5 : 1
    border.color: input.activeFocus ? theme.accent : theme.softBorder

    NotchGlyph {
        id: lead
        x: 12
        anchors.verticalCenter: parent.verticalCenter
        visible: field.icon !== ""
        name: field.icon
        size: NotchMetrics.iconMedium
        color: input.activeFocus ? theme.accent : theme.fgMuted
    }

    TextInput {
        id: input
        anchors.left: lead.visible ? lead.right : parent.left
        anchors.leftMargin: lead.visible ? 8 : 12
        anchors.right: parent.right
        anchors.rightMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        color: theme.fg
        selectionColor: theme.withAlpha(theme.accent, 0.35)
        font.family: theme.uiFontFamily
        font.pixelSize: field.fontSize
        maximumLength: field.maximumLength
        clip: true
        onTextEdited: field.edited()
        // One handler so `keyPressed` always sees the key first: a specific
        // `Keys.onReturnPressed` would take the event before it.
        Keys.onPressed: event => {
            field.keyPressed(event);
            if (event.accepted) return;
            switch (event.key) {
            case Qt.Key_Return: field.accepted(); break;
            case Qt.Key_Up: field.upPressed(); break;
            case Qt.Key_Down: field.downPressed(); break;
            default: return;
            }
            event.accepted = true;
        }
        // Escape has its own handler (every field must handle it): it also
        // goes through `keyPressed` first.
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
            color: theme.fgMuted
            opacity: 0.7
            font.family: theme.uiFontFamily
            font.pixelSize: field.fontSize
        }
    }
}
