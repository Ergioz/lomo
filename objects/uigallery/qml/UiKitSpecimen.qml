// One shared component = one titled block: name, status, where it is used, and
// the sample centred on the notch surface in the polarity of the top bar. The
// caption follows the system theme (the page), the sample the preview theme.
import QtQuick

Column {
    id: spec

    property string title: ""
    property string status: ""
    property string where: ""
    property Component sample: null
    readonly property var chrome: UiKitState.chrome

    width: 640
    spacing: 10

    Row {
        spacing: 10
        Text {
            text: spec.title
            color: spec.chrome.fg
            font.pixelSize: 17
            font.weight: Font.Bold
        }
        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: stTxt.implicitWidth + 14
            height: 18
            radius: 9
            color: spec.chrome.softCard
            Text {
                id: stTxt
                anchors.centerIn: parent
                text: spec.status
                color: spec.chrome.fgMuted
                font.pixelSize: 10
            }
        }
    }

    Text {
        width: parent.width
        visible: spec.where !== ""
        text: spec.where
        color: spec.chrome.fgMuted
        font.pixelSize: 12
        wrapMode: Text.WordWrap
    }

    UiKitSurface {
        anchors.horizontalCenter: parent.horizontalCenter
        source: UiKitState.activeSrc
        sample: spec.sample
    }
}
