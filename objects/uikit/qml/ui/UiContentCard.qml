// The decided notch content card (entry `content-card`) as a real component: radius 12 (notch card), flat `softCard` at rest, `softHover` when current (pointer or keys, tone only, no outline or line).
import QtQuick

Rectangle {
    id: card

    required property var theme
    // True when hovered by pointer.
    property bool hovered: false
    // True when focused by keyboard (adds the crisp 2px vertical accent bar on the left edge, entry `interaction-states`).
    property bool current: false
    // True when keyboard focus sits on an inner element inside this card (taller soft accent rail, opacity 0.35).
    property bool focusWithin: false
    // Optional soft-accent background for live/active state cards (e.g. Weather hero).
    property bool active: false

    radius: 12
    color: (current || hovered) ? theme.softHover : (active ? theme.softAccent : theme.softCard)

    Behavior on color { ColorAnimation { duration: 130 } }

    Rectangle {
        visible: card.current || card.focusWithin
        x: 0
        anchors.verticalCenter: parent.verticalCenter
        width: 2
        height: Math.max(12, parent.height - 24)
        radius: 1
        color: card.theme.accent
        opacity: card.current ? 1.0 : 0.35
    }
}
