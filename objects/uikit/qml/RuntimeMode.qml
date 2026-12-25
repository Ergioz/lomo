// Whether this process is a preview (the UI kit gallery) rather than the live
// shell. In preview mode the Island and its panels read no system services
// (audio, Bluetooth, Wi-Fi, idle) and never write to them: the gallery shows
// sample data only. The live shell never sets it.
pragma Singleton
import QtQuick
import Quickshell.Networking

QtObject {
    property bool preview: false

    // The Wi-Fi radio switch, a no-op in preview.
    function toggleWifi() {
        if (!preview) Networking.wifiEnabled = !Networking.wifiEnabled;
    }
}
