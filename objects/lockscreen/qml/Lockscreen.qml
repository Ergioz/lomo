// Chamfer Hex Lockscreen: Wayland ext-session-lock-v1 (`WlSessionLock`)
// backed by Quickshell's native `Pam` service. Lazy-loaded from shell.qml
// inside a Loader; locks every connected output with the Active Theme
// wallpaper backdrop, monospace clock, Chamfer Hex password prompt, and clear
// authentication feedback/error states.
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Pam
import "../../uikit/qml"

Scope {
    id: root

    required property var theme
    // Emitted once the Wayland session lock has been released cleanly;
    // shell.qml deactivates the Loader in response.
    signal unlocked()

    readonly property string username: Quickshell.env("USER") || "user"
    readonly property string pamService: Quickshell.env("LOMO_PAM_SERVICE") || "login"

    property string clockText: Qt.formatDateTime(new Date(), "HH:mm")
    property string dateText: Qt.formatDateTime(new Date(), "ddd dd MMM").toUpperCase()

    // Shared auth state across all lock surfaces (multi-output safe)
    property string passwordText: ""
    property var pendingPassword: null
    property bool authenticating: false
    property bool responseVisible: false
    property string promptText: "ENTER PASSWORD"
    property string statusMessage: ""
    property string errorMessage: ""
    property int errorSeq: 0

    function withAlpha(hex, alpha) {
        let c = Qt.color(hex);
        return Qt.rgba(c.r, c.g, c.b, alpha);
    }

    function submitPassword() {
        if (authenticating) return;
        if (passwordText.length === 0) {
            errorMessage = "PASSWORD REQUIRED";
            errorSeq += 1;
            return;
        }
        errorMessage = "";
        statusMessage = "";
        authenticating = true;

        if (pam.active && pam.responseRequired) {
            const pw = passwordText;
            passwordText = "";
            pam.respond(pw);
            return;
        }

        if (pam.active) {
            pam.abort();
        }
        pendingPassword = passwordText;
        passwordText = "";
        if (!pam.start()) {
            authenticating = false;
            pendingPassword = null;
            errorMessage = "PAM START FAILED";
            errorSeq += 1;
        }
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

    PamContext {
        id: pam
        configDirectory: "/etc/pam.d"
        config: root.pamService
        user: root.username

        onPamMessage: {
            if (pam.responseRequired) {
                if (root.pendingPassword !== null) {
                    const pw = root.pendingPassword;
                    root.pendingPassword = null;
                    pam.respond(pw);
                } else {
                    root.authenticating = false;
                    root.promptText = pam.message ? pam.message.trim().toUpperCase() : "ENTER PASSWORD";
                    root.responseVisible = pam.responseVisible;
                }
            } else if (pam.message) {
                if (pam.messageIsError) {
                    root.errorMessage = pam.message.trim().toUpperCase();
                } else {
                    root.statusMessage = pam.message.trim().toUpperCase();
                }
            }
        }

        onCompleted: result => {
            root.authenticating = false;
            root.pendingPassword = null;
            root.passwordText = "";
            root.responseVisible = false;
            root.promptText = "ENTER PASSWORD";

            if (result === PamResult.Success) {
                root.errorMessage = "";
                root.statusMessage = "UNLOCKED";
                sessionLock.locked = false;
            } else if (result === PamResult.Failed) {
                root.errorMessage = "AUTHENTICATION FAILED";
                root.errorSeq += 1;
            } else if (result === PamResult.MaxTries) {
                root.errorMessage = "TOO MANY ATTEMPTS";
                root.errorSeq += 1;
            } else {
                root.errorMessage = "AUTHENTICATION ERROR";
                root.errorSeq += 1;
            }
        }

        onError: err => {
            root.authenticating = false;
            root.pendingPassword = null;
            root.passwordText = "";
            root.responseVisible = false;
            root.promptText = "ENTER PASSWORD";
            root.errorMessage = "PAM ERROR: " + PamError.toString(err).toUpperCase();
            root.errorSeq += 1;
        }
    }

    WlSessionLock {
        id: sessionLock
        locked: true

        onLockStateChanged: {
            if (!locked) {
                root.unlocked();
            }
        }

        WlSessionLockSurface {
            id: surface
            color: root.theme.bg

            // Active Theme wallpaper backdrop
            Image {
                anchors.fill: parent
                source: root.theme.wallpaperPath
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                visible: root.theme.wallpaperPath !== ""
            }

            // Subtle contrast scrim so the Chamfer Hex cards stay crisp over
            // any wallpaper in both dark and light polarity.
            Rectangle {
                anchors.fill: parent
                color: root.withAlpha(root.theme.bg, 0.36)
            }

            // Clicking anywhere on the lock surface focuses the password input.
            MouseArea {
                anchors.fill: parent
                onClicked: passwordInput.forceActiveFocus()
            }

            Column {
                id: cardStack
                anchors.centerIn: parent
                spacing: 12

                // --- Top Chamfer Hex Clock & Date ---
                ChamferHex {
                    width: 400
                    height: clockCol.implicitHeight + 36
                    chamfer: 14
                    fillColor: root.withAlpha(root.theme.surface, 0.82)
                    borderColor: root.theme.border
                    borderWidth: 1
                    showHairline: true
                    hairlineColor: root.theme.accent
                    hairlineHeight: 2

                    Column {
                        id: clockCol
                        anchors.centerIn: parent
                        spacing: 4

                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: root.clockText
                            color: root.theme.fg
                            font.family: "monospace"
                            font.pixelSize: 56
                            font.bold: true
                            font.letterSpacing: 4.0
                        }

                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: root.dateText
                            color: root.theme.fgMuted
                            font.family: "monospace"
                            font.pixelSize: 12
                            font.letterSpacing: 2.2
                        }
                    }
                }

                // --- Chamfer Hex Auth Card ---
                Item {
                    width: 400
                    height: authCard.height

                    ChamferHex {
                        id: authCard
                        x: 0
                        width: 400
                        height: authCol.implicitHeight + 36
                        chamfer: 14
                        readonly property bool hasError: root.errorMessage !== ""
                        fillColor: root.withAlpha(root.theme.surface, 0.88)
                        borderColor: hasError ? root.theme.error : root.theme.border
                        borderWidth: 1
                        showHairline: true
                        hairlineColor: hasError ? root.theme.error : root.theme.accent
                        hairlineHeight: 2

                        SequentialAnimation {
                            id: shakeAnim
                            NumberAnimation { target: authCard; property: "x"; to: -10; duration: 45; easing.type: Easing.OutQuad }
                            NumberAnimation { target: authCard; property: "x"; to: 10; duration: 60; easing.type: Easing.InOutQuad }
                            NumberAnimation { target: authCard; property: "x"; to: -6; duration: 55; easing.type: Easing.InOutQuad }
                            NumberAnimation { target: authCard; property: "x"; to: 6; duration: 50; easing.type: Easing.InOutQuad }
                            NumberAnimation { target: authCard; property: "x"; to: 0; duration: 45; easing.type: Easing.InQuad }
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

                            // Header: LOMO // LOCKED + user badge
                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 8

                                Text {
                                    text: "LOMO // LOCKED"
                                    color: authCard.hasError ? root.theme.error : root.theme.accent
                                    font.family: "monospace"
                                    font.pixelSize: 10
                                    font.bold: true
                                    font.letterSpacing: 1.5
                                }

                                Item { Layout.fillWidth: true }

                                ChamferHex {
                                    implicitWidth: userBadgeText.implicitWidth + 16
                                    implicitHeight: 20
                                    chamfer: 4
                                    fillColor: root.withAlpha(root.theme.surfaceHigh, 0.85)
                                    borderColor: root.theme.borderMuted
                                    borderWidth: 1

                                    Text {
                                        id: userBadgeText
                                        anchors.centerIn: parent
                                        text: root.username.toUpperCase()
                                        color: root.theme.fg
                                        font.family: "monospace"
                                        font.pixelSize: 10
                                        font.bold: true
                                        font.letterSpacing: 1.0
                                    }
                                }
                            }

                            // Password input + submit button
                            ChamferHex {
                                Layout.fillWidth: true
                                implicitHeight: 42
                                chamfer: 6
                                fillColor: root.withAlpha(root.theme.bg, 0.72)
                                borderColor: authCard.hasError
                                    ? root.theme.error
                                    : (passwordInput.activeFocus ? root.theme.accent : root.theme.borderMuted)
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
                                            text: root.authenticating ? "VERIFYING..." : root.promptText
                                            color: root.theme.fgMuted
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
                                            echoMode: root.responseVisible ? TextInput.Normal : TextInput.Password
                                            passwordCharacter: "•"
                                            color: root.theme.fg
                                            selectionColor: root.theme.accent
                                            selectedTextColor: root.theme.accentFg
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

                                            onAccepted: root.submitPassword()

                                            Keys.onEscapePressed: {
                                                root.passwordText = "";
                                                root.errorMessage = "";
                                                text = "";
                                            }
                                        }
                                    }

                                    ChamferHex {
                                        implicitWidth: unlockLabel.implicitWidth + 18
                                        implicitHeight: 28
                                        chamfer: 4
                                        fillColor: root.authenticating
                                            ? root.withAlpha(root.theme.surfaceHigh, 0.8)
                                            : root.theme.accent
                                        borderColor: root.authenticating ? root.theme.border : root.theme.accent
                                        borderWidth: 1

                                        Text {
                                            id: unlockLabel
                                            anchors.centerIn: parent
                                            text: root.authenticating ? "..." : "UNLOCK"
                                            color: root.authenticating ? root.theme.fgMuted : root.theme.accentFg
                                            font.family: "monospace"
                                            font.pixelSize: 10
                                            font.bold: true
                                            font.letterSpacing: 1.0
                                        }

                                        MouseArea {
                                            anchors.fill: parent
                                            enabled: !root.authenticating
                                            cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                                            onClicked: root.submitPassword()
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
                                    return "ENTER TO UNLOCK · ESC TO CLEAR";
                                }
                                color: {
                                    if (root.errorMessage !== "") return root.theme.error;
                                    if (root.authenticating) return root.theme.accent;
                                    return root.theme.fgMuted;
                                }
                                opacity: (root.errorMessage !== "" || root.authenticating || root.statusMessage !== "") ? 1.0 : 0.55
                                font.family: "monospace"
                                font.pixelSize: 10
                                font.bold: root.errorMessage !== "" || root.authenticating
                                font.letterSpacing: 1.0
                                elide: Text.ElideRight
                            }
                        }
                    }
                }
            }

            Component.onCompleted: passwordInput.forceActiveFocus()
        }
    }
}
