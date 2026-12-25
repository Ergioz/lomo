// PROTOTYPE (Task B round 2): rounded-corner counterpart of
// ChamferBlurRegion.qml — a 1px-stepped wl_region approximating the
// quarter-circle corner arcs so Niri's ext-background-effect-v1 frosted
// blur never bleeds outside the rounded corners. Radius 0 degenerates to
// the plain full rectangle.
//
// Top bevel (row i in 0..r):   inset = r - sqrt(r^2 - (r - i - 0.5)^2)
// Center body:                 x = 0, y = r, width = w, height = h - 2r
// Bottom bevel (row i in 0..r): same inset, anchored from the bottom edge
import QtQuick
import Quickshell

Region {
    id: root

    required property Item target
    property real radius: 0

    readonly property int rx: Math.round(target ? target.x : 0)
    readonly property int ry: Math.round(target ? target.y : 0)
    readonly property int rw: Math.round(target ? target.width : 0)
    readonly property int rh: Math.round(target ? target.height : 0)
    readonly property int rc: Math.max(0, Math.round(Math.min(radius, rw / 2, rh / 2)))

    function insetAt(i) {
        const d = root.rc - i - 0.5;
        return Math.max(0, root.rc - Math.sqrt(root.rc * root.rc - d * d));
    }

    property Component sliceComp: Component {
        Region {}
    }

    property var _slices: []

    function rebuild() {
        for (let i = 0; i < _slices.length; i++) {
            _slices[i].destroy();
        }
        _slices = [];

        if (rw <= 0 || rh <= 0) {
            root.regions = [];
            return;
        }

        let list = [];
        // Center full-width band
        let midH = rh - rc * 2;
        if (midH > 0) {
            list.push(sliceComp.createObject(root, {
                x: rx,
                y: ry + rc,
                width: rw,
                height: midH
            }));
        }

        // Top & bottom quarter-circle scanlines
        for (let i = 0; i < rc; i++) {
            let inset = Math.round(insetAt(i));
            let sw = rw - inset * 2;
            if (sw <= 0) continue;
            // Top arc row
            list.push(sliceComp.createObject(root, {
                x: rx + inset,
                y: ry + i,
                width: sw,
                height: 1
            }));
            // Bottom arc row
            list.push(sliceComp.createObject(root, {
                x: rx + inset,
                y: ry + rh - 1 - i,
                width: sw,
                height: 1
            }));
        }

        _slices = list;
        root.regions = list;
    }

    onRxChanged: rebuild()
    onRyChanged: rebuild()
    onRwChanged: rebuild()
    onRhChanged: rebuild()
    onRcChanged: rebuild()
    Component.onCompleted: rebuild()
}
