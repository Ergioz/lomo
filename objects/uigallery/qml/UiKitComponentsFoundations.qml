// UI kit › Foundations: the container hierarchy, cards, rows, headers, footers and icons every panel is built from.
// Each Specimen shows one shared component on the notch surface, one under the other.
import QtQuick
import QtQuick.Shapes
import "../../notch/qml"
import "../../uikit/qml"
import "../../windowbox/qml"

Column {
    spacing: 44

    UiKitSpecimen { title: "Container hierarchy"; status: "rule"; where: "L0 notch body, L1 cards, L2 groups, L3 controls; each level its own flat tone, no gradient and no outline (NotchTheme.cardFill, groupFill)"; sample: cHierarchy }
    UiKitSpecimen { title: "NotchPanelHeader"; status: "shared"; where: "Top of every panel: title, dynamic subtitle, tabs, minimize"; sample: cHeader }
    UiKitSpecimen { title: "NotchListRow + NotchSectionLabel"; status: "shared"; where: "Wellbeing: sub-view rows, Focus rules and history; trailing slot takes a chevron, a switch or a value"; sample: cListRow }
    UiKitSpecimen { title: "NotchCard"; status: "shared"; where: "L1 container of every panel (Wellbeing views use it; older panels still draw the same five lines inline)"; sample: cCard }
    UiKitSpecimen { title: "NotchHintFooter"; status: "shared"; where: "Bottom of every panel"; sample: cFooter }
    UiKitSpecimen { title: "NotchKeycap"; status: "shared"; where: "Footers and primary buttons"; sample: cKeycap }
    UiKitSpecimen { title: "NotchTooltip"; status: "shared"; where: "What a control or a strip does, in words and keys: window band lines (live), and the template for any new notch button; apps' own tooltips (Obsidian) are styled to the same spec by the theme pipeline"; sample: cTooltip }
    UiKitSpecimen { title: "NotchWindowBand + NotchWindowLine"; status: "shared"; where: "Window box (floating windows): the strip above or below a window with the close / resize / fullscreen lines; the ring around the window is Niri's own border (live in WindowBoxes.qml)"; sample: cWindowBand }
    UiKitSpecimen { title: "NotchGlyph"; status: "shared"; where: "Every icon in the notch"; sample: cGlyph }
    UiKitSpecimen { title: "NotchMetrics"; status: "shared"; where: "The text and icon sizes of the notch, read from objects/theme/data/metrics.json (watched: edit a number and the notch follows); the same file sets the terminal font and Obsidian's text and icons"; sample: cMetrics }
    UiKitSpecimen { title: "NotchHang + NotchStripSlot"; status: "shared"; where: "Fullscreen window: the pill that hangs from the top edge of an output (FullscreenNotch.qml), notch silhouette with strip slots for exit fullscreen, close and the real notch"; sample: cHang }

    Component {
        id: cWindowBand
        Item {
            id: s
            property var theme
            implicitHeight: 3 * 128 + 2 * 14

            // One window box: ring + window body + NotchWindowBand, on a sample backdrop
            // (the ring is the notch surface colour, so it needs something behind it to show).
            component Frame: Item {
                id: f
                property bool focused: true
                property bool atTop: true
                property bool atRight: true
                property bool half: false
                property string caption: ""
                readonly property real ring: 4
                readonly property real tileW: 300
                readonly property real tileH: 80
                readonly property real tileY: atTop ? 40 : 14
                width: 340
                height: 128
                // A tone off the notch surface under the gradient: on the card's own colour the
                // ring and band (the notch surface) would vanish.
                Rectangle {
                    anchors.fill: parent
                    radius: 14
                    color: s.theme.mixColors(s.theme.bg, s.theme.fg, 0.22)
                }
                Rectangle {
                    anchors.fill: parent
                    radius: 14
                    gradient: Gradient {
                        orientation: Gradient.Horizontal
                        GradientStop { position: 0.0; color: s.theme.withAlpha(s.theme.accent, 0.5) }
                        GradientStop { position: 1.0; color: s.theme.withAlpha(s.theme.secondary, 0.4) }
                    }
                }
                Rectangle {
                    x: 20
                    y: f.tileY
                    width: f.tileW
                    height: f.tileH
                    radius: 16
                    color: "transparent"
                    border.width: f.ring
                    border.color: s.theme.bg
                }
                Rectangle {
                    x: 20 + f.ring
                    y: f.tileY + f.ring
                    width: f.tileW - 2 * f.ring
                    height: f.tileH - 2 * f.ring
                    radius: 12
                    // Same recipe as the terminal card (`CARD_TONE` in ghostty.rs, also the gallery window background).
                    color: s.theme.mixColors(s.theme.bg, s.theme.fg, 0.16)
                    Text {
                        anchors.centerIn: parent
                        text: f.caption
                        color: s.theme.fgMuted
                        font.family: s.theme.uiFontFamily
                        font.pixelSize: 11
                    }
                }
                NotchWindowBand {
                    theme: s.theme
                    x: 20
                    y: f.atTop ? f.tileY - bandHeight : f.tileY + f.tileH - 1
                    width: f.tileW
                    ringWidth: f.ring
                    atTop: f.atTop
                    atRight: f.atRight
                    focused: f.focused
                    half: f.half
                    onResizeRequested: f.half = !f.half
                }
            }

            Column {
                spacing: 14
                Frame { caption: "Focused: three lines, hover for the tooltip"; focused: true }
                Frame { caption: "Half width: click the orange line"; half: true; atRight: false }
                Frame { caption: "Unfocused: the band stays, the lines go"; focused: false; atTop: false }
            }
        }
    }

    Component {
        id: cHeader
        Item {
            id: s
            property var theme
            property int tab: 0
            implicitHeight: 36
            NotchPanelHeader {
                width: s.width
                theme: s.theme
                title: "Media"
                subtitle: "mpv · Playing"
                tabIcons: ["music_note", "volume_up"]
                currentIndex: s.tab
                onTabSelected: idx => s.tab = idx
            }
        }
    }

    Component {
        id: cCard
        Item {
            id: s
            property var theme
            implicitHeight: 64
            NotchCard {
                width: 300
                height: 64
                theme: s.theme
                Text { anchors.centerIn: parent; text: "L1 card: flat cardFill, no outline"; color: s.theme.fg; font.pixelSize: NotchMetrics.fontBody }
            }
        }
    }

    Component {
        id: cListRow
        Item {
            id: s
            property var theme
            implicitHeight: lrCol.implicitHeight
            Column {
                id: lrCol
                width: 320
                spacing: 4
                NotchListRow { theme: s.theme; icon: "bolt"; title: "Focus"; detail: "3 sessions · 1h 15m today"; clickable: true; focused: true; NotchGlyph { name: "chevron_right"; size: 14; color: s.theme.fgMuted } }
                NotchListRow { theme: s.theme; height: 42; icon: "suspend"; title: "Mute notifications"; detail: "Held until the focus ends"; active: true; NotchToggleSwitch { theme: s.theme; checked: true } }
                NotchListRow { theme: s.theme; height: 34; wellSize: 22; icon: "check"; title: "Write the docs"; detail: "10:00 - 10:25"; Text { text: "25m"; color: s.theme.fg; font.pixelSize: 11 } }
                NotchSectionLabel { theme: s.theme; text: "SECTION LABEL" }
            }
        }
    }

    Component {
        id: cFooter
        Item {
            id: s
            property var theme
            implicitHeight: ft.expandedHeight
            NotchHintFooter {
                id: ft
                width: s.width
                theme: s.theme
                expanded: true
                rows: [[{ key: "␣", label: "Play" }, { key: "←→", label: "Seek" }, { key: "N", label: "Next" }, { key: "P", label: "Prev" }]]
            }
        }
    }

    Component {
        id: cKeycap
        Item {
            id: s
            property var theme
            implicitHeight: 18
            Row {
                spacing: 8
                NotchKeycap { theme: s.theme; label: "␣" }
                NotchKeycap { theme: s.theme; label: "↵" }
                NotchKeycap { theme: s.theme; label: "Esc" }
                NotchKeycap { theme: s.theme; label: "?"; compact: true }
            }
        }
    }

    Component {
        id: cTooltip
        Item {
            id: s
            property var theme
            implicitHeight: 96
            // On a window-like backdrop: the tooltip floats over content, so it must lift off it.
            Rectangle {
                anchors.fill: parent
                radius: 14
                color: s.theme.mixColors(s.theme.bg, s.theme.fg, 0.22)
            }
            Column {
                anchors.left: parent.left
                anchors.leftMargin: 16
                anchors.verticalCenter: parent.verticalCenter
                spacing: 12
                NotchTooltip { theme: s.theme; label: "Close"; keys: ["Mod", "C"] }
                NotchTooltip { theme: s.theme; label: "Do Not Disturb" }
            }
            Column {
                anchors.left: parent.horizontalCenter
                anchors.leftMargin: 16
                anchors.verticalCenter: parent.verticalCenter
                spacing: 12
                NotchTooltip { theme: s.theme; label: "Full screen"; keys: ["Mod", "\u21e7", "F"] }
                NotchTooltip { theme: s.theme; label: "Sync notes now" }
            }
        }
    }

    Component {
        id: cGlyph
        Item {
            id: s
            property var theme
            implicitHeight: 20
            Row {
                spacing: 14
                Repeater {
                    model: ["wifi", "bluetooth", "vpn", "power", "sliders", "activity", "moon", "sun", "music_note", "headphones", "volume_up", "check", "chevron_right"]
                    delegate: NotchGlyph {
                        required property string modelData
                        name: modelData
                        color: s.theme.fg
                        size: 18
                    }
                }
            }
        }
    }

    Component {
        id: cMetrics
        Item {
            id: s
            property var theme
            implicitHeight: col.height

            Column {
                id: col
                spacing: 12

                Row {
                    spacing: 18
                    Repeater {
                        model: [
                            { role: "title", px: NotchMetrics.fontTitle, weight: Font.Bold },
                            { role: "body", px: NotchMetrics.fontBody, weight: Font.DemiBold },
                            { role: "caption", px: NotchMetrics.fontCaption, weight: Font.Medium },
                            { role: "micro", px: NotchMetrics.fontMicro, weight: Font.Bold },
                            { role: "field", px: NotchMetrics.fontField, weight: Font.Normal }
                        ]
                        delegate: Column {
                            required property var modelData
                            spacing: 2
                            Text { text: "Aa " + modelData.role; color: s.theme.fg; font.family: s.theme.uiFontFamily; font.pixelSize: modelData.px; font.weight: modelData.weight }
                            UiKitLabel { theme: s.theme; text: modelData.px + "px" }
                        }
                    }
                }

                Row {
                    spacing: 18
                    Repeater {
                        model: [
                            { role: "large", px: NotchMetrics.iconLarge },
                            { role: "tab", px: NotchMetrics.iconTab },
                            { role: "medium", px: NotchMetrics.iconMedium },
                            { role: "button", px: NotchMetrics.iconButton },
                            { role: "small", px: NotchMetrics.iconSmall },
                            { role: "tiny", px: NotchMetrics.iconTiny },
                            { role: "bar", px: NotchMetrics.iconBar }
                        ]
                        delegate: Column {
                            required property var modelData
                            spacing: 4
                            NotchGlyph { name: "check"; color: s.theme.fg; size: modelData.px }
                            UiKitLabel { theme: s.theme; text: modelData.role + " " + modelData.px }
                        }
                    }
                }
            }
        }
    }

    Component {
        id: cHang
        Item {
            id: s
            property var theme
            implicitHeight: 56
            Row {
                spacing: 24
                NotchHang {
                    theme: s.theme
                    NotchStripSlot { theme: s.theme; kind: "exit" }
                    NotchStripSlot { theme: s.theme; kind: "close"; tone: s.theme.accent }
                    NotchStripSlot { theme: s.theme; kind: "expand" }
                }
                NotchHang {
                    theme: s.theme
                    NotchStripSlot { theme: s.theme; kind: "exit" }
                    NotchStripSlot { theme: s.theme; kind: "close"; tone: s.theme.accent }
                }
            }
        }
    }

    // Container hierarchy with the real gradients: L0 is the surface this
    // sample sits on (the notch body), L1 card, L2 groups, L3 controls.
    Component {
        id: cHierarchy
        Item {
            id: s
            property var theme
            implicitHeight: 232
            Rectangle {
                width: s.width
                height: 232
                radius: 14
                gradient: s.theme.cardGradient
                border.width: 1
                border.color: s.theme.softBorder

                UiKitLabel { x: 12; y: 10; theme: s.theme; text: "L1 · CARD (cardFill): one block per purpose" }

                Rectangle {
                    x: 12
                    y: 30
                    width: parent.width - 24
                    height: 88
                    radius: 10
                    gradient: s.theme.groupGradient
                    UiKitLabel { x: 10; y: 8; theme: s.theme; text: "L2 · GROUP (groupFill): related controls" }
                    Row {
                        x: 10
                        y: 32
                        spacing: 6
                        Repeater {
                            model: ["Tonal", "Fidelity", "Vibrant"]
                            delegate: Rectangle {
                                required property string modelData
                                required property int index
                                width: 88
                                height: 32
                                radius: 10
                                color: index === 0 ? s.theme.softAccent : s.theme.softHover
                                Text { anchors.centerIn: parent; text: modelData; color: index === 0 ? s.theme.accent : s.theme.fg; font.family: s.theme.uiFontFamily; font.pixelSize: 11; font.weight: Font.DemiBold }
                            }
                        }
                    }
                    UiKitLabel { x: 10; y: 68; theme: s.theme; text: "L3 · CONTROLS: softHover at rest, softAccent selected" }
                }

                Rectangle {
                    x: 12
                    y: 128
                    width: parent.width - 24
                    height: 92
                    radius: 10
                    gradient: s.theme.groupGradient
                    UiKitLabel { x: 10; y: 8; theme: s.theme; text: "L2 · second group in the same card" }
                    NotchSegmentedControl { x: 10; y: 30; width: parent.width - 20; theme: s.theme; tabs: ["Soft", "Std", "High"]; currentIndex: 1 }
                    Row {
                        x: 10
                        y: 66
                        spacing: 4
                        NotchIconButton { theme: s.theme; size: 24; icon: "refresh"; tone: "accent" }
                        NotchIconButton { theme: s.theme; size: 24; icon: "image" }
                        NotchIconButton { theme: s.theme; size: 24; icon: "check"; tone: "accent"; emphasis: true }
                    }
                }
            }
        }
    }

}
