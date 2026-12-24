import QtQuick 2.0;
import calamares.slideshow 1.0;

Presentation
{
    id: presentation

    Timer {
        interval: 9000
        repeat: true
        running: true
        onTriggered: presentation.goToNextSlide()
    }

    Slide {
        anchors.fill: parent
        Column {
            anchors.centerIn: parent
            spacing: 14
            Image {
                source: "clover-logo.png"
                width: 140; height: 140
                fillMode: Image.PreserveAspectFit
                anchors.horizontalCenter: parent.horizontalCenter
            }
            Text {
                text: qsTr("Clover GNU Linux 1.0 (Four Leaf)")
                font.pixelSize: 26; font.bold: true
                color: "#143524"
                anchors.horizontalCenter: parent.horizontalCenter
            }
            Text {
                text: qsTr("Universal, friendly and fast.")
                font.pixelSize: 16
                color: "#334"
                anchors.horizontalCenter: parent.horizontalCenter
            }
            Text {
                text: qsTr("Init freedom: SysVinit, OpenRC or runit - KDE Plasma 6 - signed APT repository")
                font.pixelSize: 13
                color: "#556"
                anchors.horizontalCenter: parent.horizontalCenter
            }
        }
    }

    Slide {
        anchors.fill: parent
        Column {
            anchors.centerIn: parent
            spacing: 12
            Image {
                source: "clover-banner.jpg"
                width: 520; height: 292
                fillMode: Image.PreserveAspectFit
                anchors.horizontalCenter: parent.horizontalCenter
            }
            Text {
                text: qsTr("Raspberry, Clover and Pop themes (light and dark) - easy settings for everything")
                font.pixelSize: 15; color: "#143524"
                anchors.horizontalCenter: parent.horizontalCenter
            }
        }
    }

    Slide {
        anchors.fill: parent
        Column {
            anchors.centerIn: parent
            spacing: 14
            Image {
                source: "clover-logo.png"
                width: 110; height: 110
                fillMode: Image.PreserveAspectFit
                anchors.horizontalCenter: parent.horizontalCenter
            }
            Text {
                text: qsTr("Install to the disk with ease.\nThe installer uses Calamares and sets up GRUB (BIOS and UEFI).")
                horizontalAlignment: Text.AlignHCenter
                font.pixelSize: 15; color: "#334"
                anchors.horizontalCenter: parent.horizontalCenter
            }
            Text {
                text: qsTr("After install: Clover Control Center - clover-doctor - clover-rescue")
                font.pixelSize: 13; color: "#556"
                anchors.horizontalCenter: parent.horizontalCenter
            }
        }
    }
}
