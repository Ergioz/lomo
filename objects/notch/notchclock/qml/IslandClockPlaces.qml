// Places sub-view of the clock panel: the saved places (temperature and clock
// of each) and a search field that adds a city. While the field has text the
// results replace the saved list. Selecting a place makes it the one shown by
// Today, Weather and the calendar's "today".
import QtQuick
import "../../../uikit/qml"
import "../../../uikit/qml/ui"

Item {
    id: places

    required property var panel
    readonly property var theme: panel.theme
    readonly property bool searching: panel.placeQuery.trim().length >= 2

    Connections {
        target: panel
        function onPlacesSearchFocusRequested() {
            searchInput.focusField();
        }
    }

    // A real pointer move (over 2px, not the jitter of a panel sliding under it) hides the keyboard focus.
    HoverHandler {
        property point last: Qt.point(-1, -1)
        onPointChanged: {
            const p = point.scenePosition;
            if (last.x >= 0 && Math.abs(p.x - last.x) + Math.abs(p.y - last.y) > 2) places.panel.placesKeyNav = false;
            last = p;
        }
        onHoveredChanged: if (!hovered) last = Qt.point(-1, -1)
    }

    // Material Symbols name for a weather key from `panel.glyphFor`.
    function weatherIcon(key) {
        const m = {
            "sun": "sunny",
            "moon": "bedtime",
            "partly": "partly_cloudy_day",
            "cloud": "cloud",
            "fog": "foggy",
            "rain": "rainy",
            "snow": "weather_snowy",
            "thunder": "thunderstorm"
        };
        return m[key] || "cloud";
    }

    function tempOf(id) {
        const b = panel.forecasts[id];
        return b && b.forecast ? b.forecast.current : null;
    }

    function offsetOf(id) {
        const b = panel.forecasts[id];
        return b && b.forecast ? b.forecast.utcOffsetSeconds : null;
    }

    function subtitle(p) {
        const parts = [];
        if (p.region && p.region !== p.name) parts.push(p.region);
        if (p.country) parts.push(p.country);
        return parts.join(" · ");
    }

    // One section for the page; the saved list and the search field are told apart by space.
    UiSection {
        anchors.fill: parent
        theme: places.theme

    Column {
        x: 12
        y: 12
        width: parent.width - 24
        spacing: 12

        // --- Saved places ---
        Item {
            visible: !places.searching
            width: parent.width
            height: panel.placesListHeight

            Column {
                anchors.centerIn: parent
                visible: panel.places.length === 0
                spacing: 6
                UiIcon { anchors.horizontalCenter: parent.horizontalCenter; theme: places.theme; name: "public"; size: 20; color: theme.fgMuted }
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: panel.placesError !== "" ? panel.placesError : "No places yet"
                    color: theme.fg
                    font.family: theme.uiFontFamily
                    font.pixelSize: 12
                }
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: "Search a city below to add it"
                    color: theme.fgMuted
                    font.family: theme.uiFontFamily
                    font.pixelSize: NotchMetrics.fontCaption
                }
            }

            Flickable {
                visible: panel.places.length > 0
                width: parent.width
                height: parent.height
                contentHeight: placeColumn.implicitHeight
                clip: true
                interactive: contentHeight > height
                boundsBehavior: Flickable.StopAtBounds

                Column {
                    id: placeColumn
                    width: parent.width
                    spacing: 6
                    Repeater {
                        model: panel.places
                        Rectangle {
                            id: row
                            required property var modelData
                            required property int index
                            readonly property bool selected: modelData.id === panel.selectedPlace
                            readonly property bool focused: panel.placesKeyNav && panel.listFocus === index
                            readonly property bool rowHovered: rowMouse.containsMouse || trashBtn.hovered
                            readonly property var cur: places.tempOf(modelData.id)
                            readonly property var offset: places.offsetOf(modelData.id)
                            width: placeColumn.width
                            height: 46
                            radius: 6
                            readonly property bool uiCurrent: !selected && (focused || rowHovered)
                            color: selected ? theme.softAccent : uiCurrent ? theme.sectionCurrent : theme.sectionFill
                            scale: rowMouse.pressed ? 0.98 : 1.0
                            Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }

                            MouseArea {
                                id: rowMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    panel.placesKeyNav = false;
                                    panel.listFocus = row.index;
                                    panel.selectPlace(row.modelData.id);
                                }
                            }
                            Rectangle {
                                anchors.fill: parent
                                radius: parent.radius
                                visible: rowMouse.pressed
                                color: Qt.rgba(theme.fg.r, theme.fg.g, theme.fg.b, 0.10)
                            }
                            Rectangle {
                                visible: row.focused
                                x: 0
                                anchors.verticalCenter: parent.verticalCenter
                                width: 2
                                height: Math.max(12, parent.height - 24)
                                radius: 1
                                color: theme.accent
                            }

                            Rectangle {
                                id: well
                                x: 8
                                anchors.verticalCenter: parent.verticalCenter
                                width: 26
                                height: 26
                                radius: 6
                                color: row.selected ? theme.accent : theme.softIconWell
                                UiIcon {
                                    anchors.centerIn: parent
                                    theme: places.theme
                                    name: row.selected ? "check" : "public"
                                    size: 16
                                    color: row.selected ? theme.accentFg : theme.fgMuted
                                }
                            }
                            Column {
                                anchors.left: well.right
                                anchors.leftMargin: 8
                                anchors.verticalCenter: parent.verticalCenter
                                width: 120
                                Text {
                                    width: parent.width
                                    text: row.modelData.name
                                    color: theme.fg
                                    font.family: theme.uiFontFamily
                                    font.pixelSize: 12
                                    font.weight: Font.DemiBold
                                    elide: Text.ElideRight
                                }
                                Text {
                                    width: parent.width
                                    text: places.subtitle(row.modelData)
                                    color: theme.fgMuted
                                    font.family: theme.uiFontFamily
                                    font.pixelSize: NotchMetrics.fontCaption
                                    elide: Text.ElideRight
                                }
                            }
                            Row {
                                anchors.right: timeColumn.left
                                anchors.rightMargin: 12
                                anchors.verticalCenter: parent.verticalCenter
                                visible: row.cur !== null
                                spacing: 4
                                UiIcon {
                                    anchors.verticalCenter: parent.verticalCenter
                                    theme: places.theme
                                    name: places.weatherIcon(row.cur ? panel.glyphFor(row.cur.icon, row.cur.isDay) : "cloud")
                                    size: 16
                                    color: theme.accent
                                }
                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: row.cur ? panel.degrees(row.cur.temp) : ""
                                    color: theme.fgMuted
                                    font.family: theme.uiFontFamily
                                    font.pixelSize: NotchMetrics.fontBody
                                }
                            }
                            Column {
                                id: timeColumn
                                anchors.right: parent.right
                                anchors.rightMargin: (row.focused || row.rowHovered) ? 36 : 12
                                anchors.verticalCenter: parent.verticalCenter
                                Text {
                                    anchors.right: parent.right
                                    text: row.offset === null ? "—" : panel.placeWallTime(row.modelData.id, panel.nowMs)
                                    color: row.selected ? theme.accent : theme.fg
                                    font.family: theme.uiFontFamily
                                    font.pixelSize: 15
                                    font.weight: Font.DemiBold
                                }
                                Text {
                                    anchors.right: parent.right
                                    text: row.offset === null ? "" : (row.offset === panel.localOffsetSec ? "local" : NotchDates.offsetLabel(row.offset - panel.localOffsetSec))
                                    color: theme.fgMuted
                                    font.family: theme.uiFontFamily
                                    font.pixelSize: NotchMetrics.fontCaption
                                }
                            }
                            NotchIconButton {
                                id: trashBtn
                                visible: row.focused || row.rowHovered
                                anchors.right: parent.right
                                anchors.rightMargin: 4
                                anchors.verticalCenter: parent.verticalCenter
                                theme: places.theme
                                icon: "delete"
                                label: "Remove place"
                                tone: "danger"
                                size: 26
                                onClicked: {
                                    panel.placesKeyNav = false;
                                    panel.removePlace(row.modelData.id);
                                }
                            }
                        }
                    }
                }
            }
        }

        // --- Search field (and its results) ---
        Item {
            width: parent.width
            height: places.searching ? 34 + 6 + Math.max(1, Math.min(4, panel.searchResults.length)) * 40 : 34

            Column {
                width: parent.width
                spacing: 6

                NotchTextField {
                    id: searchInput
                    width: parent.width
                    height: 34
                    theme: places.theme
                    icon: "search"
                    placeholder: "Add a city…"
                    text: panel.placeQuery
                    onEdited: {
                        panel.listFocus = 0;
                        panel.placesKeyNav = false;
                        panel.searchPlaces(text);
                    }
                    onAccepted: {
                        if (panel.searchResults[panel.listFocus]) panel.addPlace(panel.searchResults[panel.listFocus]);
                    }
                    onDownPressed: panel.listFocus = Math.min(Math.max(0, panel.searchResults.length - 1), panel.listFocus + 1)
                    onUpPressed: panel.listFocus = Math.max(0, panel.listFocus - 1)
                    onEscaped: {
                        if (text !== "") {
                            panel.listFocus = 0;
                            panel.placesKeyNav = false;
                            panel.searchPlaces("");
                        }
                        else panel.focusRestoreRequested();
                    }
                }

                Repeater {
                    model: places.searching ? panel.searchResults : []
                    Rectangle {
                        id: result
                        required property var modelData
                        required property int index
                        readonly property bool focused: panel.listFocus === index
                        width: parent.width
                        height: 40
                        radius: 6
                        readonly property bool uiCurrent: focused || resultMouse.containsMouse
                        color: uiCurrent ? theme.sectionCurrent : theme.sectionFill
                        scale: resultMouse.pressed ? 0.98 : 1.0
                        Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }

                        MouseArea {
                            id: resultMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: panel.addPlace(result.modelData)
                        }
                        Rectangle {
                            anchors.fill: parent
                            radius: parent.radius
                            visible: resultMouse.pressed
                            color: Qt.rgba(theme.fg.r, theme.fg.g, theme.fg.b, 0.10)
                        }
                        Rectangle {
                            visible: result.focused
                            x: 0
                            anchors.verticalCenter: parent.verticalCenter
                            width: 2
                            height: Math.max(12, parent.height - 24)
                            radius: 1
                            color: theme.accent
                        }
                        Column {
                            x: 8
                            anchors.verticalCenter: parent.verticalCenter
                            width: parent.width - 8 - 40
                            Text {
                                width: parent.width
                                text: result.modelData.name
                                color: theme.fg
                                font.family: theme.uiFontFamily
                                font.pixelSize: 12
                                font.weight: Font.DemiBold
                                elide: Text.ElideRight
                            }
                            Text {
                                width: parent.width
                                text: places.subtitle(result.modelData) + (result.modelData.timezone ? " · " + result.modelData.timezone : "")
                                color: theme.fgMuted
                                font.family: theme.uiFontFamily
                                font.pixelSize: NotchMetrics.fontCaption
                                elide: Text.ElideRight
                            }
                        }
                        NotchIconButton {
                            anchors.right: parent.right
                            anchors.rightMargin: 4
                            anchors.verticalCenter: parent.verticalCenter
                            theme: places.theme
                            icon: "plus"
                            label: "Add place"
                            tone: "accent"
                            size: 26
                            emphasis: result.focused
                            onClicked: panel.addPlace(result.modelData)
                        }
                    }
                }

                Text {
                    visible: places.searching && panel.searchResults.length === 0
                    width: parent.width
                    height: 40
                    verticalAlignment: Text.AlignVCenter
                    text: panel.placeSearching ? "Searching…" : (panel.placeSearchError !== "" ? panel.placeSearchError : "No city found")
                    color: theme.fgMuted
                    font.family: theme.uiFontFamily
                    font.pixelSize: NotchMetrics.fontBody
                    elide: Text.ElideRight
                }
            }
        }
    }
    }
}
