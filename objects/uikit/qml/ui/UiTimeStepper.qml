// The decided stepper (entry `time-stepper`) as a real component: two dense icon buttons around the label and a time or any stepped value, no box, 26 high. The owner holds the value and applies `stepped`.
import QtQuick

Item {
    id: stepper

    // A NotchTheme: the window chrome passes the system theme, the specimen the sample theme.
    property var theme
    property string label: ""
    // Minutes from midnight.
    property int minutes: 0
    property int step: 15
    // Any other stepped value ("5 min"), shown in place of the time; `lessTip` and `moreTip` then name the buttons.
    property string value: ""
    property string lessTip: label + " " + step + " minutes earlier"
    property string moreTip: label + " " + step + " minutes later"
    readonly property string shown: value !== "" ? value
        : String(Math.floor(minutes / 60)).padStart(2, "0") + ":" + String(minutes % 60).padStart(2, "0")
    // The button the owner's keys are on.
    property bool earlierCurrent: false
    property bool laterCurrent: false
    // Off but still usable: only the text is muted, so the buttons' tooltips stay opaque.
    property bool dimmed: false

    // Minutes to add, negative for earlier; the owner wraps over midnight.
    signal stepped(int delta)

    implicitWidth: Math.max(136, readout.implicitWidth + 2 * (26 + 6))
    implicitHeight: 26
    opacity: enabled ? 1 : 0.5

    UiIconButton {
        theme: stepper.theme
        icon: "remove"
        label: stepper.lessTip
        current: stepper.earlierCurrent
        onClicked: stepper.stepped(-stepper.step)
    }
    Text {
        id: readout
        anchors.centerIn: parent
        text: stepper.label + " " + stepper.shown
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
        label: stepper.moreTip
        current: stepper.laterCurrent
        onClicked: stepper.stepped(stepper.step)
    }
}
