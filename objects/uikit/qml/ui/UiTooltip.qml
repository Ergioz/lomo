// The decided tooltip (entry `tooltip`) as a real component: one line, 22 high, radius 8, 8px side padding, no maximum width, the `softHover` tone as the surface (the tone of the current item), the label in `fg` at 11px and the keys after it, one cap per key (16 high, radius 4, 9px bold, 3 apart). No outline, no shadow, no arrow. It never takes the pointer. The owner either places it (x, y) or gives it the control (`anchorX`, `anchorY`, `anchorW`, `anchorH`, in the parent's coordinates) and the tooltip places itself, dynamically: on the preferred side (`prefer`, below or above) of the control at `gap`, on the other side when it does not fit in the window; starting at the control's left edge, or ending at its right edge when it does not fit on the right; always kept inside the window (`bounds` if given, by default the window of the parent, read again whenever the tooltip appears).
import QtQuick

Item {
    id: tip

    // A NotchTheme: the window chrome passes the system theme, the specimen the sample theme.
    property var theme
    property string label: ""
    // The keys shown after the label, separated by spaces ("Mod Shift F": one cap each); empty for a plain tooltip.
    property string keys: ""
    property bool shown: label !== ""
    // False when the owner binds the z of an ancestor itself (the window band): lifting would overwrite it.
    property bool raise: true

    // Dynamic placement: set the control's rectangle (width > 0) and the tooltip places itself; leave it at 0 to place it with x and y.
    property real anchorX: 0
    property real anchorY: 0
    property real anchorW: 0
    property real anchorH: 0
    // The preferred side: "below" or "above".
    property string prefer: "below"
    // The distance to the control (a step of the spacing list).
    property real gap: 4
    // The room the tooltip must stay in, in the parent's coordinates; by default the window the parent is in, narrowed by every clipping ancestor (e.g. notchBody, a panel pane or a ListView).
    property rect bounds: Qt.rect(0, 0, 0, 0)
    // The window/clip rectangle in the parent's coordinates; refreshed when the tooltip appears or moves, because the parent may have been scrolled or moved since.
    property rect winBounds: Qt.rect(0, 0, 100000, 100000)
    function refreshBounds() {
        if (!parent || bounds.width > 0) return;
        let left = 0;
        let top = 0;
        let right = 100000;
        let bottom = 100000;
        if (Window.width > 0 && Window.height > 0) {
            const o = parent.mapFromItem(null, 0, 0);
            left = o.x;
            top = o.y;
            right = o.x + Window.width;
            bottom = o.y + Window.height;
        }
        // Any clipping ancestor crops the tooltip just as hard as the window edge does.
        for (let it = parent.parent; it; it = it.parent) {
            if (it.clip && it.width > 0 && it.height > 0) {
                const tl = parent.mapFromItem(it, 0, 0);
                const br = parent.mapFromItem(it, it.width, it.height);
                left = Math.max(left, Math.min(tl.x, br.x));
                top = Math.max(top, Math.min(tl.y, br.y));
                right = Math.min(right, Math.max(tl.x, br.x));
                bottom = Math.min(bottom, Math.max(tl.y, br.y));
            }
        }
        winBounds = Qt.rect(left, top, Math.max(0, right - left), Math.max(0, bottom - top));
    }
    onShownChanged: { refreshBounds(); lift(); }
    onAnchorXChanged: refreshBounds()
    onAnchorYChanged: refreshBounds()
    Window.onWidthChanged: refreshBounds()
    Window.onHeightChanged: refreshBounds()
    onVisibleChanged: refreshBounds()
    // The parent can be scrolled or moved while the tooltip stays up (the keys keep it open), so the window rectangle is read again while it is shown.
    Timer {
        running: tip.shown && tip.anchored && tip.bounds.width <= 0
        interval: 100
        repeat: true
        onTriggered: tip.refreshBounds()
    }
    readonly property rect eff: bounds.width > 0 ? bounds : winBounds


    readonly property bool anchored: anchorW > 0
    readonly property real belowY: anchorY + anchorH + gap
    readonly property real aboveY: anchorY - gap - height
    readonly property bool fitsBelow: belowY + height <= eff.y + eff.height
    readonly property bool fitsAbove: aboveY >= eff.y
    readonly property bool goBelow: prefer === "below" ? (fitsBelow || !fitsAbove) : (!fitsAbove && fitsBelow)
    readonly property bool fitsRight: anchorX + width <= eff.x + eff.width
    // Where the tooltip should be (only used when anchored): the sides decided above, kept inside the bounds.
    readonly property real wantX: Math.max(eff.x, fitsRight ? anchorX : anchorX + anchorW - width)
    readonly property real wantY: goBelow ? belowY : aboveY
    Binding on x { when: tip.anchored; value: tip.wantX }
    Binding on y { when: tip.anchored; value: tip.wantY }

    visible: shown
    width: row.width + 16
    height: 22

    // Drawn above everything: while it is shown, the tooltip and each of its ancestors get a high z, so that what the owner's siblings (or the siblings of any ancestor) draw later is not painted over it; the old z values come back when it hides.
    property var lifted: []
    function lift() {
        for (const e of lifted) e.item.z = e.z;
        lifted = [];
        if (!shown || !raise) return;
        const saved = [];
        for (let it = tip; it; it = it.parent) {
            saved.push({ item: it, z: it.z });
            it.z = 100000;
        }
        lifted = saved;
    }
    Component.onCompleted: { refreshBounds(); lift(); }
    Component.onDestruction: { for (const e of lifted) if (e.item) e.item.z = e.z; }

    Rectangle {
        anchors.fill: parent
        radius: 8
        color: tip.theme.softHover
    }
    Row {
        id: row
        anchors.centerIn: parent
        spacing: 6
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: tip.label
            color: tip.theme.fg
            font.family: tip.theme.uiFontFamily
            font.pixelSize: 11
        }
        // One cap per key (chosen on the keys prototype, option B), 3 apart.
        Row {
            visible: tip.keys !== ""
            anchors.verticalCenter: parent.verticalCenter
            spacing: 3
            Repeater {
                model: tip.keys !== "" ? tip.keys.split(" ") : []
                Rectangle {
                    required property string modelData
                    width: keyText.implicitWidth + 10
                    height: 16
                    radius: 4
                    color: tip.theme.softDeep
                    Text {
                        id: keyText
                        anchors.centerIn: parent
                        text: parent.modelData
                        color: tip.theme.fgMuted
                        font.family: tip.theme.uiFontFamily
                        font.pixelSize: 9
                        font.weight: Font.Bold
                    }
                }
            }
        }
    }
}
