// The decided switch (entry `switch`) as a real component: a 34 x 20 track (an exception to the size scale, chosen by the user), a 16px knob with an inset of 2. Off: solid `fgMuted` track, knob in the card colour with a 10px cross. On: `accent` track, `accentFg` knob with a 10px check. Purely visual like the kit's one: the parent row owns the click and flips `checked`.
import QtQuick

Rectangle {
    id: sw

    // A NotchTheme: the window chrome passes the system theme, the specimen the sample theme.
    property var theme
    property bool checked: false

    width: 34
    // Disabled (`enabled: false`, entry `interaction-states`): half opacity; the row that owns the click does not react.
    opacity: enabled ? 1 : 0.5
    height: 20
    radius: 10
    color: checked ? theme.accent : theme.fgMuted

    Behavior on color { ColorAnimation { duration: 150 } }

    Rectangle {
        y: 2
        x: sw.checked ? parent.width - width - 2 : 2
        width: 16
        height: 16
        radius: 8
        color: sw.checked ? sw.theme.accentFg : sw.theme.softCard
        Behavior on x { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
        Behavior on color { ColorAnimation { duration: 150 } }
        UiIcon {
            anchors.centerIn: parent
            theme: sw.theme
            size: 10
            name: sw.checked ? "check" : "close"
            color: sw.checked ? sw.theme.accent : sw.theme.fgMuted
        }
    }
}
