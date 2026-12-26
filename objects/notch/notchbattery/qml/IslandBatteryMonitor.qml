// Monitor tab of the Battery panel: CPU/GPU rings, RAM/DISK bars, network,
// services and the system tray overview. Split out of IslandBatteryPanel.qml;
// all state lives in the panel (`host`).
import QtQuick
import Quickshell
import Quickshell.Networking
import Quickshell.Bluetooth
import Quickshell.Services.SystemTray
import Quickshell.Services.UPower
import "../../../uikit/qml"
import "../../../uikit/qml/ui"

NotchViewPane {
    id: tab

    // The Battery panel that owns state, keyboard focus and daemon commands.
    required property var host
    readonly property var theme: host.theme

    anchors.fill: parent
    active: host.tabIndex === host.tabMonitor && host.monitorSubView === ""
    slideDirection: host.viewSlideDir

    readonly property var hintRows: [
        [
            { key: "↑↓←→", label: "Move" },
            { key: "␣/↵", label: "Open" }
        ],
        NotchFormat.tabsHintRow
    ]

    Column {
        anchors.fill: parent
        spacing: 6

    // Top Row: CPU & GPU Ring Cards
    Row {
        width: parent.width
        spacing: 6

        // CPU Card
        Rectangle {
            width: (parent.width - 6) / 2
            height: 74
            radius: 6
            scale: cpuCardMouse.pressed ? 0.98 : 1.0
            color: (cpuCardMouse.containsMouse || host.monitorFocusIndex === 0) ? theme.sectionCurrent : theme.sectionFill
            readonly property bool uiSection: true
            Rectangle {
                anchors.fill: parent
                radius: 6
                visible: cpuCardMouse.pressed
                color: Qt.rgba(theme.fg.r, theme.fg.g, theme.fg.b, 0.10)
            }
            Rectangle { visible: host.monitorFocusIndex === 0; x: 0; anchors.verticalCenter: parent.verticalCenter; width: 2; height: Math.max(12, parent.height - 24); radius: 1; color: theme.accent }

            Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }

            UiRingGauge {
                id: cpuRing
                anchors.left: parent.left
                anchors.leftMargin: 8
                anchors.verticalCenter: parent.verticalCenter
                theme: host.theme
                percent: host.sysStats.cpu ? host.sysStats.cpu.percent : 0
                available: true
            }

            Item {
                anchors.left: cpuRing.right
                anchors.leftMargin: 8
                anchors.right: parent.right
                anchors.rightMargin: 24
                anchors.verticalCenter: parent.verticalCenter
                height: 54

                Text {
                    anchors.left: parent.left
                    anchors.top: parent.top
                    text: "CPU"
                    color: theme.fgMuted
                    font.family: theme.uiFontFamily
                    font.pixelSize: 11
                    font.weight: Font.DemiBold
                    font.letterSpacing: 0
                }

                UiNotice {
                    readonly property var tempVal: host.sysStats.cpu ? host.sysStats.cpu.tempC : null
                    visible: tempVal !== null && tempVal !== undefined
                    anchors.right: parent.right
                    anchors.top: parent.top
                    theme: tab.theme
                    text: visible ? Math.round(tempVal) + "°C" : ""
                    tone: (tempVal !== null && tempVal !== undefined && tempVal >= 80) ? "danger"
                        : (tempVal !== null && tempVal !== undefined && tempVal >= 65) ? "warning"
                        : "success"
                }

                Text {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    y: 19
                    text: host.sysStats.cpu && host.sysStats.cpu.freqGhz !== null && host.sysStats.cpu.freqGhz !== undefined
                        ? Number(host.sysStats.cpu.freqGhz).toFixed(1) + " GHz"
                        : (host.sysStats.cpu ? host.sysStats.cpu.percent + "%" : "—")
                    color: theme.fg
                    font.family: theme.uiFontFamily
                    font.pixelSize: 13
                    font.weight: Font.Bold
                    elide: Text.ElideRight
                }

                Text {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    text: host.sysStats.cpu
                        ? (host.sysStats.cpu.cores + " cores · " + Number(host.sysStats.cpu.load1 || 0).toFixed(1) + " load")
                        : ""
                    color: theme.fgMuted
                    font.family: theme.uiFontFamily
                    font.pixelSize: NotchMetrics.fontCaption
                    elide: Text.ElideRight
                }
            }

            UiIcon {
                anchors.right: parent.right
                anchors.rightMargin: 8
                anchors.verticalCenter: parent.verticalCenter
                theme: tab.theme
                name: "chevron_right"
                color: (cpuCardMouse.containsMouse || host.monitorFocusIndex === 0) ? theme.fg : theme.fgMuted
                size: 16
            }

            MouseArea {
                id: cpuCardMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: host.openMonitorSubView("cpu")
            }
        }

        // GPU Card
        Rectangle {
            width: (parent.width - 6) / 2
            height: 74
            radius: 6
            scale: gpuCardMouse.pressed ? 0.98 : 1.0
            color: (gpuCardMouse.containsMouse || host.monitorFocusIndex === 1) ? theme.sectionCurrent : theme.sectionFill
            readonly property bool uiSection: true
            Rectangle {
                anchors.fill: parent
                radius: 6
                visible: gpuCardMouse.pressed
                color: Qt.rgba(theme.fg.r, theme.fg.g, theme.fg.b, 0.10)
            }
            Rectangle { visible: host.monitorFocusIndex === 1; x: 0; anchors.verticalCenter: parent.verticalCenter; width: 2; height: Math.max(12, parent.height - 24); radius: 1; color: theme.accent }

            Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }

            readonly property var gpuData: host.sysStats.gpu || ({ available: false })
            readonly property bool gpuHasPct: gpuData.available && gpuData.percent !== null && gpuData.percent !== undefined

            UiRingGauge {
                id: gpuRing
                anchors.left: parent.left
                anchors.leftMargin: 8
                anchors.verticalCenter: parent.verticalCenter
                theme: host.theme
                percent: parent.gpuHasPct ? parent.gpuData.percent : 0
                available: parent.gpuHasPct
            }

            Item {
                anchors.left: gpuRing.right
                anchors.leftMargin: 8
                anchors.right: parent.right
                anchors.rightMargin: 24
                anchors.verticalCenter: parent.verticalCenter
                height: 54

                Text {
                    anchors.left: parent.left
                    anchors.top: parent.top
                    text: "GPU"
                    color: theme.fgMuted
                    font.family: theme.uiFontFamily
                    font.pixelSize: 11
                    font.weight: Font.DemiBold
                    font.letterSpacing: 0
                }

                UiNotice {
                    readonly property var tempVal: parent.parent.gpuData.tempC
                    visible: tempVal !== null && tempVal !== undefined
                    anchors.right: parent.right
                    anchors.top: parent.top
                    theme: tab.theme
                    text: visible ? Math.round(tempVal) + "°C" : ""
                    tone: (tempVal !== null && tempVal !== undefined && tempVal >= 80) ? "danger"
                        : (tempVal !== null && tempVal !== undefined && tempVal >= 65) ? "warning"
                        : "success"
                }

                Text {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    y: 19
                    text: parent.parent.gpuData.available
                        ? (parent.parent.gpuData.name || "GPU")
                        : "Unavailable"
                    color: parent.parent.gpuData.available ? theme.fg : theme.fgMuted
                    font.family: theme.uiFontFamily
                    font.pixelSize: 13
                    font.weight: Font.Bold
                    elide: Text.ElideRight
                }

                Text {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    text: {
                        const g = parent.parent.gpuData;
                        if (!g.available) return "no sensor";
                        if (g.freqGhz !== null && g.freqGhz !== undefined) {
                            return Number(g.freqGhz).toFixed(1) + " GHz · active";
                        }
                        return "active";
                    }
                    color: theme.fgMuted
                    font.family: theme.uiFontFamily
                    font.pixelSize: NotchMetrics.fontCaption
                    elide: Text.ElideRight
                }
            }

            UiIcon {
                anchors.right: parent.right
                anchors.rightMargin: 8
                anchors.verticalCenter: parent.verticalCenter
                theme: tab.theme
                name: "chevron_right"
                color: (gpuCardMouse.containsMouse || host.monitorFocusIndex === 1) ? theme.fg : theme.fgMuted
                size: 16
            }

            MouseArea {
                id: gpuCardMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: host.openMonitorSubView("gpu")
            }
        }
    }

    // Bottom Row: RAM & DISK Linear Bar Cards
    Row {
        width: parent.width
        spacing: 6

        component LinearMetricCard: Rectangle {
            id: mcard
            property string label: ""
            property int percent: 0
            property string primaryValue: ""
            property string secondaryValue: ""
            property bool kbdFocused: false
            signal clicked()

            width: (parent.width - 6) / 2
            height: 58
            radius: 6
            scale: mcardMouse.pressed ? 0.98 : 1.0
            color: (mcardMouse.containsMouse || kbdFocused) ? theme.sectionCurrent : theme.sectionFill
            readonly property bool uiSection: true
            Rectangle {
                anchors.fill: parent
                radius: 6
                visible: mcardMouse.pressed
                color: Qt.rgba(theme.fg.r, theme.fg.g, theme.fg.b, 0.10)
            }
            Rectangle { visible: kbdFocused; x: 0; anchors.verticalCenter: parent.verticalCenter; width: 2; height: Math.max(12, parent.height - 24); radius: 1; color: theme.accent }

            Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }

            Item {
                anchors.fill: parent
                anchors.leftMargin: 12
                anchors.rightMargin: 24
                anchors.topMargin: 8
                anchors.bottomMargin: 8

                Text {
                    anchors.left: parent.left
                    anchors.top: parent.top
                    text: mcard.label
                    color: theme.fgMuted
                    font.family: theme.uiFontFamily
                    font.pixelSize: 11
                    font.weight: Font.DemiBold
                    font.letterSpacing: 0
                }

                Text {
                    anchors.right: parent.right
                    anchors.top: parent.top
                    text: mcard.percent + "%"
                    color: theme.fgMuted
                    font.family: theme.uiFontFamily
                    font.pixelSize: NotchMetrics.fontCaption
                    font.weight: Font.DemiBold
                }

                Row {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    y: 15
                    spacing: 4

                    Text {
                        anchors.baseline: secVal.baseline
                        text: mcard.primaryValue
                        color: theme.fg
                        font.family: theme.uiFontFamily
                        font.pixelSize: 13
                        font.weight: Font.Bold
                    }

                    Text {
                        id: secVal
                        text: mcard.secondaryValue
                        color: theme.fgMuted
                        font.family: theme.uiFontFamily
                        font.pixelSize: NotchMetrics.fontCaption
                        font.weight: Font.Medium
                    }
                }

                UiProgressBar {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    theme: tab.theme
                    percent: mcard.percent
                }
            }

            UiIcon {
                anchors.right: parent.right
                anchors.rightMargin: 8
                anchors.verticalCenter: parent.verticalCenter
                theme: tab.theme
                name: "chevron_right"
                color: (mcardMouse.containsMouse || mcard.kbdFocused) ? theme.fg : theme.fgMuted
                size: 16
            }

            MouseArea {
                id: mcardMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: mcard.clicked()
            }
        }

        LinearMetricCard {
            label: "RAM"
            kbdFocused: host.monitorFocusIndex === 2
            percent: host.sysStats.ram ? host.sysStats.ram.percent : 0
            primaryValue: host.sysStats.ram
                ? Number(host.sysStats.ram.usedGb || 0).toFixed(1) + " GB"
                : "0.0 GB"
            secondaryValue: host.sysStats.ram
                ? "of " + Math.round(host.sysStats.ram.totalGb || 0) + " GB"
                : ""
            onClicked: host.openMonitorSubView("ram")
        }

        LinearMetricCard {
            label: "Disk"
            kbdFocused: host.monitorFocusIndex === 3
            percent: host.sysStats.disk ? host.sysStats.disk.percent : 0
            primaryValue: host.sysStats.disk
                ? Math.round(host.sysStats.disk.usedGb || 0) + " GB"
                : "0 GB"
            secondaryValue: host.sysStats.disk
                ? "of " + Math.round(host.sysStats.disk.totalGb || 0) + " GB"
                : ""
            onClicked: host.openMonitorSubView("disk")
        }
    }

    // Full-width Live Network & Power Card (clickable -> Network & Wi-Fi Inspector)
    Rectangle {
        width: parent.width
        height: 54
        radius: 6
        scale: netCardMouse.pressed ? 0.98 : 1.0
        color: (netCardMouse.containsMouse || host.monitorFocusIndex === 4) ? theme.sectionCurrent : theme.sectionFill
            readonly property bool uiSection: true
        Rectangle {
            anchors.fill: parent
            radius: 6
            visible: netCardMouse.pressed
            color: Qt.rgba(theme.fg.r, theme.fg.g, theme.fg.b, 0.10)
        }
        Rectangle { visible: host.monitorFocusIndex === 4; x: 0; anchors.verticalCenter: parent.verticalCenter; width: 2; height: Math.max(12, parent.height - 24); radius: 1; color: theme.accent }

        Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }

        Column {
            anchors.left: parent.left
            anchors.leftMargin: 12
            anchors.right: netRightCol.left
            anchors.rightMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            spacing: 3

            Text {
                text: {
                    const iface = host.sysStats.net && host.sysStats.net.iface
                        ? host.sysStats.net.iface : "";
                    return iface ? ("Net & Power · " + iface) : "Net & Power";
                }
                color: theme.fgMuted
                font.family: theme.uiFontFamily
                font.pixelSize: 11
                font.weight: Font.DemiBold
                font.letterSpacing: 0
            }

            Row {
                spacing: 8

                Text {
                    text: "↓ " + (host.sysStats.net ? (host.sysStats.net.downLabel || "0 B/s") : "0 B/s")
                    color: theme.accent
                    font.family: theme.uiFontFamily
                    font.pixelSize: 12
                    font.weight: Font.Bold
                }

                Text {
                    text: "↑ " + (host.sysStats.net ? (host.sysStats.net.upLabel || "0 B/s") : "0 B/s")
                    color: theme.secondary
                    font.family: theme.uiFontFamily
                    font.pixelSize: NotchMetrics.fontBody
                    font.weight: Font.Bold
                }

                Text {
                    visible: host.sysStats.net && host.sysStats.net.dbm !== null && host.sysStats.net.dbm !== undefined
                    text: visible ? ("· " + host.sysStats.net.dbm + " dBm") : ""
                    color: theme.fgMuted
                    font.family: theme.uiFontFamily
                    font.pixelSize: NotchMetrics.fontCaption
                }
            }
        }

        Column {
            id: netRightCol
            anchors.right: parent.right
            anchors.rightMargin: 28
            anchors.verticalCenter: parent.verticalCenter
            spacing: 3

            Text {
                anchors.right: parent.right
                text: (host.hasBattery && host.battery && host.battery.changeRate > 0.05)
                    ? (host.battery.changeRate.toFixed(1) + " W")
                    : (host.hasBattery ? (host.batteryPercent + "%") : "AC")
                color: theme.fg
                font.family: theme.uiFontFamily
                font.pixelSize: NotchMetrics.fontBody
                font.weight: Font.Bold
            }

            Text {
                anchors.right: parent.right
                text: (host.sysStats.cpu && host.sysStats.cpu.tempC !== null && host.sysStats.cpu.tempC !== undefined)
                    ? ("Pkg " + Math.round(host.sysStats.cpu.tempC) + "°C")
                    : "Telemetry"
                color: theme.fgMuted
                font.family: theme.uiFontFamily
                font.pixelSize: NotchMetrics.fontMicro
            }
        }

        UiIcon {
            anchors.right: parent.right
            anchors.rightMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            theme: tab.theme
            name: "chevron_right"
            color: (netCardMouse.containsMouse || host.monitorFocusIndex === 4) ? theme.fg : theme.fgMuted
            size: 16
        }

        MouseArea {
            id: netCardMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: host.openMonitorSubView("network")
        }
    }

    // Full-width Live Systemd Services Card (clickable -> Services Inspector)
    Rectangle {
        width: parent.width
        height: 56
        radius: 6
        scale: svcCardMouse.pressed ? 0.98 : 1.0
        color: (svcCardMouse.containsMouse || host.monitorFocusIndex === 5) ? theme.sectionCurrent : theme.sectionFill
            readonly property bool uiSection: true
        Rectangle {
            anchors.fill: parent
            radius: 6
            visible: svcCardMouse.pressed
            color: Qt.rgba(theme.fg.r, theme.fg.g, theme.fg.b, 0.10)
        }
        Rectangle { visible: host.monitorFocusIndex === 5; x: 0; anchors.verticalCenter: parent.verticalCenter; width: 2; height: Math.max(12, parent.height - 24); radius: 1; color: theme.accent }

        Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }

        Column {
            anchors.fill: parent
            anchors.leftMargin: 12
            anchors.rightMargin: 24
            anchors.topMargin: 8
            anchors.bottomMargin: 8
            spacing: 8

            Text {
                text: "Services"
                color: theme.fgMuted
                font.family: theme.uiFontFamily
                font.pixelSize: 11
                font.weight: Font.DemiBold
                font.letterSpacing: 0
            }

            Row {
                width: parent.width
                spacing: 12

                Repeater {
                    model: host.sysStats.services || []
                    delegate: UiNotice {
                        required property var modelData
                        theme: tab.theme
                        text: modelData.name
                        tone: modelData.active ? "success" : "neutral"
                    }
                }
            }
        }

        UiIcon {
            anchors.right: parent.right
            anchors.rightMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            theme: tab.theme
            name: "chevron_right"
            color: (svcCardMouse.containsMouse || host.monitorFocusIndex === 5) ? theme.fg : theme.fgMuted
            size: 16
        }

        MouseArea {
            id: svcCardMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: host.openMonitorSubView("services")
        }
    }

    // SNI System Tray Bar (hidden cleanly when empty; click to manage background apps)
    Rectangle {
        visible: host.hasTrayItems
        width: parent.width
        height: 42
        radius: 6
        scale: trayCardMouse.pressed ? 0.98 : 1.0
        color: (trayCardMouse.containsMouse || host.monitorFocusIndex === 6) ? theme.sectionCurrent : theme.sectionFill
            readonly property bool uiSection: true
        Rectangle {
            anchors.fill: parent
            radius: 6
            visible: trayCardMouse.pressed
            color: Qt.rgba(theme.fg.r, theme.fg.g, theme.fg.b, 0.10)
        }
        Rectangle { visible: host.monitorFocusIndex === 6; x: 0; anchors.verticalCenter: parent.verticalCenter; width: 2; height: Math.max(12, parent.height - 24); radius: 1; color: theme.accent }

        Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }

        // Declared BEFORE tray icons so icon clicks take priority.
        MouseArea {
            id: trayCardMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: host.openMonitorSubView("tray")
        }

        Text {
            anchors.left: parent.left
            anchors.leftMargin: 12
            anchors.verticalCenter: parent.verticalCenter
            text: "System tray · " + SystemTray.items.values.length
            color: theme.fgMuted
            font.family: theme.uiFontFamily
            font.pixelSize: 11
            font.weight: Font.DemiBold
            font.letterSpacing: 0
        }

        Row {
            anchors.right: trayChevron.left
            anchors.rightMargin: 6
            anchors.verticalCenter: parent.verticalCenter
            spacing: 6

            Repeater {
                model: SystemTray.items
                delegate: Rectangle {
                    id: trayIcon
                    required property var modelData
                    width: 26
                    height: 26
                    radius: 6
                    scale: trayMouse.pressed ? 0.98 : 1.0
                    color: theme.trayIconPlate
                    Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }

                    Rectangle {
                        anchors.fill: parent
                        radius: 6
                        color: trayMouse.pressed
                            ? Qt.rgba(theme.fg.r, theme.fg.g, theme.fg.b, 0.10)
                            : (trayMouse.containsMouse ? Qt.rgba(theme.fg.r, theme.fg.g, theme.fg.b, 0.08) : theme.softClear)
                    }

                    Image {
                        anchors.centerIn: parent
                        width: 16
                        height: 16
                        source: trayIcon.modelData.icon
                        sourceSize: Qt.size(32, 32)
                        fillMode: Image.PreserveAspectFit
                        smooth: true
                    }

                    MouseArea {
                        id: trayMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        cursorShape: Qt.PointingHandCursor
                        onClicked: mouse => {
                            if (mouse.button === Qt.RightButton || trayIcon.modelData.onlyMenu) {
                                host.openTrayMenu(trayIcon.modelData, trayIcon);
                            } else {
                                trayIcon.modelData.activate();
                                host.closeRequested();
                            }
                        }
                    }

                    property bool tipShown: false
                    readonly property string tipText: trayIcon.modelData.tooltipTitle || trayIcon.modelData.title || trayIcon.modelData.id || ""
                    readonly property bool wantTip: trayMouse.containsMouse && tipText !== ""
                    onWantTipChanged: {
                        trayTipWait.stop();
                        if (!wantTip) tipShown = false;
                        else trayTipWait.start();
                    }
                    Timer {
                        id: trayTipWait
                        interval: 500
                        onTriggered: trayIcon.tipShown = trayIcon.wantTip
                    }
                    UiTooltip {
                        theme: tab.theme
                        shown: trayIcon.tipShown && trayIcon.wantTip
                        label: trayIcon.tipText
                        prefer: "above"
                        anchorX: 0
                        anchorY: 0
                        anchorW: trayIcon.width
                        anchorH: trayIcon.height
                    }
                }
            }
        }

        UiIcon {
            id: trayChevron
            anchors.right: parent.right
            anchors.rightMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            theme: tab.theme
            name: "chevron_right"
            color: (trayCardMouse.containsMouse || host.monitorFocusIndex === 6) ? theme.fg : theme.fgMuted
            size: 16
        }
    }

    }
}
