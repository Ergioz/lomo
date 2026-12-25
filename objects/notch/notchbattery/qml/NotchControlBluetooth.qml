// Rich Bluetooth Control Center sub-view for the notch:
//   - Adapter controls: Power toggle, Discoverable toggle, and Scan toggle.
//   - Device list with expandable per-device action drawers: Connect/Disconnect,
//     Pair/Cancel Pair, Trust/Untrust, Block/Unblock, Wake Allowed, and Forget.
import QtQuick
import Quickshell.Bluetooth
import "../../../uikit/qml"
import "../../../uikit/qml/ui"

Item {
    id: view

    required property var theme
    property var btAdapter: null
    property var sortedDevices: []

    property string expandedAddress: ""
    // :focus-visible rule (entry `interaction-states`): no keyboard focus bar on open.
    property int selectedIndex: -1
    property bool keyNav: false
    property point lastPointerPos: Qt.point(-1, -1)
    // Focus follows the device, not the row number: the list re-sorts while scanning.
    property string selectedAddress: ""

    function clearKeyNav() {
        if (keyNav || selectedIndex >= 0) {
            keyNav = false;
            selectedIndex = -1;
            selectedAddress = "";
        }
    }

    function notePointerMove(x, y) {
        if (lastPointerPos.x < 0) {
            lastPointerPos = Qt.point(x, y);
            return;
        }
        if (Math.abs(x - lastPointerPos.x) > 2 || Math.abs(y - lastPointerPos.y) > 2) {
            lastPointerPos = Qt.point(x, y);
            clearKeyNav();
        }
    }

    HoverHandler {
        onPointChanged: view.notePointerMove(point.position.x, point.position.y)
    }
    // Address of the paired device whose Forget is armed (second press confirms).
    NotchArm { id: forgetArm }

    readonly property var selectedDevice: {
        const list = sortedDevices;
        return (selectedIndex >= 0 && selectedIndex < list.length) ? list[selectedIndex] : null;
    }

    // Dynamic body height so empty/short device lists hug their content.
    readonly property real preferredBodyHeight: {
        if (sortedDevices.length === 0) return 26 + 8 + 64;
        const hasExpanded = expandedAddress !== "";
        const rowsH = sortedDevices.length * 34 + (hasExpanded ? 60 : 0) + 12;
        return Math.min(300, 26 + 8 + rowsH);
    }

    onSortedDevicesChanged: {
        if (selectedAddress === "") return;
        const i = NotchFormat.indexByKey(sortedDevices, "address", selectedAddress);
        if (i >= 0) {
            if (selectedIndex !== i) selectedIndex = i;
            return;
        }
        selectedAddress = "";
        selectedIndex = Math.min(selectedIndex, Math.max(0, sortedDevices.length - 1));
    }

    function selectIndex(i) {
        selectedIndex = i;
        selectedAddress = (i >= 0 && i < sortedDevices.length) ? sortedDevices[i].address : "";
    }

    // Scanning starts when the adapter is switched on while this view is open.
    Connections {
        target: view.btAdapter
        function onEnabledChanged() {
            if (view.btAdapter && view.btAdapter.enabled) view.btAdapter.discovering = true;
        }
    }

    // Shortcut rows for the adapter state, the focused device and its drawer.
    readonly property var hintRows: {
        const on = btAdapter !== null && btAdapter.enabled;
        if (!on) return [[{ key: "P", label: "Power" }, { key: "Esc", label: "Back" }]];
        const dev = selectedDevice;
        if (dev && expandedAddress === dev.address) {
            const second = [{ key: "T", label: dev.trusted ? "Untrust" : "Trust" },
                            { key: "B", label: dev.blocked ? "Unblock" : "Block" }];
            if (dev.paired || dev.bonded) {
                second.push({ key: "F", label: forgetArm.isArmed(dev.address, "forget") ? "Confirm forget" : "Forget" });
            }
            second.push({ key: "Esc", label: forgetArm.armed ? "Cancel" : "Back" });
            return [
                [{ key: "↑↓", label: "Move" }, { key: "␣", label: dev.connected ? "Disconnect" : (dev.paired ? "Connect" : "Pair") },
                 { key: "↵", label: "Close" }],
                second
            ];
        }
        const rows = [];
        if (dev) {
            rows.push([{ key: "↑↓", label: "Move" },
                       { key: "␣", label: dev.connected ? "Disconnect" : (dev.pairing ? "Cancel" : (dev.paired ? "Connect" : "Pair")) },
                       { key: "↵", label: "Actions" }]);
        }
        rows.push([{ key: "P", label: "Power" }, { key: "V", label: "Visible" },
                   { key: "R", label: "Scan" }, { key: "Esc", label: "Back" }]);
        return rows;
    }

    function resetState() {
        expandedAddress = "";
        selectedIndex = -1;
        keyNav = false;
        selectedAddress = "";
        forgetArm.disarm();
    }

    function handleKeyPressed(event) {
        const k = event.key;
        // One-shot keys act once; only focus movement repeats.
        if (event.isAutoRepeat && !NotchFormat.isNavKey(k)) return true;
        if (k !== Qt.Key_F) forgetArm.disarm();
        if (k === Qt.Key_P && btAdapter) {
            btAdapter.enabled = !btAdapter.enabled;
            return true;
        }
        if (k === Qt.Key_V && btAdapter && btAdapter.enabled) {
            const next = !btAdapter.discoverable;
            btAdapter.discoverable = next;
            if (next) btAdapter.pairable = true;
            return true;
        }
        if (k === Qt.Key_R && btAdapter && btAdapter.enabled) {
            btAdapter.discovering = !btAdapter.discovering;
            return true;
        }
        const count = sortedDevices.length;
        if (count > 0 && (k === Qt.Key_Down || k === Qt.Key_Up)) {
            keyNav = true;
            if (selectedIndex < 0) selectIndex(k === Qt.Key_Down ? 0 : (count - 1));
            else selectIndex(k === Qt.Key_Down ? (selectedIndex + 1) % count : (selectedIndex - 1 + count) % count);
            btListView.positionViewAtIndex(selectedIndex, ListView.Contain);
            return true;
        }
        if (count > 0 && selectedIndex >= 0 && selectedIndex < count) {
            const dev = sortedDevices[selectedIndex];
            if (k === Qt.Key_Space) {
                if (dev.connected) dev.disconnect();
                else if (dev.pairing) dev.cancelPair();
                else if (dev.paired) dev.connect();
                else dev.pair();
                return true;
            }
            if (k === Qt.Key_Return || k === Qt.Key_Enter || k === Qt.Key_S) {
                expandedAddress = (expandedAddress === dev.address) ? "" : dev.address;
                return true;
            }
            if (expandedAddress === dev.address) {
                if (k === Qt.Key_T) { dev.trusted = !dev.trusted; return true; }
                if (k === Qt.Key_B) { dev.blocked = !dev.blocked; return true; }
                if (k === Qt.Key_F && (dev.paired || dev.bonded)) {
                    // Forget is irreversible (the pairing is lost): arm, then confirm.
                    if (!forgetArm.press(dev.address, "forget", false)) return true;
                    dev.forget();
                    expandedAddress = "";
                    return true;
                }
            }
        }
        return false;
    }

    function handleEscape() {
        if (forgetArm.armed) {
            forgetArm.disarm();
            return true;
        }
        if (expandedAddress !== "") {
            expandedAddress = "";
            return true;
        }
        return false;
    }

    Column {
        anchors.fill: parent
        spacing: 8

        // Top action bar: Power + Discoverable + Scan
        Item {
            width: parent.width
            height: 26

            Row {
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                spacing: 6

                NotchPill {

                    theme: view.theme
                    icon: "bluetooth"
                    label: (view.btAdapter && view.btAdapter.enabled) ? "On" : "Off"
                    active: view.btAdapter !== null && view.btAdapter.enabled
                    enabledBtn: view.btAdapter !== null
                    onClicked: {
                        if (view.btAdapter) view.btAdapter.enabled = !view.btAdapter.enabled;
                    }
                }

                NotchPill {

                    theme: view.theme
                    icon: "broadcast"
                    label: (view.btAdapter && view.btAdapter.discoverable) ? "Visible" : "Hidden"
                    active: view.btAdapter !== null && view.btAdapter.enabled && view.btAdapter.discoverable
                    enabledBtn: view.btAdapter !== null && view.btAdapter.enabled
                    onClicked: {
                        if (view.btAdapter) {
                            const next = !view.btAdapter.discoverable;
                            view.btAdapter.discoverable = next;
                            if (next) view.btAdapter.pairable = true;
                        }
                    }
                }
            }

            NotchPill {

                theme: view.theme
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                icon: "refresh"
                label: (view.btAdapter && view.btAdapter.discovering) ? "Scanning" : "Scan"
                active: view.btAdapter !== null && view.btAdapter.discovering
                enabledBtn: view.btAdapter !== null && view.btAdapter.enabled
                onClicked: {
                    if (view.btAdapter && view.btAdapter.enabled) {
                        view.btAdapter.discovering = !view.btAdapter.discovering;
                    }
                }
            }
        }

        // Scrollable device list with expandable action drawers
        Rectangle {
            width: parent.width
            height: parent.height - 34
            radius: 12
            color: theme.cardFill

            ListView {
                id: btListView
                anchors.fill: parent
                anchors.margins: 6
                model: view.sortedDevices
                clip: true
                spacing: 4
                boundsBehavior: Flickable.StopAtBounds

                delegate: Rectangle {
                    id: btRow
                    required property var modelData
                    required property int index
                    readonly property bool expanded: view.expandedAddress === modelData.address
                    readonly property bool kbdFocused: view.keyNav && view.selectedIndex === index
                    width: ListView.view.width
                    height: expanded ? 90 : 30
                    radius: 6
                    color: modelData.connected ? theme.softAccent
                        : (expanded || kbdFocused || btRowMouse.containsMouse) ? theme.softHover
                        : theme.softClear
                    Rectangle {
                        visible: btRow.kbdFocused
                        x: 0
                        anchors.verticalCenter: parent.verticalCenter
                        width: 2
                        height: btRow.expanded ? Math.max(12, parent.height - 24) : 14
                        radius: 1
                        color: theme.accent
                    }

                    Behavior on height { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
                    Behavior on color { ColorAnimation { duration: 130 } }

                    // The pointer leaving the row cancels an armed Forget.
                    HoverHandler {
                        onHoveredChanged: {
                            if (!hovered) forgetArm.pointerLeft(btRow.modelData.address);
                        }
                    }

                    // Primary row
                    Item {
                        width: parent.width
                        height: 30

                        MouseArea {
                            id: btRowMouse
                            anchors.left: parent.left
                            anchors.top: parent.top
                            anchors.bottom: parent.bottom
                            anchors.right: btExpandBtn.left
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                const dev = btRow.modelData;
                                if (dev.connected) dev.disconnect();
                                else if (dev.pairing) dev.cancelPair();
                                else if (dev.paired) dev.connect();
                                else dev.pair();
                            }
                        }

                        Row {
                            anchors.left: parent.left
                            anchors.leftMargin: 8
                            anchors.right: btExpandBtn.left
                            anchors.rightMargin: 4
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 8

                            UiIcon {
                                anchors.verticalCenter: parent.verticalCenter
                                theme: view.theme
                                name: btRow.modelData.connected ? "check" : "bluetooth"
                                color: btRow.modelData.blocked ? theme.danger
                                    : btRow.modelData.connected ? theme.accent
                                    : theme.fgMuted
                                size: 16
                            }

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                width: Math.max(0, parent.width - 16 - 8 - btMeta.implicitWidth - 8)
                                text: btRow.modelData.name || btRow.modelData.deviceName || btRow.modelData.address
                                color: theme.fg
                                font.family: theme.uiFontFamily
                                font.pixelSize: NotchMetrics.fontBody
                                font.weight: btRow.modelData.connected ? Font.DemiBold : Font.Medium
                                elide: Text.ElideRight
                            }

                            Text {
                                id: btMeta
                                anchors.verticalCenter: parent.verticalCenter
                                text: {
                                    const d = btRow.modelData;
                                    const batt = d.batteryAvailable
                                        ? " · " + Math.round(d.battery * 100) + "%" : "";
                                    if (d.blocked) return "Blocked";
                                    if (d.pairing) return "Pairing...";
                                    if (d.state === BluetoothDeviceState.Connecting) return "Connecting...";
                                    if (d.connected) return "Connected" + batt;
                                    if (d.paired) return "Paired" + batt;
                                    return "Pair";
                                }
                                color: btRow.modelData.blocked ? theme.danger
                                    : btRow.modelData.connected ? theme.accent
                                    : theme.fgMuted
                                font.family: theme.uiFontFamily
                                font.pixelSize: NotchMetrics.fontCaption
                                font.weight: Font.Medium
                            }
                        }

                        // Expand settings button
                        Item {
                            id: btExpandBtn
                            anchors.right: parent.right
                            anchors.rightMargin: 4
                            anchors.verticalCenter: parent.verticalCenter
                            width: 26
                            height: 26

                            Rectangle {
                                anchors.centerIn: parent
                                width: 22
                                height: 22
                                radius: 6
                                color: btExpandMouse.containsMouse ? theme.softHover : theme.softClear

                                UiIcon {
                                    anchors.centerIn: parent
                                    theme: view.theme
                                    name: "chevron_right"
                                    color: btRow.expanded ? theme.accent
                                        : (btRow.kbdFocused || btRowMouse.containsMouse || btExpandMouse.containsMouse) ? theme.fg
                                        : theme.fgMuted
                                    opacity: (btRow.expanded || btRow.kbdFocused || btRowMouse.containsMouse || btExpandMouse.containsMouse) ? 1.0 : 0.55
                                    size: 16
                                    rotation: btRow.expanded ? 90 : 0

                                    Behavior on opacity { NumberAnimation { duration: 130 } }
                                    Behavior on rotation { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
                                }
                            }

                            MouseArea {
                                id: btExpandMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    view.selectIndex(btRow.index);
                                    forgetArm.disarm();
                                    view.expandedAddress = btRow.expanded ? "" : btRow.modelData.address;
                                }
                            }

                            // Tooltip (entry `tooltip`): 500 ms delay on pointer hover.
                            property bool tipShown: false
                            readonly property bool wantTip: btExpandMouse.containsMouse
                            onWantTipChanged: {
                                expandTipWait.stop();
                                if (!wantTip) tipShown = false;
                                else expandTipWait.start();
                            }
                            Timer {
                                id: expandTipWait
                                interval: 500
                                onTriggered: btExpandBtn.tipShown = btExpandBtn.wantTip
                            }
                            UiTooltip {
                                theme: view.theme
                                shown: btExpandBtn.tipShown && btExpandBtn.wantTip
                                label: btRow.expanded ? "Hide actions" : "Actions"
                                keys: "↵"
                                anchorX: 0
                                anchorY: 0
                                anchorW: btExpandBtn.width
                                anchorH: btExpandBtn.height
                            }
                        }
                    }

                    // Expanded device controls
                    Column {
                        visible: btRow.expanded
                        clip: true
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.top: parent.top
                        anchors.topMargin: 30
                        anchors.bottom: parent.bottom
                        anchors.leftMargin: 8
                        anchors.rightMargin: 8
                        spacing: 6

                        Text {
                            width: parent.width
                            text: {
                                const d = btRow.modelData;
                                const parts = [d.address];
                                if (d.trusted) parts.push("Trusted");
                                if (d.wakeAllowed) parts.push("Wake");
                                if (d.batteryAvailable) parts.push("Battery " + Math.round(d.battery * 100) + "%");
                                return parts.join(" · ");
                            }
                            color: theme.fgMuted
                            font.family: theme.uiFontFamily
                            font.pixelSize: NotchMetrics.fontMicro
                            elide: Text.ElideRight
                        }

                        Row {
                            spacing: 6

                            NotchPill {

                                theme: view.theme
                                label: {
                                    const d = btRow.modelData;
                                    if (d.connected) return "Disconnect";
                                    if (d.pairing) return "Cancel";
                                    if (d.paired) return "Connect";
                                    return "Pair";
                                }
                                active: !btRow.modelData.connected
                                onClicked: {
                                    const d = btRow.modelData;
                                    if (d.connected) d.disconnect();
                                    else if (d.pairing) d.cancelPair();
                                    else if (d.paired) d.connect();
                                    else d.pair();
                                }
                            }

                            NotchPill {

                                theme: view.theme
                                label: btRow.modelData.trusted ? "Trusted" : "Trust"
                                active: btRow.modelData.trusted
                                onClicked: btRow.modelData.trusted = !btRow.modelData.trusted
                            }

                            NotchPill {

                                theme: view.theme
                                label: btRow.modelData.blocked ? "Unblock" : "Block"
                                danger: btRow.modelData.blocked
                                onClicked: btRow.modelData.blocked = !btRow.modelData.blocked
                            }

                            NotchPill {

                                theme: view.theme
                                visible: btRow.modelData.paired || btRow.modelData.bonded
                                icon: "trash"
                                label: forgetArm.isArmed(btRow.modelData.address, "forget") ? "Forget?" : "Forget"
                                danger: true
                                focused: forgetArm.isArmed(btRow.modelData.address, "forget")
                                // Irreversible: first click arms, second confirms.
                                onClicked: {
                                    if (!forgetArm.press(btRow.modelData.address, "forget", true)) return;
                                    btRow.modelData.forget();
                                    view.expandedAddress = "";
                                }
                            }
                        }
                    }
                }

                Text {
                    anchors.centerIn: parent
                    visible: view.sortedDevices.length === 0
                    text: view.btAdapter && view.btAdapter.enabled
                        ? "No devices found · Press R to scan" : "Bluetooth is turned off"
                    color: theme.fgMuted
                    font.family: theme.uiFontFamily
                    font.pixelSize: NotchMetrics.fontBody
                }
            }

            UiScrollbar {
                theme: view.theme
                target: btListView
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                anchors.topMargin: 6
                anchors.bottomMargin: 6
            }
        }
    }
}
