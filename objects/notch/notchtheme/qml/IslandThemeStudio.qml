// Studio tab of the Theme panel: wallpaper carousel, name bar with image, folder
// and save icon actions, and the Style card (variant, scheme grid, seed,
// contrast). Split out of IslandThemePanel.qml; all state lives in the panel
// (`host`).
import QtQuick
import "../../../uikit/qml"
import "../../../uikit/qml/ui"

Item {
    id: tab

    // The Theme panel that owns state, keyboard focus and daemon commands.
    required property var host
    readonly property var theme: host.theme
    readonly property alias nameField: draftNameField

    Column {
        anchors.fill: parent
        spacing: 6

        // Row 0: Coverflow Carousel with BOTH Dark & Light live swatches
        Item {
            id: carouselArea
            width: parent.width
            height: 112
            clip: true

            readonly property var pool: host.wallpaperPool
            readonly property int count: pool.length
            readonly property var curWp: count > 0 ? pool[host.draftWpIndex % count] : null
            readonly property var prevWp: count > 1 ? pool[(host.draftWpIndex - 1 + count) % count] : null
            readonly property var nextWp: count > 1 ? pool[(host.draftWpIndex + 1) % count] : null
            readonly property var darkPreview: host.previewSwatch(
                curWp, "dark", host.draftDarkScheme, host.draftDarkSeed, host.draftDarkContrast
            )
            readonly property var lightPreview: host.previewSwatch(
                curWp, "light", host.draftLightScheme, host.draftLightSeed, host.draftLightContrast
            )

            Rectangle {
                visible: carouselArea.prevWp !== null
                width: 190
                height: 92
                radius: 12
                clip: true
                x: -112
                anchors.verticalCenter: parent.verticalCenter
                opacity: prevSlideMouse.containsMouse ? 0.72 : 0.44
                color: theme.softCard

                NotchMediaArt {
                    anchors.fill: parent
                    radius: 12
                    source: carouselArea.prevWp ? host.fileUrl(carouselArea.prevWp.path) : ""
                }
                MouseArea {
                    id: prevSlideMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: { host.clearKeyNav(); host.stepDraftWallpaper(-1); }
                }
            }

            Rectangle {
                visible: carouselArea.nextWp !== null
                width: 190
                height: 92
                radius: 12
                clip: true
                x: parent.width - 78
                anchors.verticalCenter: parent.verticalCenter
                opacity: nextSlideMouse.containsMouse ? 0.72 : 0.44
                color: theme.softCard

                NotchMediaArt {
                    anchors.fill: parent
                    radius: 12
                    source: carouselArea.nextWp ? host.fileUrl(carouselArea.nextWp.path) : ""
                }
                MouseArea {
                    id: nextSlideMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: { host.clearKeyNav(); host.stepDraftWallpaper(1); }
                }
            }

            Rectangle {
                width: 214
                height: 108
                radius: 12
                clip: true
                anchors.centerIn: parent
                color: theme.softCard

                NotchMediaArt {
                    anchors.fill: parent
                    radius: 12
                    source: carouselArea.curWp ? host.fileUrl(carouselArea.curWp.path) : ""
                }

                // Keyboard focus bar (entry `interaction-states`).
                Rectangle {
                    visible: host.keyNav && host.studioFocusRow === 0
                    z: 5
                    x: 0
                    anchors.verticalCenter: parent.verticalCenter
                    width: 2
                    height: Math.max(12, parent.height - 24)
                    radius: 1
                    color: theme.accent
                }

                // Flat readability scrim behind the wallpaper title row (no gradient).
                Rectangle {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: wpTitleRow.top
                    anchors.topMargin: -6
                    anchors.bottom: parent.bottom
                    bottomLeftRadius: 12
                    bottomRightRadius: 12
                    color: Qt.rgba(0, 0, 0, 0.58)
                }

                // Top dual preview pills: Dark (left) & Light (right)
                Row {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.margins: 8
                    spacing: 6

                    // Dark variant live swatch pill
                    Rectangle {
                        width: darkSwRow.implicitWidth + 12
                        height: 22
                        radius: 6
                        color: host.draftEditPolarity === "dark" ? Qt.rgba(0, 0, 0, 0.86) : Qt.rgba(0, 0, 0, 0.58)

                        Row {
                            id: darkSwRow
                            anchors.centerIn: parent
                            spacing: 4
                            UiIcon {
                                anchors.verticalCenter: parent.verticalCenter
                                theme: host.theme
                                name: "dark_mode"
                                color: host.draftEditPolarity === "dark" ? theme.accent : theme.knob
                                size: 16
                            }
                            Repeater {
                                model: [
                                    carouselArea.darkPreview.bg,
                                    carouselArea.darkPreview.accent,
                                    carouselArea.darkPreview.secondary
                                ]
                                delegate: Rectangle {
                                    required property var modelData
                                    width: 8
                                    height: 8
                                    radius: 4
                                    color: modelData
                                }
                            }
                        }
                    }

                    Item { width: Math.max(0, parent.width - darkSwRow.implicitWidth - lightSwRow.implicitWidth - 36); height: 1 }

                    // Light variant live swatch pill
                    Rectangle {
                        width: lightSwRow.implicitWidth + 12
                        height: 22
                        radius: 6
                        color: host.draftEditPolarity === "light" ? Qt.rgba(1, 1, 1, 0.94) : Qt.rgba(1, 1, 1, 0.72)

                        Row {
                            id: lightSwRow
                            anchors.centerIn: parent
                            spacing: 4
                            UiIcon {
                                anchors.verticalCenter: parent.verticalCenter
                                theme: host.theme
                                name: "light_mode"
                                color: host.draftEditPolarity === "light" ? theme.accent : theme.bg
                                size: 16
                            }
                            Repeater {
                                model: [
                                    carouselArea.lightPreview.bg,
                                    carouselArea.lightPreview.accent,
                                    carouselArea.lightPreview.secondary
                                ]
                                delegate: Rectangle {
                                    required property var modelData
                                    width: 8
                                    height: 8
                                    radius: 4
                                    color: modelData
                                }
                            }
                        }
                    }
                }

                Row {
                    id: wpTitleRow
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    anchors.margins: 8
                    spacing: 6

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width
                        text: host.draftName || (carouselArea.curWp ? carouselArea.curWp.name : "No wallpaper")
                        color: theme.knob
                        font.family: theme.uiFontFamily
                        font.pixelSize: NotchMetrics.fontBody
                        font.weight: Font.Bold
                        elide: Text.ElideRight
                    }
                }
            }
        }

        // Row 1: Name bar. Name field plus icon actions: add image (I),
        // pick folder, save theme (S). Cols 0..3 = field, image, folder, save.
        Rectangle {
            width: parent.width
            height: 38
            radius: 12
            color: theme.softCard

            // Soft outer focus-within rail (entry `interaction-states`).
            Rectangle {
                visible: host.keyNav && host.studioFocusRow === 1
                x: 0
                anchors.verticalCenter: parent.verticalCenter
                width: 2
                height: Math.max(12, parent.height - 24)
                radius: 1
                color: theme.accent
                opacity: 0.35
            }

            UiTextField {
                id: draftNameField
                anchors.left: parent.left
                anchors.leftMargin: 6
                anchors.right: nameActions.left
                anchors.rightMargin: 6
                anchors.verticalCenter: parent.verticalCenter
                theme: host.theme
                dense: true
                fieldRadius: 6
                placeholder: "Theme name"
                text: host.draftName
                shortcutKey: "R"
                onEdited: host.draftName = text
                onAccepted: {
                    draftNameField.clearFocus();
                    host.focusRestoreRequested();
                }
                onEscaped: {
                    draftNameField.clearFocus();
                    host.focusRestoreRequested();
                }
            }

            Row {
                id: nameActions
                anchors.right: parent.right
                anchors.rightMargin: 6
                anchors.verticalCenter: parent.verticalCenter
                spacing: 3

                NotchIconButton {
                    theme: host.theme
                    size: 26
                    icon: "image"
                    label: "Add image"
                    keys: "I"
                    focused: host.keyNav && host.studioFocusRow === 1 && host.studioNameCol === 1
                    onClicked: {
                        host.clearKeyNav();
                        host.studioNameCol = 1;
                        host.pickThemeFiles();
                    }
                }

                NotchIconButton {
                    theme: host.theme
                    size: 26
                    icon: "folder"
                    label: "Pick folder"
                    focused: host.keyNav && host.studioFocusRow === 1 && host.studioNameCol === 2
                    onClicked: {
                        host.clearKeyNav();
                        host.studioNameCol = 2;
                        host.pickThemeFolder();
                    }
                }

                NotchIconButton {
                    theme: host.theme
                    size: 26
                    icon: "check"
                    tone: "accent"
                    emphasis: true
                    label: "Save theme"
                    keys: "S"
                    available: !host.savingBusy
                    focused: host.keyNav && host.studioFocusRow === 1 && host.studioNameCol === 3
                    onClicked: {
                        host.clearKeyNav();
                        host.studioNameCol = 3;
                        host.saveDraft();
                    }
                }
            }
        }

        // Style card: variant, Matugen scheme grid, seed and contrast
        // live in ONE block (Rows 2-4 of the keyboard map).
        Rectangle {
            width: parent.width
            height: 200
            radius: 12
            color: theme.cardFill

            // Soft outer focus-within rail (entry `interaction-states`).
            Rectangle {
                visible: host.keyNav && host.studioFocusRow >= 2
                x: 0
                anchors.verticalCenter: parent.verticalCenter
                width: 2
                height: Math.max(12, parent.height - 24)
                radius: 1
                color: theme.accent
                opacity: 0.35
            }

            Column {
                anchors.fill: parent
                anchors.margins: 12
                spacing: 8

                // Row 2: Variant selector (configure Dark and Light independently!)
                NotchSegmentedControl {
                    width: parent.width
                    theme: host.theme
                    tabs: ["Edit Dark", "Edit Light"]
                    icons: ["moon", "sun"]
                    currentIndex: host.draftEditPolarity === "light" ? 1 : 0
                    focusedIndex: (host.keyNav && host.studioFocusRow === 2) ? host.studioVariantCol : -1
                    onTabSelected: idx => {
                        host.clearKeyNav();
                        host.studioVariantCol = idx;
                        host.draftEditPolarity = idx === 0 ? "dark" : "light";
                        host.syncStudioSchemeFocus();
                    }
                }

                // Row 3: True 2D 3x3 Matugen Scheme Grid with live swatches
                Grid {
                    id: schemeGrid
                    columns: 3
                    rowSpacing: 6
                    columnSpacing: 6
                    width: parent.width

                    Repeater {
                        model: host.matugenSchemes
                        delegate: Rectangle {
                            id: schemeTile
                            required property var modelData
                            required property int index
                            readonly property bool selected: host.currentDraftScheme === modelData.id
                            readonly property bool kbdFocused: host.keyNav && host.studioFocusRow === 3 && host.studioSchemeFocus === index
                            readonly property var tileSwatch: host.previewSwatch(
                                carouselArea.curWp, host.draftEditPolarity, modelData.id, host.currentDraftSeed, host.currentDraftContrast
                            )

                            width: (schemeGrid.width - 12) / 3
                            height: 28
                            radius: 6
                            color: selected ? theme.softAccent
                                : (schemeMouse.containsMouse || kbdFocused) ? theme.softHover
                                : theme.softDeep
                            scale: schemeMouse.pressed ? 0.98 : 1.0

                            Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }

                            Rectangle {
                                anchors.fill: parent
                                radius: parent.radius
                                visible: schemeMouse.pressed
                                color: theme.fg
                                opacity: 0.1
                            }

                            Rectangle {
                                visible: kbdFocused
                                x: 0
                                anchors.verticalCenter: parent.verticalCenter
                                width: 2
                                height: Math.min(20, Math.max(12, Math.round(parent.height * 0.48)))
                                radius: 1
                                color: theme.accent
                            }

                            Row {
                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.leftMargin: 8
                                anchors.rightMargin: 8
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: 4

                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: parent.width - 18
                                    text: schemeTile.modelData.label
                                    color: selected ? theme.accent : theme.fg
                                    font.family: theme.uiFontFamily
                                    font.pixelSize: NotchMetrics.fontCaption
                                    font.weight: selected ? Font.Bold : Font.DemiBold
                                    elide: Text.ElideRight
                                }

                                Row {
                                    anchors.verticalCenter: parent.verticalCenter
                                    spacing: 3
                                    Rectangle {
                                        width: 6
                                        height: 6
                                        radius: 3
                                        color: schemeTile.tileSwatch.accent
                                    }
                                    Rectangle {
                                        width: 6
                                        height: 6
                                        radius: 3
                                        color: schemeTile.tileSwatch.secondary
                                    }
                                }
                            }

                            MouseArea {
                                id: schemeMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    host.clearKeyNav();
                                    host.studioSchemeFocus = schemeTile.index;
                                    host.setCurrentDraftScheme(schemeTile.modelData.id);
                                }
                            }
                        }
                    }
                }

                // Row 4: Seed 1..4 (col 0..3) on the left, Contrast Soft/Std/High (col 4..6) on the right
                Item {
                    width: parent.width
                    height: 32

                    Row {
                        anchors.left: parent.left
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 4

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            rightPadding: 4
                            text: "Seed"
                            color: theme.fgMuted
                            font.family: theme.uiFontFamily
                            font.pixelSize: NotchMetrics.fontCaption
                            font.weight: Font.DemiBold
                        }

                        Repeater {
                            model: [0, 1, 2, 3]
                            delegate: Rectangle {
                                required property int modelData
                                readonly property bool active: host.currentDraftSeed === modelData
                                readonly property bool kbdFocused: host.keyNav && host.studioFocusRow === 4 && host.studioSeedContrastCol === modelData
                                readonly property var seedSw: host.previewSwatch(
                                    carouselArea.curWp, host.draftEditPolarity, "tonal-spot", modelData, host.currentDraftContrast
                                )
                                anchors.verticalCenter: parent.verticalCenter
                                width: 26
                                height: 26
                                radius: 6
                                color: (seedMouse.containsMouse || kbdFocused) ? theme.softHover : theme.softClear
                                scale: seedMouse.pressed ? 0.98 : 1.0
                                Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }

                                Rectangle {
                                    visible: kbdFocused
                                    x: 0
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: 2
                                    height: 12
                                    radius: 1
                                    color: theme.accent
                                }

                                Rectangle {
                                    anchors.centerIn: parent
                                    width: 18
                                    height: 18
                                    radius: height / 2
                                    color: seedSw.accent
                                    Rectangle {
                                        visible: active
                                        anchors.centerIn: parent
                                        width: 6
                                        height: 6
                                        radius: 3
                                        color: theme.knob
                                    }
                                }

                                MouseArea {
                                    id: seedMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        host.clearKeyNav();
                                        host.studioSeedContrastCol = modelData;
                                        host.setCurrentDraftSeed(modelData);
                                    }
                                }
                            }
                        }
                    }

                    NotchSegmentedControl {
                        readonly property var contrastValues: [-0.35, 0.0, 0.5]
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        width: 160
                        theme: host.theme
                        tabs: ["Soft", "Std", "High"]
                        currentIndex: {
                            for (let i = 0; i < contrastValues.length; i++) {
                                if (Math.abs(host.currentDraftContrast - contrastValues[i]) < 0.12) return i;
                            }
                            return -1;
                        }
                        focusedIndex: (host.keyNav && host.studioFocusRow === 4 && host.studioSeedContrastCol >= 4)
                            ? host.studioSeedContrastCol - 4 : -1
                        onTabSelected: idx => {
                            host.clearKeyNav();
                            host.studioSeedContrastCol = 4 + idx;
                            host.setCurrentDraftContrast(contrastValues[idx]);
                        }
                    }
                }
            }
        }

        NotchHintFooter {
            width: parent.width
            theme: host.theme
            expanded: host.hintsExpanded
            onToggleRequested: host.hintsExpanded = !host.hintsExpanded
            rows: host.studioHintRows
        }
    }
}
