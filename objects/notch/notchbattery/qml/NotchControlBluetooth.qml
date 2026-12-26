// Rich Bluetooth Control Center sub-view for the notch:
//   - Adapter controls: Power toggle, Discoverable toggle, and Scan toggle.
//   - Device list: a click connects, the chevron (or Enter) opens the device's
//     detail page: Connect/Disconnect, Forget, Trusted and Blocked.
import QtQuick
import Quickshell.Bluetooth
import "../../../uikit/qml"
import "../../../uikit/qml/ui"

Item {
    id: view

    required property var theme
    property var btAdapter: null
    property var sortedDevices: []

    // The device whose detail page is open ("" = the list).
    property string detailAddress: ""
    // The switch row of the page the keys are on: 0 Trusted, 1 Blocked, -1 none.
    property int detailRow: -1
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

    readonly property var detailDevice: {
        if (detailAddress === "") return null;
        const i = NotchFormat.indexByKey(sortedDevices, "address", detailAddress);
        return i >= 0 ? sortedDevices[i] : null;
    }
    // Info rows of the page (Address, Wake, Battery when known) plus the two switches.
    readonly property int detailRows: detailDevice && detailDevice.batteryAvailable ? 5 : 4

    // Dynamic body height so empty/short device lists hug their content.
    readonly property real preferredBodyHeight: {
        if (detailDevice) return 26 + 8 + 50 + 8 + detailRows * 30 + 8 + 8 + 30;
        if (sortedDevices.length === 0) return 72 + 8 + 26 + 8 + 64;
        return Math.min(380, 72 + 8 + 26 + 8 + sortedDevices.length * 34 - 4 + 12);
    }

    function deviceName(d) { return d.name || d.deviceName || d.address; }
    function stateText(d) {
        const batt = d.batteryAvailable ? " · " + Math.round(d.battery * 100) + "%" : "";
        if (d.blocked) return "Blocked";
        if (d.pairing) return "Pairing...";
        if (d.state === BluetoothDeviceState.Connecting) return "Connecting...";
        if (d.connected) return "Connected" + batt;
        if (d.paired) return "Paired" + batt;
        return "Pair";
    }
    function actionText(d) {
        return d.connected ? "Disconnect" : d.pairing ? "Cancel" : d.paired ? "Connect" : "Pair";
    }
    function toggleConnection(d) {
        if (d.connected) d.disconnect();
        else if (d.pairing) d.cancelPair();
        else if (d.paired) d.connect();
        else d.pair();
    }
    function openDetail(address) {
        forgetArm.disarm();
        detailRow = -1;
        detailAddress = address;
    }
    function closeDetail() {
        forgetArm.disarm();
        detailAddress = "";
        detailRow = -1;
    }
    // Forget is irreversible (the pairing is lost): arm, then confirm.
    function forget(d, byPointer) {
        if (!forgetArm.press(d.address, "forget", byPointer)) return;
        closeDetail();
        d.forget();
    }

    // A device that vanishes takes its page with it.
    onDetailDeviceChanged: if (detailAddress !== "" && !detailDevice) closeDetail()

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

    // Shortcut rows for the adapter state, the focused device and its page.
    readonly property var hintRows: {
        const on = btAdapter !== null && btAdapter.enabled;
        const page = detailDevice;
        if (page) {
            const first = [{ key: "C", label: actionText(page) }];
            if (page.paired || page.bonded) first.push({ key: "F", label: forgetArm.isArmed(page.address, "forget") ? "Confirm forget" : "Forget" });
            return [[{ key: "↑↓", label: "Move" }, { key: "␣/↵", label: "Toggle" }],
                    first.concat([{ key: "Esc", label: forgetArm.armed ? "Cancel" : "Back" }])];
        }
        if (!on) return [[{ key: "P", label: "Power" }, { key: "Esc", label: "Back" }]];
        const dev = selectedDevice;
        const rows = [];
        if (dev) rows.push([{ key: "↑↓", label: "Move" }, { key: "␣", label: actionText(dev) }, { key: "↵", label: "Details" }]);
        rows.push([{ key: "P", label: "Power" }, { key: "V", label: "Visible" },
                   { key: "R", label: "Scan" }, { key: "Esc", label: "Back" }]);
        return rows;
    }

    function resetState() {
        closeDetail();
        selectedIndex = -1;
        keyNav = false;
        selectedAddress = "";
    }

    function handleKeyPressed(event) {
        const k = event.key;
        // One-shot keys act once; only focus movement repeats.
        if (event.isAutoRepeat && !NotchFormat.isNavKey(k)) return true;
        if (k !== Qt.Key_F) forgetArm.disarm();
        const page = detailDevice;
        if (page) {
            if (k === Qt.Key_Down || k === Qt.Key_Up) {
                detailRow = detailRow < 0 ? (k === Qt.Key_Down ? 0 : 1) : 1 - detailRow;
                return true;
            }
            if ((k === Qt.Key_Space || k === Qt.Key_Return || k === Qt.Key_Enter) && detailRow >= 0) {
                if (detailRow === 0) page.trusted = !page.trusted;
                else page.blocked = !page.blocked;
                return true;
            }
            if (k === Qt.Key_C) { toggleConnection(page); return true; }
            if (k === Qt.Key_F && (page.paired || page.bonded)) { forget(page, false); return true; }
            return false;
        }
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
            if (k === Qt.Key_Space) { toggleConnection(dev); return true; }
            if (k === Qt.Key_Return || k === Qt.Key_Enter) { openDetail(dev.address); return true; }
        }
        return false;
    }

    function handleEscape() {
        if (forgetArm.armed) {
            forgetArm.disarm();
            return true;
        }
        if (detailAddress !== "") {
            closeDetail();
            return true;
        }
        return false;
    }

    UiDetailPage {
        visible: view.detailDevice !== null
        width: parent.width
        theme: view.theme
        readonly property var d: view.detailDevice
        title: d ? view.deviceName(d) + " · Details" : ""
        summaryTag: d ? view.stateText(d).split(" · ")[0].toUpperCase() : "" // audit-ok: the detail page tag is uppercase (entry detail-page)
        summaryLine: d ? d.address + (d.batteryAvailable ? " · Battery " + Math.round(d.battery * 100) + "%" : "") : ""
        primaryText: d ? view.actionText(d) : ""
        dangerText: d && (d.paired || d.bonded) ? (dangerArmed ? "Forget? Confirm" : "Forget") : ""
        dangerArmed: d ? forgetArm.isArmed(d.address, "forget") : false
        onPrimaryClicked: view.toggleConnection(d)
        onDangerClicked: view.forget(d, true)
        onDangerLeft: if (d) forgetArm.pointerLeft(d.address)

        UiListRow {
            theme: view.theme
            icon: "tag"
            title: "Address"
            clickable: false
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: view.detailDevice ? view.detailDevice.address : ""
                color: view.theme.fgMuted
                font.family: view.theme.uiFontFamily
                font.pixelSize: 10
            }
        }
        UiListRow {
            theme: view.theme
            icon: "alarm"
            title: "Wake allowed"
            clickable: false
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: view.detailDevice && view.detailDevice.wakeAllowed ? "Yes" : "No"
                color: view.theme.fgMuted
                font.family: view.theme.uiFontFamily
                font.pixelSize: 10
            }
        }
        UiListRow {
            visible: !!(view.detailDevice && view.detailDevice.batteryAvailable)
            theme: view.theme
            icon: "battery_full"
            title: "Battery"
            clickable: false
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: view.detailDevice ? Math.round(view.detailDevice.battery * 100) + "%" : ""
                color: view.theme.fgMuted
                font.family: view.theme.uiFontFamily
                font.pixelSize: 10
            }
        }
        UiListRow {
            property bool hovered: false
            theme: view.theme
            icon: "verified_user"
            title: "Trusted"
            current: hovered
            keyboardFocused: view.detailRow === 0
            onPointerMoved: { hovered = true; view.detailRow = -1; }
            onPointerLeft: hovered = false
            onClicked: if (view.detailDevice) view.detailDevice.trusted = !view.detailDevice.trusted
            UiSwitch { theme: view.theme; checked: !!(view.detailDevice && view.detailDevice.trusted) }
        }
        UiListRow {
            property bool hovered: false
            theme: view.theme
            icon: "block"
            title: "Blocked"
            current: hovered
            keyboardFocused: view.detailRow === 1
            onPointerMoved: { hovered = true; view.detailRow = -1; }
            onPointerLeft: hovered = false
            onClicked: if (view.detailDevice) view.detailDevice.blocked = !view.detailDevice.blocked
            UiSwitch { theme: view.theme; checked: !!(view.detailDevice && view.detailDevice.blocked) }
        }
    }

    Column {
        visible: view.detailDevice === null
        anchors.fill: parent
        spacing: 8

        // Adapter switches: power and visibility
        Rectangle {
            width: parent.width
            height: 72
            radius: 6
            color: view.theme.sectionFill
            readonly property bool uiSection: true

            Column {
                anchors.fill: parent
                anchors.margins: 6

                UiListRow {
                    property bool hovered: false
                    theme: view.theme
                    currentFill: view.theme.sectionCurrent
                    icon: "bluetooth"
                    title: "Bluetooth"
                    active: view.btAdapter !== null && view.btAdapter.enabled
                    enabled: view.btAdapter !== null
                    current: hovered
                    onPointerMoved: hovered = true
                    onPointerLeft: hovered = false
                    onClicked: if (view.btAdapter) view.btAdapter.enabled = !view.btAdapter.enabled
                    UiSwitch { theme: view.theme; checked: !!(view.btAdapter && view.btAdapter.enabled) }
                }
                UiListRow {
                    property bool hovered: false
                    id: visibleRow
                    readonly property bool shown: !!(view.btAdapter && view.btAdapter.enabled && view.btAdapter.discoverable)
                    theme: view.theme
                    currentFill: view.theme.sectionCurrent
                    icon: "sensors"
                    title: "Visible to other devices"
                    active: shown
                    enabled: view.btAdapter !== null && view.btAdapter.enabled
                    current: hovered
                    onPointerMoved: hovered = true
                    onPointerLeft: hovered = false
                    onClicked: {
                        if (view.btAdapter) {
                            const next = !view.btAdapter.discoverable;
                            view.btAdapter.discoverable = next;
                            if (next) view.btAdapter.pairable = true;
                        }
                    }
                    UiSwitch { theme: view.theme; checked: visibleRow.shown }
                }
            }
        }

        // Devices header with Scan
        Item {
            width: parent.width
            height: 26

            UiSectionLabel {
                anchors.left: parent.left
                anchors.leftMargin: 6
                anchors.verticalCenter: parent.verticalCenter
                theme: view.theme
                text: "Devices"
            }

            UiButton {
                theme: view.theme
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                icon: "refresh"
                // Not `busy`: a second click stops the scan.
                text: (view.btAdapter && view.btAdapter.discovering) ? "Scanning" : "Scan"
                enabled: view.btAdapter !== null && view.btAdapter.enabled
                onClicked: {
                    if (view.btAdapter && view.btAdapter.enabled) {
                        view.btAdapter.discovering = !view.btAdapter.discovering;
                    }
                }
            }
        }

        // Scrollable device list
        Rectangle {
            width: parent.width
            height: parent.height - 114
            radius: 6
            color: theme.sectionFill
            readonly property bool uiSection: true

            ListView {
                id: btListView
                anchors.fill: parent
                anchors.margins: 6
                model: view.sortedDevices
                clip: true
                spacing: 4
                boundsBehavior: Flickable.StopAtBounds

                delegate: UiListRow {
                    id: btRow
                    required property var modelData
                    required property int index
                    property bool hovered: false
                    width: ListView.view.width
                    theme: view.theme
                    currentFill: view.theme.sectionCurrent
                    icon: "bluetooth"
                    title: view.deviceName(modelData)
                    active: modelData.connected
                    drillable: true
                    current: hovered
                    keyboardFocused: view.keyNav && view.selectedIndex === index
                    onPointerMoved: hovered = true
                    onPointerLeft: hovered = false
                    onClicked: view.toggleConnection(modelData)
                    onDrilldown: { view.selectIndex(index); view.openDetail(modelData.address); }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: view.stateText(btRow.modelData)
                        color: btRow.modelData.blocked ? view.theme.danger : view.theme.fgMuted
                        font.family: view.theme.uiFontFamily
                        font.pixelSize: 10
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
