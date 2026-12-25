// Chamfer Hex Greeter: standalone Quickshell entrypoint (`quickshell -p objects/greeter.qml`)
// for `greetd`, using Quickshell's native `Greetd` service inside a minimal
// Niri greeter compositor (`greeter-niri.kdl`) that launches `niri-session`
// upon authentication. Shares the exact Chamfer Hex visual language,
// `WlrLayer.Background` wallpaper backdrop, and Active Theme (`current.json`)
// with `lomo-shell` and its Lockscreen.
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Greetd
import "uikit/qml"

ShellRoot {
    id: root

    readonly property string cacheHome: Quickshell.env("XDG_CACHE_HOME")
        || ((Quickshell.env("HOME") || "") + "/.cache")
    readonly property string themePath: Quickshell.env("LOMO_THEME_FILE")
        || (cacheHome + "/theme/current.json")
    readonly property string defaultUser: Quickshell.env("LOMO_GREETER_USER") || ""
    readonly property var sessionCommand: {
        const raw = Quickshell.env("LOMO_GREETER_CMD");
        if (raw && raw.trim().length > 0) {
            return raw.trim().split(/\s+/);
        }
        return ["niri-session"];
    }
    readonly property string sessionLabel: sessionCommand.join(" ").toUpperCase()

    property string clockText: Qt.formatDateTime(new Date(), "HH:mm")
    property string dateText: Qt.formatDateTime(new Date(), "ddd dd MMM").toUpperCase()

    // Shared auth state across all outputs
    property string usernameText: defaultUser
    property string passwordText: ""
    property var pendingPassword: null
    property bool authenticating: false
    property bool echoResponse: false
    property string promptText: "ENTER PASSWORD"
    property string statusMessage: ""
    property string errorMessage: ""
    property int errorSeq: 0

    // Two-click confirmation state for Reboot / Poweroff
    property string pendingPowerAction: ""

    function withAlpha(hex, alpha) {
        let c = Qt.color(hex);
        return Qt.rgba(c.r, c.g, c.b, alpha);
    }

    function submitLogin() {
        if (authenticating) return;
        const user = usernameText.trim();
        if (user.length === 0) {
            errorMessage = "USERNAME REQUIRED";
            errorSeq += 1;
            return;
        }
        if (!Greetd.available) {
            errorMessage = "GREETD SOCKET UNAVAILABLE (PREVIEW MODE)";
            errorSeq += 1;
            return;
        }

        errorMessage = "";
        statusMessage = "";
        authenticating = true;

        if (Greetd.state === GreetdState.Authenticating) {
            const pw = passwordText;
            passwordText = "";
            Greetd.respond(pw);
            return;
        }

        if (Greetd.state === GreetdState.ReadyToLaunch) {
            Greetd.launch(root.sessionCommand);
            return;
        }

        pendingPassword = passwordText;
        passwordText = "";
        Greetd.createSession(user);
    }

    function cancelOrClear() {
        if (!Greetd.available) {
            Qt.quit();
            return;
        }
        if (Greetd.state === GreetdState.Authenticating) {
            Greetd.cancelSession();
        }
        authenticating = false;
        pendingPassword = null;
        passwordText = "";
        echoResponse = false;
        promptText = "ENTER PASSWORD";
        errorMessage = "";
        statusMessage = "";
    }

    function runPowerAction(action) {
        if (pendingPowerAction !== action) {
            pendingPowerAction = action;
            confirmResetTimer.restart();
            return;
        }
        confirmResetTimer.stop();
        pendingPowerAction = "";
        if (action === "reboot") {
            Quickshell.execDetached(["systemctl", "reboot"]);
        } else if (action === "poweroff") {
            Quickshell.execDetached(["systemctl", "poweroff"]);
        }
    }

    Timer {
        id: confirmResetTimer
        interval: 3000
        onTriggered: root.pendingPowerAction = ""
    }

    Timer {
        interval: 1000
        running: true
        repeat: true
        onTriggered: {
            root.clockText = Qt.formatDateTime(new Date(), "HH:mm");
            root.dateText = Qt.formatDateTime(new Date(), "ddd dd MMM").toUpperCase();
        }
    }

    // --- Active Theme, live-watched (with Chamfer Hex fallback defaults) ---
    FileView {
        id: themeFile
        path: root.themePath
        watchChanges: true
        onFileChanged: reload()
        adapter: JsonAdapter {
            id: theme
            property string name: ""
            property string paletteId: ""
            property string scheme: ""
            property string mode: "dark"
            property string wallpaper: ""
            property string wallpaperPath: ""
            property string bg: "#0f1115"
            property string surface: "#161920"
            property string surfaceHigh: "#1e232d"
            property string fg: "#e6edf3"
            property string fgMuted: "#9aa4b2"
            property string accent: "#7aa2f7"
            property string accentFg: "#0f1115"
            property string secondary: "#bb9af7"
            property string secondaryFg: "#0f1115"
            property string border: "#2d3545"
            property string borderMuted: "#1f2532"
            property string error: "#f7768e"
            property string errorFg: "#0f1115"
            property var ansi: []
        }
    }

    // --- Native Greetd Protocol Handling ---
    Connections {
        target: Greetd

        function onAuthMessage(message, error, responseRequired, echoResponse) {
            if (error) {
                root.authenticating = false;
                root.pendingPassword = null;
                root.errorMessage = message ? message.trim().toUpperCase() : "AUTHENTICATION ERROR";
                root.errorSeq += 1;
                return;
            }
            if (responseRequired) {
                if (root.pendingPassword !== null) {
                    const pw = root.pendingPassword;
                    root.pendingPassword = null;
                    Greetd.respond(pw);
                } else {
                    root.authenticating = false;
                    root.promptText = message ? message.trim().toUpperCase() : "ENTER PASSWORD";
                    root.echoResponse = echoResponse;
                }
            } else if (message) {
                root.statusMessage = message.trim().toUpperCase();
            }
        }

        function onReadyToLaunch() {
            root.statusMessage = "STARTING " + root.sessionLabel + "...";
            Greetd.launch(root.sessionCommand);
        }

        function onLaunched() {
            root.statusMessage = "LAUNCHING SESSION...";
            Qt.quit();
        }

        function onAuthFailure(message) {
            root.authenticating = false;
            root.pendingPassword = null;
            root.passwordText = "";
            root.echoResponse = false;
            root.promptText = "ENTER PASSWORD";
            root.errorMessage = message ? message.trim().toUpperCase() : "AUTHENTICATION FAILED";
            root.errorSeq += 1;
        }

        function onError(err) {
            root.authenticating = false;
            root.pendingPassword = null;
            root.passwordText = "";
            root.echoResponse = false;
            root.promptText = "ENTER PASSWORD";
            root.errorMessage = err ? ("GREETD: " + err.trim().toUpperCase()) : "GREETD ERROR";
            root.errorSeq += 1;
        }
    }

    // --- Wallpaper Backdrop (WlrLayer.Background) on every connected output ---
    Variants {
        model: Quickshell.screens

        PanelWindow {
            required property var modelData
            screen: modelData
            anchors {
                top: true
                bottom: true
                left: true
                right: true
            }
            exclusiveZone: -1
            color: theme.bg
            WlrLayershell.layer: WlrLayer.Background
            WlrLayershell.namespace: "lomo-shell-greeter-wallpaper"

            Image {
                anchors.fill: parent
                source: theme.wallpaperPath
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                visible: theme.wallpaperPath !== ""
            }

            Rectangle {
                anchors.fill: parent
                color: root.withAlpha(theme.bg, 0.36)
            }
        }
    }

    // --- Interactive Chamfer Hex Greeter Surface on every connected output ---
    Variants {
        model: Quickshell.screens

        PanelWindow {
            id: greeterWindow
            required property var modelData
            screen: modelData
            anchors {
                top: true
                bottom: true
                left: true
                right: true
            }
            exclusiveZone: -1
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "lomo-shell-greeter"
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
            color: "transparent"

            // Native ext-background-effect-v1 frosted blur clipped to both
            // Chamfer Hex surfaces.
            BackgroundEffect.blurRegion: Region {
                regions: [
                    ChamferBlurRegion { target: clockCard; chamfer: 14 },
                    ChamferBlurRegion { target: authCard; chamfer: 14 }
                ]
            }

            MouseArea {
                anchors.fill: parent
                onClicked: passwordInput.forceActiveFocus()
            }

            // Clock card positioned above the auth card; both are direct
            // children of the window content item so ChamferBlurRegion's
            // target.x/y map directly to surface coordinates.
            ChamferHex {
                id: clockCard
                width: 400
                height: clockCol.implicitHeight + 36
                x: Math.round((greeterWindow.width - width) / 2)
                y: Math.round((greeterWindow.height - (height + 12 + authCard.height)) / 2)
                chamfer: 14
                fillColor: root.withAlpha(theme.surface, 0.80)
                borderColor: theme.border
                borderWidth: 1
                showHairline: true
                hairlineColor: theme.accent
                hairlineHeight: 2

                Column {
                    id: clockCol
                    anchors.centerIn: parent
                    spacing: 4

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: root.clockText
                        color: theme.fg
                        font.family: "monospace"
                        font.pixelSize: 56
                        font.bold: true
                        font.letterSpacing: 4.0
                    }

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: root.dateText
                        color: theme.fgMuted
                        font.family: "monospace"
                        font.pixelSize: 12
                        font.letterSpacing: 2.2
                    }
                }
            }

            ChamferHex {
                id: authCard
                property real shakeOffset: 0
                width: 400
                height: authCol.implicitHeight + 36
                x: Math.round((greeterWindow.width - width) / 2 + shakeOffset)
                y: clockCard.y + clockCard.height + 12
                chamfer: 14
                readonly property bool hasError: root.errorMessage !== ""
                fillColor: root.withAlpha(theme.surface, 0.86)
                borderColor: hasError ? theme.error : theme.border
                borderWidth: 1
                showHairline: true
                hairlineColor: hasError ? theme.error : theme.accent
                hairlineHeight: 2

                SequentialAnimation {
                    id: shakeAnim
                    NumberAnimation { target: authCard; property: "shakeOffset"; to: -10; duration: 45; easing.type: Easing.OutQuad }
                    NumberAnimation { target: authCard; property: "shakeOffset"; to: 10; duration: 60; easing.type: Easing.InOutQuad }
                    NumberAnimation { target: authCard; property: "shakeOffset"; to: -6; duration: 55; easing.type: Easing.InOutQuad }
                    NumberAnimation { target: authCard; property: "shakeOffset"; to: 6; duration: 50; easing.type: Easing.InOutQuad }
                    NumberAnimation { target: authCard; property: "shakeOffset"; to: 0; duration: 45; easing.type: Easing.InQuad }
                }

                Connections {
                    target: root
                    function onErrorSeqChanged() {
                        if (root.errorSeq > 0) {
                            shakeAnim.restart();
                            passwordInput.forceActiveFocus();
                        }
                    }
                }

                ColumnLayout {
                    id: authCol
                    x: 24
                    y: 18
                    width: authCard.width - 48
                    spacing: 12

                    // Header: LOMO // GREETER + session badge
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8

                        Text {
                            text: "LOMO // GREETER"
                            color: authCard.hasError ? theme.error : theme.accent
                            font.family: "monospace"
                            font.pixelSize: 10
                            font.bold: true
                            font.letterSpacing: 1.5
                        }

                        Item { Layout.fillWidth: true }

                        ChamferHex {
                            implicitWidth: sessionBadgeText.implicitWidth + 16
                            implicitHeight: 20
                            chamfer: 4
                            fillColor: root.withAlpha(theme.surfaceHigh, 0.85)
                            borderColor: Greetd.available ? theme.borderMuted : theme.secondary
                            borderWidth: 1

                            Text {
                                id: sessionBadgeText
                                anchors.centerIn: parent
                                text: Greetd.available ? root.sessionLabel : "PREVIEW"
                                color: Greetd.available ? theme.fgMuted : theme.secondary
                                font.family: "monospace"
                                font.pixelSize: 9
                                font.bold: true
                                font.letterSpacing: 1.0
                            }
                        }
                    }

                    // Username field
                    ChamferHex {
                        Layout.fillWidth: true
                        implicitHeight: 38
                        chamfer: 6
                        fillColor: root.withAlpha(theme.bg, 0.72)
                        borderColor: userInput.activeFocus ? theme.accent : theme.borderMuted
                        borderWidth: 1

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 12
                            anchors.rightMargin: 12
                            spacing: 10

                            Text {
                                text: "USER"
                                color: theme.fgMuted
                                font.family: "monospace"
                                font.pixelSize: 10
                                font.bold: true
                                font.letterSpacing: 1.2
                            }

                            TextInput {
                                id: userInput
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                verticalAlignment: TextInput.AlignVCenter
                                enabled: !root.authenticating
                                text: root.usernameText
                                color: theme.fg
                                selectionColor: theme.accent
                                selectedTextColor: theme.accentFg
                                font.family: "monospace"
                                font.pixelSize: 13
                                clip: true

                                Connections {
                                    target: root
                                    function onUsernameTextChanged() {
                                        if (userInput.text !== root.usernameText) {
                                            userInput.text = root.usernameText;
                                        }
                                    }
                                }

                                onTextEdited: {
                                    root.usernameText = text;
                                    if (root.errorMessage !== "") root.errorMessage = "";
                                }

                                onAccepted: passwordInput.forceActiveFocus()
                                KeyNavigation.tab: passwordInput
                                Keys.onEscapePressed: root.cancelOrClear()
                            }
                        }
                    }

                    // Password field + LOGIN button
                    ChamferHex {
                        Layout.fillWidth: true
                        implicitHeight: 42
                        chamfer: 6
                        fillColor: root.withAlpha(theme.bg, 0.72)
                        borderColor: authCard.hasError
                            ? theme.error
                            : (passwordInput.activeFocus ? theme.accent : theme.borderMuted)
                        borderWidth: 1

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 12
                            anchors.rightMargin: 6
                            spacing: 8

                            Item {
                                Layout.fillWidth: true
                                Layout.fillHeight: true

                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    anchors.left: parent.left
                                    anchors.right: parent.right
                                    visible: passwordInput.text.length === 0
                                    text: root.authenticating ? "AUTHENTICATING..." : root.promptText
                                    color: theme.fgMuted
                                    opacity: 0.6
                                    font.family: "monospace"
                                    font.pixelSize: 12
                                    font.letterSpacing: 1.0
                                    elide: Text.ElideRight
                                }

                                TextInput {
                                    id: passwordInput
                                    anchors.fill: parent
                                    verticalAlignment: TextInput.AlignVCenter
                                    enabled: !root.authenticating
                                    echoMode: root.echoResponse ? TextInput.Normal : TextInput.Password
                                    passwordCharacter: "•"
                                    color: theme.fg
                                    selectionColor: theme.accent
                                    selectedTextColor: theme.accentFg
                                    font.family: "monospace"
                                    font.pixelSize: 13
                                    clip: true

                                    Connections {
                                        target: root
                                        function onPasswordTextChanged() {
                                            if (passwordInput.text !== root.passwordText) {
                                                passwordInput.text = root.passwordText;
                                            }
                                        }
                                    }

                                    onTextEdited: {
                                        root.passwordText = text;
                                        if (root.errorMessage !== "") root.errorMessage = "";
                                    }

                                    onAccepted: root.submitLogin()
                                    KeyNavigation.tab: userInput
                                    KeyNavigation.backtab: userInput
                                    Keys.onEscapePressed: root.cancelOrClear()
                                }
                            }

                            ChamferHex {
                                implicitWidth: loginLabel.implicitWidth + 18
                                implicitHeight: 28
                                chamfer: 4
                                fillColor: root.authenticating
                                    ? root.withAlpha(theme.surfaceHigh, 0.8)
                                    : theme.accent
                                borderColor: root.authenticating ? theme.border : theme.accent
                                borderWidth: 1

                                Text {
                                    id: loginLabel
                                    anchors.centerIn: parent
                                    text: root.authenticating ? "..." : "LOGIN"
                                    color: root.authenticating ? theme.fgMuted : theme.accentFg
                                    font.family: "monospace"
                                    font.pixelSize: 10
                                    font.bold: true
                                    font.letterSpacing: 1.0
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    enabled: !root.authenticating
                                    cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                                    onClicked: root.submitLogin()
                                }
                            }
                        }
                    }

                    // Feedback / status line
                    Text {
                        Layout.fillWidth: true
                        horizontalAlignment: Text.AlignHCenter
                        text: {
                            if (root.errorMessage !== "") return root.errorMessage;
                            if (root.authenticating) return "AUTHENTICATING...";
                            if (root.statusMessage !== "") return root.statusMessage;
                            return Greetd.available
                                ? "TAB SWITCH FIELD · ENTER TO LOGIN"
                                : "PREVIEW MODE · ESC TO EXIT";
                        }
                        color: {
                            if (root.errorMessage !== "") return theme.error;
                            if (root.authenticating) return theme.accent;
                            return theme.fgMuted;
                        }
                        opacity: (root.errorMessage !== "" || root.authenticating || root.statusMessage !== "") ? 1.0 : 0.55
                        font.family: "monospace"
                        font.pixelSize: 10
                        font.bold: root.errorMessage !== "" || root.authenticating
                        font.letterSpacing: 1.0
                        elide: Text.ElideRight
                    }

                    // Divider + Power actions (Reboot / Poweroff with 2-click confirmation)
                    Rectangle {
                        Layout.fillWidth: true
                        height: 1
                        color: theme.borderMuted
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8

                        Repeater {
                            model: [
                                { id: "reboot", label: "REBOOT" },
                                { id: "poweroff", label: "POWEROFF" }
                            ]

                            delegate: ChamferHex {
                                required property var modelData
                                readonly property bool confirming: root.pendingPowerAction === modelData.id
                                Layout.fillWidth: true
                                implicitHeight: 26
                                chamfer: 4
                                fillColor: confirming
                                    ? root.withAlpha(theme.error, 0.25)
                                    : root.withAlpha(theme.surfaceHigh, 0.65)
                                borderColor: confirming ? theme.error : theme.borderMuted
                                borderWidth: 1

                                Text {
                                    anchors.centerIn: parent
                                    text: parent.confirming ? ("CONFIRM " + parent.modelData.label) : parent.modelData.label
                                    color: parent.confirming ? theme.error : theme.fgMuted
                                    font.family: "monospace"
                                    font.pixelSize: 9
                                    font.bold: true
                                    font.letterSpacing: 1.0
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.runPowerAction(parent.modelData.id)
                                }
                            }
                        }
                    }
                }
            }

            Component.onCompleted: {
                if (root.usernameText.trim().length > 0) {
                    passwordInput.forceActiveFocus();
                } else {
                    userInput.forceActiveFocus();
                }
            }
        }
    }
}
