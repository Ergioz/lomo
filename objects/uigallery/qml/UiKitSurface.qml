// Notch-coloured surface hosting ONE sample: a Component whose root has a
// `theme` property. Sized to the sample.
import QtQuick
import "../../uikit/qml"

Rectangle {
    id: surf

    required property var source
    property Component sample: null
    property real innerWidth: 348
    property alias theme: nt
    property Item child: null

    width: innerWidth + 44
    height: (child ? child.implicitHeight : 0) + 36
    color: nt.bg
    radius: 18
    border.width: 1
    border.color: nt.stroke

    NotchTheme {
        id: nt
        sourceTheme: surf.source
        withAlpha: UiKitState.withAlpha
    }

    Item {
        id: host
        x: 22
        y: 18
        width: surf.innerWidth
        height: surf.child ? surf.child.implicitHeight : 0
        Component.onCompleted: if (surf.sample) surf.child = surf.sample.createObject(host, { theme: nt, width: host.width })
    }
}
