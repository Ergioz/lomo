// Control Center tab of the Battery panel: Wi-Fi/Bluetooth tiles, NordVPN row,
// sliders and the power-profile footer. Split out of IslandBatteryPanel.qml;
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
    active: host.tabIndex === host.tabControl && host.subView === ""
    slideDirection: host.viewSlideDir

    // Keys of each focusable control, indexed by `host.controlFocusIndex`
    // (Wi-Fi, Bluetooth, NordVPN, Volume, Microphone, Brightness, Power profile).
    // A key that does nothing on a control is not listed for it.
    readonly property var tileKeys: [
        { key: "↑↓←→", label: "Move" }, { key: "␣", label: "Toggle" }, { key: "↵", label: "Open" }
    ]
    readonly property var vpnKeys: host.vpnAvailable
        ? [{ key: "↑↓", label: "Move" }, { key: "␣", label: "Toggle" }, { key: "↵", label: "Open" }]
        : [{ key: "↑↓", label: "Move" }]
    readonly property var volumeKeys: {
        const keys = [{ key: "↑↓", label: "Move" }, { key: "←→", label: "Adjust" }, { key: "␣", label: "Mute" }];
        if (host.audioSinks.length > 0) keys.push({ key: "↵", label: "Devices" });
        return keys;
    }
    readonly property var micKeys: {
        const keys = [{ key: "↑↓", label: "Move" }, { key: "←→", label: "Adjust" }, { key: "␣", label: "Mute" }];
        if (host.audioSources.length > 0) keys.push({ key: "↵", label: "Devices" });
        return keys;
    }
    readonly property var brightnessKeys: [{ key: "↑↓", label: "Move" }, { key: "←→", label: "Adjust" }]
    readonly property var profileKeys: [
        { key: "↑↓", label: "Move" }, { key: "←→", label: "Pick" }, { key: "␣/↵", label: "Apply" }
    ]
    readonly property var focusKeys: [tileKeys, tileKeys, vpnKeys, volumeKeys, micKeys, brightnessKeys, profileKeys]

    // Shortcut rows for the focused control, plus the shared tab row.
    readonly property var hintRows: [
        focusKeys[host.controlFocusIndex] || [{ key: "↑↓←→", label: "Move" }],
        NotchFormat.tabsHintRow
    ]

    Column {
        anchors.fill: parent
        spacing: 8

    // Bento 2+1 Connectivity: Wi-Fi & Bluetooth side-by-side + NordVPN full-width
    Column {
        width: parent.width
        spacing: 6

        Row {
            width: parent.width
            spacing: 6

            // 1. Wi-Fi
            NotchTile {
                theme: host.theme
                icon: "wifi"
                title: "Wi-Fi"
                active: Networking.wifiEnabled
                available: host.wifiDevice !== null
                kbdFocused: host.controlFocusIndex === 0
                statusText: {
                    if (!host.wifiDevice) return "N/A";
                    if (!Networking.wifiEnabled) return "Off";
                    return host.activeWifiNetwork ? host.activeWifiNetwork.name : "Not connected";
                }
                onToggled: RuntimeMode.toggleWifi()
                onDrilldownClicked: host.openSubView("wifi")
            }

            // 2. Bluetooth
            NotchTile {
                theme: host.theme
                icon: "bluetooth"
                title: "Bluetooth"
                readonly property bool btOn: host.btAdapter !== null && host.btAdapter.enabled
                active: btOn
                available: host.btAdapter !== null
                kbdFocused: host.controlFocusIndex === 1
                statusText: {
                    if (!host.btAdapter) return "N/A";
                    if (!btOn) return "Off";
                    const devs = host.connectedBtDevices;
                    if (devs.length === 1) {
                        const d = devs[0];
                        const nm = d.name || d.deviceName || "Connected";
                        return d.batteryAvailable
                            ? nm + " · " + Math.round(d.battery * 100) + "%"
                            : nm;
                    }
                    if (devs.length > 1) return devs.length + " connected";
                    return "On";
                }
                onToggled: {
                    if (host.btAdapter) host.btAdapter.enabled = !host.btAdapter.enabled;
                }
                onDrilldownClicked: host.openSubView("bluetooth")
            }
        }

        // 3. VPN full-width pill with service picker / provider drill-down
        Rectangle {
            id: vpnPill
            width: parent.width
            height: 38
            radius: 12
            scale: vpnMainMouse.pressed ? 0.98 : 1.0
            color: host.vpnConnected ? theme.softAccent
                : (vpnMainMouse.containsMouse || host.controlFocusIndex === 2) ? theme.softHover
                : theme.softCard
            opacity: host.vpnAvailable ? 1.0 : 0.5
            Rectangle { visible: host.controlFocusIndex === 2; x: 0; anchors.verticalCenter: parent.verticalCenter; width: 2; height: 18; radius: 1; color: theme.accent }

            Behavior on scale { NumberAnimation { duration: 110; easing.type: Easing.OutCubic } }
            Behavior on color { ColorAnimation { duration: 150; easing.type: Easing.OutQuad } }

            Rectangle {
                id: vpnBadge
                anchors.left: parent.left
                anchors.leftMargin: 8
                anchors.verticalCenter: parent.verticalCenter
                width: 22
                height: 22
                radius: 6
                color: host.vpnConnected ? theme.accent : theme.softIconWell

                UiIcon {
                    anchors.centerIn: parent
                    theme: tab.theme
                    name: "vpn_lock"
                    color: host.vpnConnected ? theme.accentFg : theme.fgMuted
                    size: 16
                }
            }

            Row {
                anchors.left: vpnBadge.right
                anchors.leftMargin: 8
                anchors.right: vpnChevBtn.left
                anchors.rightMargin: 4
                anchors.verticalCenter: parent.verticalCenter
                spacing: 8

                Text {
                    id: vpnTitleTxt
                    anchors.verticalCenter: parent.verticalCenter
                    text: "VPN"
                    color: theme.fg
                    font.family: theme.uiFontFamily
                    font.pixelSize: 11
                    font.weight: Font.DemiBold
                }

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    width: Math.max(0, parent.width - vpnTitleTxt.implicitWidth - 8)
                    text: {
                        if (host.vpnBusy) return "Working...";
                        if (!host.vpnAvailable) return "Unavailable";
                        if (host.vpnConnected) return host.vpnLocation || "Connected";
                        if (host.vpnAccount && host.vpnAccount.available && !host.vpnAccount.loggedIn) return "Sign in";
                        return host.vpnStatus || "Disconnected";
                    }
                    color: host.vpnConnected ? theme.accent : theme.fgMuted
                    font.family: theme.uiFontFamily
                    font.pixelSize: NotchMetrics.fontBody
                    font.weight: Font.Medium
                    elide: Text.ElideRight
                }
            }

            MouseArea {
                id: vpnMainMouse
                anchors.left: parent.left
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                anchors.right: vpnChevBtn.left
                hoverEnabled: true
                enabled: host.vpnAvailable && !host.vpnBusy
                cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                onClicked: host.toggleVpn()
            }

            Item {
                id: vpnChevBtn
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                width: 30

                // Matches UiTile chevron hover pill (entry `tile`, 2026-12-24 option B).
                Rectangle {
                    anchors.right: parent.right
                    anchors.rightMargin: 6
                    anchors.verticalCenter: parent.verticalCenter
                    width: 22
                    height: 22
                    radius: 6
                    color: (vpnChevMouse.containsMouse && host.vpnAvailable)
                        ? Qt.rgba(theme.fg.r, theme.fg.g, theme.fg.b, host.vpnConnected ? 0.18 : 0.16)
                        : theme.softClear
                }

                UiIcon {
                    anchors.right: parent.right
                    anchors.rightMargin: 8
                    anchors.verticalCenter: parent.verticalCenter
                    theme: tab.theme
                    name: "chevron_right"
                    size: 16
                    color: (vpnChevMouse.containsMouse || vpnMainMouse.containsMouse || host.controlFocusIndex === 2) ? theme.fg : theme.fgMuted
                }

                MouseArea {
                    id: vpnChevMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    enabled: host.vpnAvailable
                    cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                    onClicked: host.openSubView("vpn")
                }
            }
        }
    }

    // Slim Sliders Soft-Fill Card (Volume, Microphone, optional Brightness)
    Rectangle {
        width: parent.width
        height: host.brightnessAvailable ? 116 : 82
        radius: 12
        color: (host.controlFocusIndex >= 3 && host.controlFocusIndex <= 5) ? theme.softHover : theme.cardFill
        Rectangle { visible: host.controlFocusIndex >= 3 && host.controlFocusIndex <= 5; x: 0; anchors.verticalCenter: parent.verticalCenter; width: 2; height: Math.max(12, parent.height - 24); radius: 1; color: theme.accent; opacity: 0.35 }

        Column {
            anchors.fill: parent
            anchors.leftMargin: 12
            anchors.rightMargin: 12
            anchors.topMargin: 8
            anchors.bottomMargin: 8
            spacing: 6

            NotchSlimSlider {
                width: parent.width
                theme: host.theme
                highlighted: host.controlFocusIndex === 3
                icon: host.audioMuted || host.audioVolume <= 0.001 ? "volume_off" : "volume_up"
                label: "Volume"
                detailText: host.audioSink
                    ? (host.audioSink.nickname || host.audioSink.description || "Default")
                    : "Default"
                detailClickable: host.audioSinks.length > 0
                value: host.audioVolume
                muted: host.audioMuted
                canMute: true
                onValueEdited: v => host.setAudioVolume(v)
                onIconClicked: host.toggleAudioMute()
                onDetailClicked: host.openSubView("audio")
            }

            NotchSlimSlider {
                width: parent.width
                theme: host.theme
                highlighted: host.controlFocusIndex === 4
                icon: host.micMuted || host.micVolume <= 0.001 ? "mic_off" : "mic"
                label: "Microphone"
                detailText: host.audioSource
                    ? (host.audioSource.nickname || host.audioSource.description || "")
                    : ""
                detailClickable: host.audioSources.length > 0
                value: host.micVolume
                muted: host.micMuted
                canMute: true
                onValueEdited: v => host.setMicVolume(v)
                onIconClicked: host.toggleMicMute()
                onDetailClicked: host.openSubView("mic")
            }

            NotchSlimSlider {
                visible: host.brightnessAvailable
                width: parent.width
                theme: host.theme
                highlighted: host.controlFocusIndex === 5
                icon: "sun"
                label: "Brightness"
                value: host.brightnessValue
                canMute: false
                onValueEdited: v => host.setBrightness(v)
            }
        }
    }

    // Compact Battery + 3-Icon Power Profile Footer Strip (Proposal B)
    Rectangle {
        id: energyFooter
        width: parent.width
        height: 48
        radius: 12
        color: host.controlFocusIndex === 6 ? theme.softHover : theme.cardFill
        Rectangle { visible: host.controlFocusIndex === 6; x: 0; anchors.verticalCenter: parent.verticalCenter; width: 2; height: Math.max(12, parent.height - 24); radius: 1; color: theme.accent; opacity: 0.35 }

        readonly property var profileOptions: PowerProfiles.hasPerformanceProfile
            ? [
                { icon: "leaf",     label: "Power Saver", value: PowerProfile.PowerSaver },
                { icon: "activity", label: "Balanced",    value: PowerProfile.Balanced },
                { icon: "bolt",     label: "Performance", value: PowerProfile.Performance }
            ]
            : [
                { icon: "leaf",     label: "Power Saver", value: PowerProfile.PowerSaver },
                { icon: "activity", label: "Balanced",    value: PowerProfile.Balanced }
            ]

        // Left: Battery telemetry + slim charge bar
        Column {
            anchors.left: parent.left
            anchors.leftMargin: 12
            anchors.right: profSegTrack.left
            anchors.rightMargin: 12
            anchors.verticalCenter: parent.verticalCenter
            spacing: 6

            Row {
                width: parent.width
                spacing: 6

                Text {
                    id: footPctTxt
                    anchors.baseline: footMetaTxt.baseline
                    text: host.hasBattery ? (host.batteryPercent + "%") : "AC"
                    color: theme.fg
                    font.family: theme.uiFontFamily
                    font.pixelSize: 13
                    font.weight: Font.Bold
                }

                Text {
                    id: footMetaTxt
                    width: Math.max(0, parent.width - footPctTxt.implicitWidth - 6)
                    text: {
                        const parts = [host.activeProfileLabel];
                        if (host.hasBattery && host.battery) {
                            if (host.battery.state === UPowerDeviceState.Charging && host.battery.timeToFull > 0) {
                                parts.push(NotchFormat.duration(host.battery.timeToFull));
                            } else if (host.battery.state === UPowerDeviceState.Discharging && host.battery.timeToEmpty > 0) {
                                parts.push(NotchFormat.duration(host.battery.timeToEmpty));
                            } else if (host.battery.state === UPowerDeviceState.FullyCharged) {
                                parts.push("Full");
                            }
                            if (host.battery.changeRate && host.battery.changeRate > 0.05) {
                                parts.push(host.battery.changeRate.toFixed(1) + " W");
                            }
                        }
                        return parts.join(" · ");
                    }
                    color: theme.fgMuted
                    font.family: theme.uiFontFamily
                    font.pixelSize: NotchMetrics.fontCaption
                    font.weight: Font.Medium
                    elide: Text.ElideRight
                }
            }

            UiProgressBar {
                width: parent.width
                theme: tab.theme
                percent: host.hasBattery ? host.batteryPercent : 100
                semantic: false
            }
        }

        // Right: Compact 3-icon Power Profile segmented pill
        Rectangle {
            id: profSegTrack
            anchors.right: parent.right
            anchors.rightMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            width: energyFooter.profileOptions.length === 3 ? 114 : 78
            height: 30
            radius: 6
            color: theme.softDeep

            Row {
                anchors.fill: parent
                anchors.margins: 3
                spacing: 3

                Repeater {
                    model: energyFooter.profileOptions
                    delegate: Rectangle {
                        id: profIconSeg
                        required property var modelData
                        required property int index
                        readonly property bool selected: PowerProfiles.profile === modelData.value
                        readonly property bool kbdFocused: host.controlFocusIndex === 6 && host.powerProfileFocusCol === index
                        readonly property int count: energyFooter.profileOptions.length
                        width: (parent.width - (count - 1) * 3) / count
                        height: parent.height
                        radius: 4
                        color: selected ? theme.softCard
                            : (profIconMouse.containsMouse || kbdFocused) ? theme.softHover
                            : theme.softClear
                        Rectangle { visible: kbdFocused; x: 0; anchors.verticalCenter: parent.verticalCenter; width: 2; height: 12; radius: 1; color: theme.accent }

                        Behavior on color { ColorAnimation { duration: 140 } }

                        UiIcon {
                            anchors.centerIn: parent
                            theme: tab.theme
                            name: profIconSeg.modelData.icon === "leaf" ? "eco" : (profIconSeg.modelData.icon === "activity" ? "show_chart" : profIconSeg.modelData.icon)
                            color: profIconSeg.selected ? theme.accent : theme.fgMuted
                            size: 16
                        }

                        MouseArea {
                            id: profIconMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                host.controlFocusIndex = 6;
                                host.powerProfileFocusCol = profIconSeg.index;
                                PowerProfiles.profile = profIconSeg.modelData.value;
                            }
                        }

                        // Tooltip (entry `tooltip`): 500 ms for the pointer, at once for the keys.
                        property bool tipShown: false
                        readonly property bool wantTip: (profIconMouse.containsMouse || kbdFocused) && modelData.label !== ""
                        onWantTipChanged: {
                            profTipWait.stop();
                            if (!wantTip) tipShown = false;
                            else if (!profIconMouse.containsMouse) tipShown = true;
                            else profTipWait.start();
                        }
                        Timer {
                            id: profTipWait
                            interval: 500
                            onTriggered: profIconSeg.tipShown = profIconSeg.wantTip
                        }
                        UiTooltip {
                            theme: tab.theme
                            shown: profIconSeg.tipShown && profIconSeg.wantTip
                            label: profIconSeg.modelData.label
                            prefer: "above"
                            anchorX: 0
                            anchorY: 0
                            anchorW: profIconSeg.width
                            anchorH: profIconSeg.height
                        }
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
        rows: tab.hintRows
    }

    }
}
