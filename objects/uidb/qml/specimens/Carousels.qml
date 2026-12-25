// Specimen of the carousel entry: the real component `UiCarousel` on a `bg` frame with three live theme preview cards.
import QtQuick
import "../../../uikit/qml/ui"

Item {
    id: root
    property var theme
    property string ground: "bg"

    implicitWidth: 312
    implicitHeight: car.implicitHeight + 12

    Rectangle {
        anchors.fill: parent
        radius: 16
        color: root.theme.bg

        UiCarousel {
            id: car
            x: 6
            y: 6
            width: parent.width - 12
            theme: root.theme
            currentIndex: 1
            items: [
                { title: "Ember",  c1: "#d97757",          c2: "#4a2c23" },
                { title: "Ocean",  c1: root.theme.accent,  c2: root.theme.softAccent },
                { title: "Forest", c1: "#4f8f6a",          c2: "#1f3529" }
            ]
        }
    }
}
