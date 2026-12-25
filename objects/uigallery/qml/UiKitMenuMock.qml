// UI kit › Open issues: the context menu as chosen in round 1 (grouped rows: captions, icon wells, keycaps, accent hover, a soft
// danger row, flat: no outline and no shadow, like every other kit surface), plus the long menu that must not leave the window.
// Sample data only. A menu floats over L1 blocks, so its card is opaque (an L2 tone, not the translucent `cardFill`).
import QtQuick
import "../../uikit/qml"

Rectangle {
    id: scene

    required property var theme
    // false: the normal menu with its submenu. true: a menu with more rows than the window has room for.
    property bool long: false

    // The same tone recipe as `notch_vars` and the LibreWolf mock.
    readonly property color windowTone: theme.mixColors(theme.bg, theme.fg, 0.16)
    readonly property color blockTone: theme.mixColors(windowTone, theme.fg, 0.06)
    readonly property color cardTone: theme.mixColors(windowTone, theme.fg, 0.12)
    readonly property color rowAccent: theme.mixColors(cardTone, theme.accent, 0.20)
    readonly property color rowDanger: theme.mixColors(cardTone, theme.danger, 0.16)
    readonly property real gap: 10

    // kind: item | sep | label. state: "" | hover | checked | disabled | danger | sub.
    readonly property var group: [
        { kind: "label", text: "LINK" },
        { kind: "item", text: "Open in new tab", icon: "plus", key: "Ctrl+Click", state: "" },
        { kind: "item", text: "Open in private window", icon: "lock", key: "", state: "hover" },
        { kind: "item", text: "Copy link", icon: "globe", key: "Ctrl+C", state: "" },
        { kind: "sep" },
        { kind: "label", text: "PAGE" },
        { kind: "item", text: "Bookmark this page", icon: "bookmark", key: "Ctrl+D", state: "" },
        { kind: "item", text: "Save as…", icon: "download", key: "Ctrl+S", state: "disabled" },
        { kind: "item", text: "Mute site", icon: "volume_off", key: "", state: "checked" },
        { kind: "item", text: "Send to", icon: "folder", key: "", state: "sub" },
        { kind: "sep" }
    ]
    readonly property var danger: [{ kind: "item", text: "Clear site data", icon: "trash", key: "", state: "danger" }]
    readonly property var more: [
        { kind: "label", text: "MORE" },
        { kind: "item", text: "Find in page", icon: "search", key: "Ctrl+F", state: "" },
        { kind: "item", text: "Reload", icon: "refresh", key: "Ctrl+R", state: "" },
        { kind: "item", text: "Page info", icon: "list", key: "Ctrl+I", state: "" },
        { kind: "item", text: "Settings", icon: "settings", key: "", state: "" },
        { kind: "item", text: "Themes", icon: "palette", key: "", state: "" },
        { kind: "item", text: "Edit", icon: "edit", key: "", state: "" },
        { kind: "item", text: "Add-ons", icon: "extension", key: "Ctrl+Shift+A", state: "" },
        { kind: "item", text: "History", icon: "history", key: "Ctrl+H", state: "" },
        { kind: "item", text: "Downloads", icon: "download", key: "Ctrl+J", state: "" },
        { kind: "sep" }
    ]
    readonly property var model: long ? group.concat(more).concat(more.slice(0, 6)).concat(danger) : group.concat(danger)
    readonly property var subModel: [
        { kind: "item", text: "Reading list", icon: "list", key: "", state: "hover" },
        { kind: "item", text: "Another window", icon: "plus", key: "", state: "" },
        { kind: "item", text: "Notes", icon: "edit", key: "", state: "" }
    ]

    width: 816
    height: long ? 300 : 392
    radius: 12
    color: windowTone

    // A page block behind the menu, so the menu is seen floating over something.
    Rectangle {
        x: 10
        y: 10
        width: parent.width - 20
        height: parent.height - 20
        radius: 16
        color: scene.blockTone
        Column {
            x: 24
            y: 24
            spacing: 10
            Repeater {
                model: 6
                Rectangle {
                    width: 120 + (index * 53) % 260
                    height: 10
                    radius: 5
                    color: scene.theme.mixColors(scene.blockTone, scene.theme.fg, 0.10)
                }
            }
        }
    }

    // One menu card: rows 30 high, padding 6, radius 14 / rows 10. `maxH` (0 = none) caps the card; the rows then scroll
    // and a fade with a chevron on the cut edge says there is more.
    component MenuCard: Item {
        id: card
        property var items: []
        property real menuWidth: 244
        property real maxH: 0
        readonly property real pad: 6
        width: menuWidth
        height: view.height + 2 * pad

        Rectangle {
            anchors.fill: parent
            radius: 14
            color: scene.cardTone
        }

        Flickable {
            id: view
            x: card.pad
            y: card.pad
            width: parent.width - 2 * card.pad
            height: card.maxH > 0 ? Math.min(col.height, card.maxH - 2 * card.pad) : col.height
            contentHeight: col.height
            clip: true
            interactive: contentHeight > height
            boundsBehavior: Flickable.StopAtBounds
            // The long sample opens scrolled, so both fades show.
            Component.onCompleted: if (scene.long && card.maxH > 0) contentY = 150

            Column {
                id: col
                width: view.width
                spacing: 1

                Repeater {
                    model: card.items
                    delegate: Item {
                        id: ent
                        required property var modelData
                        readonly property string st: modelData.state || ""
                        readonly property bool isItem: modelData.kind === "item"
                        width: col.width
                        height: modelData.kind === "sep" ? 10 : modelData.kind === "label" ? 22 : 30

                        Text {
                            visible: ent.modelData.kind === "label"
                            x: 10
                            anchors.bottom: parent.bottom
                            anchors.bottomMargin: 4
                            text: ent.modelData.text || ""
                            color: scene.theme.fgMuted
                            font.family: scene.theme.uiFontFamily
                            font.pixelSize: 9
                            font.weight: Font.Bold
                            font.letterSpacing: 1.0
                        }

                        // Hover and keyboard focus: the accent tint. The destructive row has its own soft fill at rest.
                        Rectangle {
                            visible: ent.isItem
                            anchors.fill: parent
                            radius: 10
                            color: ent.st === "hover" ? scene.rowAccent : ent.st === "danger" ? scene.rowDanger : "transparent"
                        }

                        Rectangle {
                            visible: ent.isItem
                            x: 6
                            anchors.verticalCenter: parent.verticalCenter
                            width: 22
                            height: 22
                            radius: 8
                            color: ent.st === "danger" ? scene.theme.softDanger : scene.theme.softIconWell
                        }
                        NotchGlyph {
                            visible: ent.isItem
                            x: 6 + (22 - width) / 2
                            anchors.verticalCenter: parent.verticalCenter
                            name: ent.modelData.icon || ""
                            size: NotchMetrics.iconSmall
                            color: ent.st === "danger" ? scene.theme.danger : ent.st === "hover" ? scene.theme.accent : scene.theme.fgMuted
                        }

                        Text {
                            visible: ent.isItem
                            x: 36
                            anchors.verticalCenter: parent.verticalCenter
                            text: ent.modelData.text || ""
                            color: ent.st === "disabled" ? scene.theme.mixColors(scene.cardTone, scene.theme.fg, 0.38)
                                : ent.st === "danger" ? scene.theme.danger
                                : scene.theme.fg
                            font.family: scene.theme.uiFontFamily
                            font.pixelSize: NotchMetrics.fontField
                        }

                        Row {
                            visible: ent.isItem
                            anchors.right: parent.right
                            anchors.rightMargin: 8
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 6
                            NotchKeycap {
                                visible: !!ent.modelData.key
                                anchors.verticalCenter: parent.verticalCenter
                                theme: scene.theme
                                label: ent.modelData.key || ""
                                compact: true
                            }
                            NotchGlyph {
                                visible: ent.st === "checked"
                                anchors.verticalCenter: parent.verticalCenter
                                name: "check"
                                size: 16
                                color: scene.theme.accent
                            }
                            NotchGlyph {
                                visible: ent.st === "sub"
                                anchors.verticalCenter: parent.verticalCenter
                                name: "chevron_right"
                                size: 16
                                color: scene.theme.fgMuted
                            }
                        }
                    }
                }
            }
        }

        // Scroll hints on a capped card: a fade to the card tone with a chevron, on whichever edge has more rows.
        Rectangle {
            visible: view.interactive && view.contentY > 1
            x: card.pad
            y: card.pad
            width: view.width
            height: 26
            radius: 10
            gradient: Gradient {
                GradientStop { position: 0.0; color: scene.cardTone }
                GradientStop { position: 1.0; color: Qt.rgba(scene.cardTone.r, scene.cardTone.g, scene.cardTone.b, 0) }
            }
            NotchGlyph {
                anchors.horizontalCenter: parent.horizontalCenter
                y: 2
                name: "chevron_up"
                size: 16
                color: scene.theme.fgMuted
            }
        }
        Rectangle {
            visible: view.interactive && view.contentY < view.contentHeight - view.height - 1
            x: card.pad
            y: card.pad + view.height - height
            width: view.width
            height: 26
            radius: 10
            gradient: Gradient {
                GradientStop { position: 0.0; color: Qt.rgba(scene.cardTone.r, scene.cardTone.g, scene.cardTone.b, 0) }
                GradientStop { position: 1.0; color: scene.cardTone }
            }
            NotchGlyph {
                anchors.horizontalCenter: parent.horizontalCenter
                y: parent.height - height - 2
                name: "chevron_down"
                size: 16
                color: scene.theme.fgMuted
            }
        }
    }

    MenuCard {
        id: main
        x: 70
        y: scene.gap + 8
        maxH: scene.long ? scene.height - 2 * scene.gap - 16 : 0
        items: scene.model
    }
    // The submenu: the same card, to the side and level with its parent row (only in the normal sample).
    MenuCard {
        visible: !scene.long
        x: main.x + main.width + 4
        y: main.y + main.height - main.pad - 30 - 10 - 1 - 30 - 6
        menuWidth: 200
        items: scene.subModel
    }

    Text {
        x: 480
        y: 40
        width: 300
        text: scene.long
            ? "Long menu: the card never grows past the window (window height minus 10 on each side). The rows scroll, and a fade with a chevron shows on each edge that has more rows."
            : "The chosen menu: grouped rows, accent hover, keycaps, a soft danger row, flat (no outline, no shadow)."
        wrapMode: Text.WordWrap
        color: scene.theme.fg
        font.family: scene.theme.uiFontFamily
        font.pixelSize: 13
    }
}
