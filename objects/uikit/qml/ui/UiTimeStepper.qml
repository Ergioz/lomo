// The decided time stepper (entry `time-stepper`) as a real component: two dense icon buttons around the label and the time, no box, 26 high. The owner holds the time and applies `stepped`.
import QtQuick

Item {
    id: stepper

    // A NotchTheme: the window chrome passes the system theme, the specimen the sample theme.
    property var theme
    property string label: ""
    // Minutes from midnight.
    property int minutes: 0
    property int step: 15
    // The button the owner's keys are on.
    property bool earlierCurrent: false
    property bool laterCurrent: false
    // Off but still usable: only the text is muted, so the buttons' tooltips stay opaque.
    property bool dimmed: false

    // Minutes to add, negative for earlier; the owner wraps over midnight.
    signal stepped(int delta)

    implicitWidth: 136
    implicitHeight: 26
    opacity: enabled ? 1 : 0.5

    UiIconButton {
        theme: stepper.theme
        icon: "remove"
        label: stepper.label + " " + stepper.step + " minutes earlier"
        current: stepper.earlierCurrent
        onClicked: stepper.stepped(-stepper.step)
    }
    Text {
        anchors.centerIn: parent
        text: stepper.label + " " + String(Math.floor(stepper.minutes / 60)).padStart(2, "0") + ":" + String(stepper.minutes % 60).padStart(2, "0")
        color: stepper.dimmed ? stepper.theme.fgMuted : stepper.theme.fg
        font.family: stepper.theme.uiFontFamily
        font.pixelSize: 11
        font.weight: Font.DemiBold
        font.features: ({ "tnum": 1 })
    }
    UiIconButton {
        anchors.right: parent.right
        theme: stepper.theme
        icon: "add"
        label: stepper.label + " " + stepper.step + " minutes later"
        current: stepper.laterCurrent
        onClicked: stepper.stepped(stepper.step)
    }
}
