// Night & Paper tab of the Theme panel: Night Mode, Auto Schedule and the Paper
// reading filter, in nested cards. Split out of IslandThemePanel.qml; all state
// lives in the panel (`host`).
// audit-ok: tooltip not needed, the 26px boxes are icon wells inside labelled rows.
import QtQuick
import "../../../uikit/qml"
import "../../../uikit/qml/ui"

Item {
    id: tab

    // The Theme panel that owns state, keyboard focus and daemon commands.
    required property var host
    readonly property var theme: host.theme
    // Night Mode is on AND doing something. With Auto Schedule outside its
    // window the switch stays on but nothing is dimmed: it must not look active.
    readonly property bool nightLive: host.nightMode && host.nightEffectActive

    Column {
        anchors.fill: parent
        spacing: 8

        // 1. Unified Night Mode + Auto Schedule Bento Card (Focus 0..4)
        Rectangle {
            width: parent.width
            height: 230
            radius: 12
            color: tab.nightLive ? host.softWarm : theme.softCard

            // Soft outer focus-within rail (entry `interaction-states`).
            Rectangle {
                visible: host.keyNav && host.displayFocusIndex >= 0 && host.displayFocusIndex <= 4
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

                // Focus 0: Night Mode toggle row
                Item {
                    width: parent.width
                    height: 30

                    Rectangle {
                        visible: host.keyNav && host.displayFocusIndex === 0
                        anchors.left: parent.left
                        anchors.leftMargin: -7
                        anchors.verticalCenter: parent.verticalCenter
                        width: 2
                        height: 16
                        radius: 1
                        color: theme.accent
                    }

                    Row {
                        anchors.left: parent.left
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 8

                        Rectangle {
                            anchors.verticalCenter: parent.verticalCenter
                            width: 26
                            height: 26
                            radius: 6
                            color: tab.nightLive ? theme.warning : theme.softIconWell

                            UiIcon {
                                anchors.centerIn: parent
                                theme: host.theme
                                name: "dark_mode"
                                color: tab.nightLive ? host.warningFg : theme.fgMuted
                                size: 16
                            }
                        }

                        Column {
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 3

                            Text {
                                text: "Night Mode"
                                color: theme.fg
                                font.family: theme.uiFontFamily
                                font.pixelSize: 12
                                font.weight: Font.DemiBold
                            }

                            Text {
                                text: !host.nightMode ? "Off"
                                    : !host.nightEffectActive ? ("Waiting for " + host.scheduleStart + " · " + host.nightKelvin + "K")
                                    : (host.nightKelvin + "K · Dimming " + Math.round((host.nightGamma - 0.60) / 0.40 * 100) + "%")
                                color: tab.nightLive ? theme.warning : theme.fgMuted
                                font.family: theme.uiFontFamily
                                font.pixelSize: NotchMetrics.fontCaption
                                font.weight: Font.Medium
                            }
                        }
                    }

                    NotchToggleSwitch {
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        theme: host.theme
                        checked: host.nightMode
                        onColor: tab.nightLive ? theme.warning : theme.fgMuted
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: { host.clearKeyNav(); host.toggleNightMode(); }
                    }
                }

                // Focus 1: Kelvin spectrum slider (8-ray sun glyph)
                Item {
                    width: parent.width
                    height: 28

                    Rectangle {
                        visible: host.keyNav && host.displayFocusIndex === 1
                        anchors.left: parent.left
                        anchors.leftMargin: -7
                        anchors.verticalCenter: parent.verticalCenter
                        width: 2
                        height: 14
                        radius: 1
                        color: theme.accent
                    }

                    Rectangle {
                        id: kIcon
                        anchors.left: parent.left
                        anchors.verticalCenter: parent.verticalCenter
                        width: 26
                        height: 26
                        radius: 6
                        color: theme.softDeep

                        UiIcon {
                            anchors.centerIn: parent
                            theme: host.theme
                            name: "light_mode"
                            color: theme.fg
                            size: 16
                        }
                    }

                    Item {
                        anchors.left: kIcon.right
                        anchors.leftMargin: 8
                        anchors.right: parent.right
                        anchors.top: parent.top
                        anchors.bottom: parent.bottom

                        Text {
                            anchors.left: parent.left
                            anchors.top: parent.top
                            text: "Temperature"
                            color: theme.fgMuted
                            font.family: theme.uiFontFamily
                            font.pixelSize: NotchMetrics.fontCaption
                            font.weight: Font.DemiBold
                        }
                        Text {
                            anchors.right: parent.right
                            anchors.top: parent.top
                            text: host.nightKelvin + "K"
                            color: theme.fg
                            font.family: theme.uiFontFamily
                            font.pixelSize: NotchMetrics.fontCaption
                            font.weight: Font.DemiBold
                            font.features: ({ "tnum": 1 })
                        }

                        Item {
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.bottom: parent.bottom
                            height: 14

                            Rectangle {
                                id: kTrack
                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.verticalCenter: parent.verticalCenter
                                height: 6
                                radius: 3
                                color: theme.warmMid
                            }

                            Rectangle {
                                readonly property real norm: Math.min(1, Math.max(0, (host.nightKelvin - 2400) / 3600))
                                width: 12
                                height: 12
                                radius: 6
                                color: theme.knob
                                border.width: theme.isLight ? 1 : 0 // audit-ok: knob ring
                                border.color: theme.withAlpha(theme.fg, 0.4) // audit-ok: knob ring
                                anchors.verticalCenter: kTrack.verticalCenter
                                x: Math.min(Math.max(0, kTrack.width - width), Math.max(0, kTrack.width * norm - width / 2))
                            }

                            MouseArea {
                                anchors.fill: parent
                                anchors.topMargin: -6
                                cursorShape: Qt.PointingHandCursor
                                function apply(mx) {
                                    host.displayFocusIndex = 1;
                                    const t = Math.min(1, Math.max(0, mx / Math.max(1, kTrack.width)));
                                    const k = Math.round((2400 + t * 3600) / 100) * 100;
                                    host.updateDisplayState({ nightKelvin: k, nightMode: true });
                                }
                                onPressed: mouse => apply(mouse.x)
                                onPositionChanged: mouse => { if (pressed) apply(mouse.x); }
                            }
                        }
                    }
                }

                // Focus 2: Gamma dimming slider (NotchSlimSlider with contrast glyph)
                NotchSlimSlider {
                    width: parent.width
                    theme: host.theme
                    highlighted: host.keyNav && host.displayFocusIndex === 2
                    icon: "contrast"
                    label: "Dimming (gamma)"
                    value: Math.min(1, Math.max(0, (host.nightGamma - 0.60) / 0.40))
                    onValueEdited: v => {
                        host.clearKeyNav();
                        const g = Math.round((0.60 + v * 0.40) * 50) / 50;
                        host.updateDisplayState({ nightGamma: g, nightMode: true });
                    }
                }

                // Subtle internal divider separating live sliders from Auto Schedule
                Rectangle {
                    width: parent.width
                    height: 1
                    color: theme.softBorder
                }

                // Focus 3: Auto Schedule toggle row
                Item {
                    width: parent.width
                    height: 26

                    Rectangle {
                        visible: host.keyNav && host.displayFocusIndex === 3
                        anchors.left: parent.left
                        anchors.leftMargin: -7
                        anchors.verticalCenter: parent.verticalCenter
                        width: 2
                        height: 14
                        radius: 1
                        color: theme.accent
                    }

                    Row {
                        anchors.left: parent.left
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 8

                        Rectangle {
                            anchors.verticalCenter: parent.verticalCenter
                            width: 26
                            height: 26
                            radius: 6
                            color: host.scheduleAuto ? theme.accent : theme.softIconWell

                            UiIcon {
                                anchors.centerIn: parent
                                theme: host.theme
                                name: "schedule"
                                color: host.scheduleAuto ? theme.accentFg : theme.fgMuted
                                size: 16
                            }
                        }

                        Column {
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 3
                            Text {
                                text: "Auto Schedule"
                                color: theme.fg
                                font.family: theme.uiFontFamily
                                font.pixelSize: 12
                                font.weight: Font.DemiBold
                            }
                            Text {
                                text: host.scheduleAuto ? (host.scheduleStart + " → " + host.scheduleEnd) : "Manual only"
                                color: theme.fgMuted
                                font.family: theme.uiFontFamily
                                font.pixelSize: NotchMetrics.fontCaption
                                font.weight: Font.Medium
                            }
                        }
                    }

                    NotchToggleSwitch {
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        theme: host.theme
                        checked: host.scheduleAuto
                        onColor: theme.accent
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: { host.clearKeyNav(); host.updateDisplayState({ scheduleAuto: !host.scheduleAuto }); }
                    }
                }

                Item {
                    width: parent.width
                    height: 12
                    opacity: host.scheduleAuto ? 1.0 : 0.35

                    Rectangle {
                        id: tlTrack
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        height: 6
                        radius: 3
                        color: theme.warmMid
                    }

                    Rectangle {
                        width: 12
                        height: 12
                        radius: 6
                        color: theme.knob
                        border.width: 2 // audit-ok: knob ring
                        border.color: theme.bg // audit-ok: knob ring
                        anchors.verticalCenter: tlTrack.verticalCenter
                        x: Math.min(Math.max(0, tlTrack.width - width), tlTrack.width * host.timeToFraction(host.scheduleStart) - width / 2)
                    }

                    Rectangle {
                        width: 12
                        height: 12
                        radius: 6
                        color: theme.knob
                        border.width: 2 // audit-ok: knob ring
                        border.color: theme.accent // audit-ok: knob ring
                        anchors.verticalCenter: tlTrack.verticalCenter
                        x: Math.min(Math.max(0, tlTrack.width - width), tlTrack.width * host.timeToFraction(host.scheduleEnd) - width / 2)
                    }
                }

                Row {
                    width: parent.width
                    spacing: 6
                    opacity: host.scheduleAuto ? 1.0 : 0.45

                    Repeater {
                        model: [
                            { key: "scheduleStart", label: "Start", value: host.scheduleStart, minusCol: 0, plusCol: 1 },
                            { key: "scheduleEnd",   label: "End",   value: host.scheduleEnd,   minusCol: 2, plusCol: 3 }
                        ]
                        delegate: Rectangle {
                            required property var modelData
                            readonly property bool minusFocused: host.keyNav && host.displayFocusIndex === 4 && host.scheduleStepperCol === modelData.minusCol
                            readonly property bool plusFocused: host.keyNav && host.displayFocusIndex === 4 && host.scheduleStepperCol === modelData.plusCol
                            readonly property bool pillFocused: minusFocused || plusFocused
                            width: (parent.width - 6) / 2
                            height: 30
                            radius: 6
                            color: theme.softDeep

                            Text {
                                anchors.left: parent.left
                                anchors.leftMargin: 8
                                anchors.verticalCenter: parent.verticalCenter
                                text: modelData.label
                                color: pillFocused ? theme.fg : theme.fgMuted
                                font.family: theme.uiFontFamily
                                font.pixelSize: NotchMetrics.fontCaption
                                font.weight: Font.Medium
                            }

                            Row {
                                anchors.right: parent.right
                                anchors.rightMargin: 4
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: 4

                                Rectangle {
                                    width: 22
                                    height: 22
                                    radius: 4
                                    color: (minusMouse.containsMouse || minusFocused) ? theme.softHover : theme.softClear
                                    scale: minusMouse.pressed ? 0.98 : 1.0
                                    Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
                                    Rectangle { visible: minusFocused; x: 0; anchors.verticalCenter: parent.verticalCenter; width: 2; height: 12; radius: 1; color: theme.accent }
                                    Text {
                                        anchors.centerIn: parent
                                        text: "−"
                                        color: theme.fg
                                        font.pixelSize: NotchMetrics.fontBody
                                        font.weight: Font.Bold
                                    }
                                    MouseArea {
                                        id: minusMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            host.clearKeyNav();
                                            host.scheduleStepperCol = modelData.minusCol;
                                            const patch = { scheduleAuto: true };
                                            patch[modelData.key] = host.stepTime(modelData.value, -15);
                                            host.updateDisplayState(patch);
                                        }
                                    }
                                }

                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: modelData.value
                                    color: theme.fg
                                    font.family: theme.uiFontFamily
                                    font.pixelSize: NotchMetrics.fontBody
                                    font.weight: Font.Bold
                                    font.features: ({ "tnum": 1 })
                                }

                                Rectangle {
                                    width: 22
                                    height: 22
                                    radius: 4
                                    color: (plusMouse.containsMouse || plusFocused) ? theme.softHover : theme.softClear
                                    scale: plusMouse.pressed ? 0.98 : 1.0
                                    Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
                                    Rectangle { visible: plusFocused; x: 0; anchors.verticalCenter: parent.verticalCenter; width: 2; height: 12; radius: 1; color: theme.accent }
                                    Text {
                                        anchors.centerIn: parent
                                        text: "+"
                                        color: theme.fg
                                        font.pixelSize: NotchMetrics.fontBody
                                        font.weight: Font.Bold
                                    }
                                    MouseArea {
                                        id: plusMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            host.clearKeyNav();
                                            host.scheduleStepperCol = modelData.plusCol;
                                            const patch = { scheduleAuto: true };
                                            patch[modelData.key] = host.stepTime(modelData.value, 15);
                                            host.updateDisplayState(patch);
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }

        // 2. Paper / Reading Filter Card (Focus 5=Toggle, 6=Sepia/E-Ink, 7=Strength)
        Rectangle {
            width: parent.width
            height: 126
            radius: 12
            color: host.paperMode ? host.softPaper : theme.softCard

            // Soft outer focus-within rail (entry `interaction-states`).
            Rectangle {
                visible: host.keyNav && host.displayFocusIndex >= 5 && host.displayFocusIndex <= 7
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

                Item {
                    width: parent.width
                    height: 30

                    Rectangle {
                        visible: host.keyNav && host.displayFocusIndex === 5
                        anchors.left: parent.left
                        anchors.leftMargin: -7
                        anchors.verticalCenter: parent.verticalCenter
                        width: 2
                        height: 16
                        radius: 1
                        color: theme.accent
                    }

                    Row {
                        anchors.left: parent.left
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 8

                        Rectangle {
                            anchors.verticalCenter: parent.verticalCenter
                            width: 26
                            height: 26
                            radius: 6
                            color: host.paperMode ? host.paperColor : theme.softIconWell

                            UiIcon {
                                anchors.centerIn: parent
                                theme: host.theme
                                name: "description"
                                color: host.paperMode ? host.paperFg : theme.fgMuted
                                size: 16
                            }
                        }

                        Column {
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 3

                            Text {
                                text: "Paper Filter"
                                color: theme.fg
                                font.family: theme.uiFontFamily
                                font.pixelSize: 12
                                font.weight: Font.DemiBold
                            }

                            Text {
                                text: host.paperMode
                                    ? (host.paperStyle === "eink" ? "E-Ink low-glare reading" : "Warm sepia paper")
                                    : "Off"
                                color: host.paperMode ? host.paperColor : theme.fgMuted
                                font.family: theme.uiFontFamily
                                font.pixelSize: NotchMetrics.fontCaption
                                font.weight: Font.Medium
                            }
                        }
                    }

                    NotchToggleSwitch {
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        theme: host.theme
                        checked: host.paperMode
                        onColor: host.paperColor
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: { host.clearKeyNav(); host.updateDisplayState({ paperMode: !host.paperMode }); }
                    }
                }

                // Focus 6: Sepia / E-Ink style selector (←/→ moves focus, Enter/Space selects)
                NotchSegmentedControl {
                    width: parent.width
                    height: 28
                    theme: host.theme
                    tabs: ["Sepia", "E-Ink"]
                    activeColor: host.softPaper
                    activeTextColor: host.paperColor
                    currentIndex: host.paperStyle === "eink" ? 1 : 0
                    focusedIndex: (host.keyNav && host.displayFocusIndex === 6) ? host.paperStyleFocusCol : -1
                    onTabSelected: idx => {
                        host.clearKeyNav();
                        host.paperStyleFocusCol = idx;
                        host.updateDisplayState({ paperStyle: idx === 0 ? "warm" : "eink", paperMode: true });
                    }
                }

                // Focus 7: Dedicated Paper Strength slider row (matching Night Mode sliders)
                NotchSlimSlider {
                    width: parent.width
                    theme: host.theme
                    highlighted: host.keyNav && host.displayFocusIndex === 7
                    icon: "sliders"
                    label: "Paper Strength"
                    value: Math.min(1, Math.max(0, (host.paperStrength - 0.20) / 0.80))
                    onValueEdited: v => {
                        host.clearKeyNav();
                        const s = Math.round((0.20 + v * 0.80) * 20) / 20;
                        host.updateDisplayState({ paperStrength: s, paperMode: true });
                    }
                }
            }
        }

        NotchHintFooter {
            width: parent.width
            theme: host.theme
            expanded: host.hintsExpanded
            onToggleRequested: host.hintsExpanded = !host.hintsExpanded
            rows: host.nightHintRows
        }
    }
}
