// Exact 1px-stepped wl_region matching a 45-degree Chamfer Hex so Niri's
// ext-background-effect-v1 frosted blur never bleeds outside the cut corners
// (invariant validated in prototype/ui-stack, commit 7042ea1).
//
// Top bevel (row i in 0..bevel):    x = bevel - i, y = i, width = w - 2*(bevel - i), height = 1
// Center body:                      x = 0, y = bevel, width = w, height = h - 2*bevel
// Bottom bevel (row i in 0..bevel): x = i + 1, y = h - bevel + i, width = w - 2*(i + 1), height = 1
import QtQuick
import Quickshell

Region {
    id: root

    required property Item target
    property real chamfer: 10

    readonly property int rx: Math.round(target ? target.x : 0)
    readonly property int ry: Math.round(target ? target.y : 0)
    readonly property int rw: Math.round(target ? target.width : 0)
    readonly property int rh: Math.round(target ? target.height : 0)
    readonly property int rc: Math.max(0, Math.floor(Math.min(chamfer, rw / 2, rh / 2)))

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

        // Top & bottom 45-degree chamfer scanlines
        for (let i = 1; i < rc; i++) {
            let inset = rc - i;
            let sw = rw - inset * 2;
            if (sw <= 0) continue;
            // Top chamfer row
            list.push(sliceComp.createObject(root, {
                x: rx + inset,
                y: ry + i,
                width: sw,
                height: 1
            }));
            // Bottom chamfer row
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
