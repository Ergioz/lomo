// A ground of the sample theme hosting one specimen: the element is always shown on a real surface, never on the page.
// `specimen` names a file in `specimens/` (or `prototypes/`) whose root takes `theme` (a NotchTheme) and `ground`.
import QtQuick
import "../../uikit/qml"

Rectangle {
    id: surf

    property string specimen: ""
    // A NotchTheme colour token the specimen sits on: "bg" (the window body), "softCard" (an L1/L2 card), "softDeep" (a well).
    property string ground: "bg"
    property var props: ({})
    property real pad: 16
    readonly property alias theme: nt

    implicitWidth: ld.item ? ld.item.implicitWidth + 2 * pad : 120
    implicitHeight: ld.item ? ld.item.implicitHeight + 2 * pad : 60
    color: nt[ground]
    radius: 4

    Component.onCompleted: { if (specimen !== "" && !specimen.endsWith("/")) UiDbState.specTotal++; }

    NotchTheme {
        id: nt
        sourceTheme: UiDbState.activeSrc
        withAlpha: UiDbState.withAlpha
    }

    Loader {
        id: ld
        x: surf.pad
        y: surf.pad
        source: surf.specimen === "" || surf.specimen.endsWith("/") ? "" : Qt.resolvedUrl(surf.specimen + ".qml")
        onStatusChanged: {
            if (status === Loader.Ready) UiDbState.specDone++;
            else if (status === Loader.Error) { UiDbState.specDone++; UiDbState.specFailed++; }
        }
        onLoaded: {
            item.theme = nt;
            for (const k in surf.props) item[k] = surf.props[k];
        }
    }
}
