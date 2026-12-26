// The decided center-hero carousel (entry `carousel`) as a real component: active `r12` hero flanked by `r6` peeking neighbors (gap 6, opacity 0.55), borderless with no focus line, and a centered dot/capsule indicator below.
import QtQuick

Item {
    id: carousel

    required property var theme
    property var items: []          // [{ title, c1, c2 }]
    property int currentIndex: 1
    property int heroWidth: 196
    property int heroHeight: 92
    property int sideWidth: 110
    property int sideHeight: 76
    property int gap: 6
    property bool showIndicator: true

    signal stepRequested(int delta)
    signal selected(int index)

    readonly property int count: items.length
    readonly property var prevItem: count > 1 ? items[(currentIndex - 1 + count) % count] : null
    readonly property var curItem: count > 0 ? items[((currentIndex % count) + count) % count] : null
    readonly property var nextItem: count > 1 ? items[(currentIndex + 1) % count] : null

    implicitWidth: 300
    implicitHeight: stage.height + (showIndicator && count > 1 ? 6 + indicator.height : 0)

    component SlideCard: Rectangle {
        id: slide
        property var item: null
        property bool active: false
        property int cardRadius: 12

        radius: cardRadius
        color: item ? item.c2 : carousel.theme.softCard
        clip: true

        Rectangle {
            anchors.fill: parent
            radius: parent.radius
            visible: slide.item !== null
            gradient: Gradient {
                GradientStop { position: 0.0; color: slide.item ? slide.item.c2 : "transparent" }
                GradientStop { position: 1.0; color: slide.item ? Qt.darker(slide.item.c1, 1.8) : "transparent" }
            }
        }

        Column {
            visible: slide.item !== null
            anchors.left: parent.left
            anchors.bottom: parent.bottom
            anchors.margins: 8
            spacing: 4

            Row {
                spacing: 4
                Rectangle { width: 8; height: 8; radius: 4; color: carousel.theme.bg }
                Rectangle { width: 8; height: 8; radius: 4; color: slide.item ? slide.item.c1 : carousel.theme.accent }
                Rectangle { width: 8; height: 8; radius: 4; color: carousel.theme.fg }
            }

            Text {
                visible: slide.active
                text: slide.item ? slide.item.title : ""
                color: "#ffffff"
                font.family: carousel.theme.uiFontFamily
                font.pixelSize: 11
                font.weight: Font.DemiBold
            }
        }
    }

    Item {
        id: stage
        width: parent.width
        height: carousel.heroHeight
        clip: true

        Row {
            anchors.centerIn: parent
            spacing: carousel.gap

            SlideCard {
                width: carousel.sideWidth
                height: carousel.sideHeight
                cardRadius: 6
                opacity: prevMouse.containsMouse ? 0.78 : 0.55
                anchors.verticalCenter: parent.verticalCenter
                item: carousel.prevItem
                visible: carousel.prevItem !== null

                MouseArea {
                    id: prevMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        carousel.currentIndex = (carousel.currentIndex - 1 + carousel.count) % carousel.count;
                        carousel.stepRequested(-1);
                        carousel.selected(carousel.currentIndex);
                    }
                }
            }

            SlideCard {
                width: carousel.heroWidth
                height: carousel.heroHeight
                cardRadius: 12
                active: true
                item: carousel.curItem
                visible: carousel.curItem !== null
            }

            SlideCard {
                width: carousel.sideWidth
                height: carousel.sideHeight
                cardRadius: 6
                opacity: nextMouse.containsMouse ? 0.78 : 0.55
                anchors.verticalCenter: parent.verticalCenter
                item: carousel.nextItem
                visible: carousel.nextItem !== null

                MouseArea {
                    id: nextMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        carousel.currentIndex = (carousel.currentIndex + 1) % carousel.count;
                        carousel.stepRequested(1);
                        carousel.selected(carousel.currentIndex);
                    }
                }
            }
        }
    }

    Row {
        id: indicator
        visible: carousel.showIndicator && carousel.count > 1
        anchors.top: stage.bottom
        anchors.topMargin: 6
        anchors.horizontalCenter: parent.horizontalCenter
        spacing: 6

        Repeater {
            model: carousel.count
            delegate: Rectangle {
                required property int index
                readonly property bool isActive: index === ((carousel.currentIndex % carousel.count) + carousel.count) % carousel.count
                width: isActive ? 12 : 4
                height: 4
                radius: 2
                color: isActive ? carousel.theme.accent : carousel.theme.fgMuted
                opacity: isActive ? 1.0 : 0.4
            }
        }
    }
}
