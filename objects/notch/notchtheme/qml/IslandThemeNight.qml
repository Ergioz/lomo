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
            height: 252
            radius: 6
            readonly property bool uiSection: true
            color: tab.nightLive ? host.softWarm : theme.sectionFill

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

                    UiSwitch {
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        theme: host.theme
                        checked: host.nightMode
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: { host.clearKeyNav(); host.toggleNightMode(); }
                    }
                }

                // Focus 1: Kelvin slider (entry `slider` with named ends)
                Item {
                    width: parent.width
                    height: 42

                    Rectangle {
                        visible: host.keyNav && host.displayFocusIndex === 1
                        anchors.left: parent.left
                        anchors.leftMargin: -7
                        y: 8
                        width: 2
                        height: 14
                        radius: 1
                        color: theme.accent
                    }

                    // UiSlider insets its well by 2 and its bar by 4: widen it to line up with the rows around it.
                    UiSlider {
                        x: -2
                        width: parent.width + 6
                        theme: host.theme
                        icon: "light_mode"
                        label: "Temperature"
                        value: (host.nightKelvin - 2400) / 3600
                        valueText: host.nightKelvin + "K"
                        minLabel: "2400K Warm"
                        maxLabel: "6000K Daylight"
                        onValueEdited: v => {
                            host.displayFocusIndex = 1;
                            host.updateDisplayState({ nightKelvin: Math.round((2400 + v * 3600) / 100) * 100, nightMode: true });
                        }
                    }
                }

                // Focus 2: Gamma dimming slider
                Item {
                    width: parent.width
                    height: 30

                    Rectangle {
                        visible: host.keyNav && host.displayFocusIndex === 2
                        anchors.left: parent.left
                        anchors.leftMargin: -7
                        anchors.verticalCenter: parent.verticalCenter
                        width: 2
                        height: 14
                        radius: 1
                        color: theme.accent
                    }

                    UiSlider {
                        x: -2
                        width: parent.width + 6
                        theme: host.theme
                        icon: "contrast"
                        label: "Dimming (gamma)"
                        value: (host.nightGamma - 0.60) / 0.40
                        onValueEdited: v => {
                            host.clearKeyNav();
                            const g = Math.round((0.60 + v * 0.40) * 50) / 50;
                            host.updateDisplayState({ nightGamma: g, nightMode: true });
                        }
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

                    UiSwitch {
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        theme: host.theme
                        checked: host.scheduleAuto
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: { host.clearKeyNav(); host.updateDisplayState({ scheduleAuto: !host.scheduleAuto }); }
                    }
                }

                UiScheduleBar {
                    id: scheduleBar
                    function readClock() {
                        const d = new Date();
                        now = d.getHours() * 60 + d.getMinutes();
                    }
                    Timer {
                        interval: 30000
                        repeat: true
                        running: scheduleBar.visible
                        triggeredOnStart: true
                        onTriggered: scheduleBar.readClock()
                    }
                    width: parent.width
                    theme: host.theme
                    start: Math.round(host.timeToFraction(host.scheduleStart) * 1440)
                    end: Math.round(host.timeToFraction(host.scheduleEnd) * 1440)
                    enabled: host.scheduleAuto
                }

                Row {
                    width: parent.width
                    spacing: 6

                    Repeater {
                        model: [
                            { key: "scheduleStart", label: "Start", minusCol: 0, plusCol: 1 },
                            { key: "scheduleEnd",   label: "End",   minusCol: 2, plusCol: 3 }
                        ]
                        delegate: UiTimeStepper {
                            id: stepper
                            required property var modelData
                            readonly property bool keyed: host.keyNav && host.displayFocusIndex === 4
                            width: (parent.width - 6) / 2
                            theme: host.theme
                            label: modelData.label
                            // Stepping a time turns the schedule on, so the buttons stay usable while it is off.
                            dimmed: !host.scheduleAuto
                            minutes: Math.round(host.timeToFraction(host[modelData.key]) * 1440)
                            earlierCurrent: keyed && host.scheduleStepperCol === modelData.minusCol
                            laterCurrent: keyed && host.scheduleStepperCol === modelData.plusCol
                            onStepped: delta => {
                                host.clearKeyNav();
                                host.scheduleStepperCol = delta < 0 ? stepper.modelData.minusCol : stepper.modelData.plusCol;
                                const patch = { scheduleAuto: true };
                                patch[stepper.modelData.key] = host.stepTime(host[stepper.modelData.key], delta);
                                host.updateDisplayState(patch);
                            }
                        }
                    }
                }
            }
        }

        // 2. Paper / Reading Filter Card (Focus 5=Toggle, 6=Sepia/E-Ink, 7=Strength)
        Rectangle {
            width: parent.width
            height: 128
            radius: 6
            readonly property bool uiSection: true
            color: host.paperMode ? host.softPaper : theme.sectionFill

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

                    UiSwitch {
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        theme: host.theme
                        checked: host.paperMode
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: { host.clearKeyNav(); host.updateDisplayState({ paperMode: !host.paperMode }); }
                    }
                }

                // Focus 6: Sepia / E-Ink style selector (←/→ moves focus, Enter/Space selects)
                UiSegmented {
                    id: styleSeg
                    width: parent.width
                    height: 28
                    theme: host.theme
                    items: ["Sepia", "E-Ink"]
                    activeColor: host.softPaper
                    activeTextColor: host.paperColor
                    currentIndex: host.paperStyle === "eink" ? 1 : 0
                    focusedIndex: (host.keyNav && host.displayFocusIndex === 6) ? host.paperStyleFocusCol : -1
                    onItemSelected: idx => {
                        host.clearKeyNav();
                        host.paperStyleFocusCol = idx;
                        host.updateDisplayState({ paperStyle: idx === 0 ? "warm" : "eink", paperMode: true });
                    }
                }

                // Focus 7: Paper strength slider
                Item {
                    width: parent.width
                    height: 30

                    Rectangle {
                        visible: host.keyNav && host.displayFocusIndex === 7
                        anchors.left: parent.left
                        anchors.leftMargin: -7
                        anchors.verticalCenter: parent.verticalCenter
                        width: 2
                        height: 14
                        radius: 1
                        color: theme.accent
                    }

                    UiSlider {
                        x: -2
                        width: parent.width + 6
                        theme: host.theme
                        icon: "tune"
                        label: "Paper Strength"
                        value: (host.paperStrength - 0.20) / 0.80
                        onValueEdited: v => {
                            host.clearKeyNav();
                            const s = Math.round((0.20 + v * 0.80) * 20) / 20;
                            host.updateDisplayState({ paperStrength: s, paperMode: true });
                        }
                    }
                }
            }
        }
    }
}
