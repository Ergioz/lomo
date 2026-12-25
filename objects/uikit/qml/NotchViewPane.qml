// Reusable directional fade + slide + micro-scale pane for notch tab views
// and drill-down sub-views. Uses a GPU Translate transform so child layouts
// anchored to fill the pane never re-layout during transitions.
import QtQuick

Item {
    id: pane

    property bool active: false
    // +1: incoming from right, outgoing to left (forward tab / drill-down push)
    // -1: incoming from left, outgoing to right (backward tab / drill-down pop)
    //  0: vertical/in-place fade + scale only
    property int slideDirection: 1
    property real slideDistance: 14

    property real offsetX: 0
    property bool initialized: false

    visible: opacity > 0.01
    enabled: active
    opacity: 0.0
    scale: 0.985

    transform: Translate {
        x: pane.offsetX
    }

    Component.onCompleted: {
        opacity = active ? 1.0 : 0.0;
        scale = active ? 1.0 : 0.985;
        offsetX = 0;
        initialized = true;
    }

    onActiveChanged: {
        if (!initialized) return;
        enterAnim.stop();
        exitAnim.stop();
        if (active) {
            offsetX = slideDirection * slideDistance;
            enterAnim.restart();
        } else {
            exitOffset.to = -slideDirection * slideDistance;
            exitAnim.restart();
        }
    }

    ParallelAnimation {
        id: enterAnim
        NumberAnimation {
            target: pane
            property: "opacity"
            to: 1.0
            duration: 170
            easing.type: Easing.OutQuad
        }
        NumberAnimation {
            target: pane
            property: "offsetX"
            to: 0
            duration: 220
            easing.type: Easing.OutCubic
        }
        NumberAnimation {
            target: pane
            property: "scale"
            to: 1.0
            duration: 220
            easing.type: Easing.OutCubic
        }
    }

    ParallelAnimation {
        id: exitAnim
        NumberAnimation {
            target: pane
            property: "opacity"
            to: 0.0
            duration: 110
            easing.type: Easing.OutQuad
        }
        NumberAnimation {
            id: exitOffset
            target: pane
            property: "offsetX"
            to: 0
            duration: 140
            easing.type: Easing.OutCubic
        }
        NumberAnimation {
            target: pane
            property: "scale"
            to: 0.985
            duration: 140
            easing.type: Easing.OutCubic
        }
    }
}
