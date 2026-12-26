// The band of a window box: a thin strip, outside the window, above (or below) it, in the
// notch surface colour, so the window's ring and the band read as one frame. It carries
// the three colour lines (close, resize, fullscreen) in one corner and nothing else: no
// title, no window data. Its outer corners are concentric with the ring's, and two corner
// wedges fill what the ring's rounded outer corner leaves open, so the outline runs
// straight from the ring into the band.
//
// The band is laid out for a tile of `width` (window + ring). Place it so its top (or, for
// `atTop: false`, its bottom) meets the tile's edge: for a band above, y = tile.y - bandHeight;
// below, y = tile.bottom - 1. The owner tints `surface` when the window is unfocused and hides it
// while the window moves; `focused` only decides whether the lines and tooltip exist.
import QtQuick
import QtQuick.Shapes
import "../../uikit/qml"
import "../../uikit/qml/ui"

Item {
    id: band

    required property var theme
    // Which edge of the window the band sits on, and in which corner the lines are.
    property bool atTop: true
    property bool atRight: true
    property bool focused: true
    // The owner hides the band while its window moves or an action runs: no tooltip then.
    // The pointer is still over a line, so no "exit" ever arrives to clear it.
    property bool shown: true
    onShownChanged: if (!shown) clearHint()
    onFocusedChanged: if (!focused) clearHint()
    // The window is at half width: the resize line shows it and offers "full width".
    property bool half: false
    // The window spans the whole output width: the resize line offers "half width".
    property bool full: false
    // The frame colour: the notch surface, or a solid tone off it on an unfocused window (the
    // owner passes it; never a transparency, the pieces below overlap each other and the ring).
    property color surface: theme.bg
    property real ringWidth: 4
    // Same radius as the window (and ScreenFrame.cornerRadius), so the outlines stay concentric.
    property real windowRadius: 22
    property real bandHeight: 16
    readonly property real corner: windowRadius + ringWidth

    // A tooltip is up: the owner lifts the band above the others so it is never drawn behind one.
    readonly property bool tipShown: tip.visible

    signal closeRequested()
    signal resizeRequested()
    signal fullscreenRequested()

    height: bandHeight + 1

    // Body: rounded as tall as the ring's corner, clipped to the (thinner) band.
    Item {
        anchors.fill: parent
        clip: true
        Rectangle {
            y: band.atTop ? 0 : -band.corner
            width: parent.width
            height: parent.height + band.corner
            radius: band.corner
            color: band.surface
        }
    }

    // Corner wedges, just inside the tile; they never reach past the ring's outer edge.
    component Wedge: Shape {
        id: wedge
        property bool leftSide: false
        width: band.corner
        height: band.corner
        antialiasing: true
        preferredRendererType: Shape.CurveRenderer
        x: leftSide ? 0 : band.width - band.corner
        y: band.atTop ? band.height - 1 : 1 - band.corner
        transform: Scale {
            origin.x: wedge.width / 2
            origin.y: wedge.height / 2
            xScale: wedge.leftSide ? -1 : 1
            yScale: band.atTop ? 1 : -1
        }
        ShapePath {
            strokeWidth: 0
            strokeColor: "transparent"
            fillColor: band.surface
            // The cut-out is the ring's own outer arc shrunk by 1px, so the wedge overlaps the
            // ring (the same colour) instead of just touching it: two anti-aliased edges that
            // merely meet leave a hairline of the wallpaper along the arc.
            PathSvg {
                path: "M0 -1 L" + band.corner + " -1 L" + band.corner + " " + band.corner
                    + " L" + (band.corner - 1) + " " + band.corner
                    + " A" + (band.corner - 1) + " " + (band.corner - 1) + " 0 0 0 0 1 Z"
            }
        }
    }
    Wedge { leftSide: true }
    Wedge { leftSide: false }

    // The lines exist only on the focused window; the band itself stays.
    Row {
        id: lines
        x: band.atRight ? band.width - width - 10 : 10
        y: (band.atTop ? 0 : 1) + (band.bandHeight - height) / 2
        opacity: band.focused ? 1 : 0
        enabled: band.focused
        Behavior on opacity { NumberAnimation { duration: 140 } }

        NotchWindowLine {
            theme: band.theme
            tone: band.theme.fg
            hitHeight: band.bandHeight
            active: band.half
            // The same toggle as Mod+F (`lomo-ctl window maximize`): full width from any
            // width, back to half from full.
            hint: band.full ? "Half width" : "Full width"
            keys: ["Mod", "F"]
            onActivated: { band.setHint(false, hint, keys); band.resizeRequested(); }
            onHovered: on => band.setHint(on, hint, keys)
        }
        NotchWindowLine {
            theme: band.theme
            tone: band.theme.secondary
            hitHeight: band.bandHeight
            hint: "Fullscreen"
            keys: ["Mod", "⇧", "F"]
            onActivated: { band.setHint(false, hint, keys); band.fullscreenRequested(); }
            onHovered: on => band.setHint(on, hint, keys)
        }
        // The strongest theme colour, for the one action that cannot be undone.
        NotchWindowLine {
            theme: band.theme
            tone: band.theme.accent
            hitHeight: band.bandHeight
            hint: "Close"
            keys: ["Mod", "C"]
            onActivated: { band.setHint(false, hint, keys); band.closeRequested(); }
            onHovered: on => band.setHint(on, hint, keys)
        }
    }

    // Tooltip: what the hovered line does and its key. It sits on the window's side of the
    // band, over the top of the window's content (the band is a thin strip at the screen's
    // edge of the window, and above it there may be only the notch bar).
    UiTooltip {
        id: tip
        raise: false
        property var tipKeys: []
        theme: band.theme
        keys: tipKeys.join(" ")
        shown: label !== "" && band.focused
        x: band.atRight ? band.width - 10 - width : 10
        y: band.atTop ? band.height + 4 : -height - 4
    }

    // Moving from one line to the next, the new line's "enter" can arrive before the old
    // one's "exit": a line only clears a tooltip it owns.
    function setHint(on, label, keys) {
        if (on) {
            tip.label = label;
            tip.tipKeys = keys;
        } else if (tip.label === label) {
            clearHint();
        }
    }

    function clearHint() {
        tip.label = "";
        tip.tipKeys = [];
    }
}
