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
        Rectangle {
            anchors.fill: parent
            color: "#f4f7fb"
        }
        Column {
            anchors.centerIn: parent
            spacing: 14
            Image {
                source: "clover-logo.png"
                width: 150; height: 150
                fillMode: Image.PreserveAspectFit
                anchors.horizontalCenter: parent.horizontalCenter
            }
            Text {
                text: qsTr("Clover GNU Linux 1.0 (Four Leaf)")
                font.pixelSize: 28; font.bold: true
                color: "#143524"
                anchors.horizontalCenter: parent.horizontalCenter
            }
            Text {
                text: qsTr("Universal, friendly and fast.")
                font.pixelSize: 17
                color: "#334155"
                anchors.horizontalCenter: parent.horizontalCenter
            }
            Rectangle {
                width: 320; height: 3
                radius: 1.5
                color: "#2f7d3a"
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
        Rectangle {
            anchors.fill: parent
            color: "#f4f7fb"
        }
        Column {
            anchors.centerIn: parent
            spacing: 12
            Image {
                source: "clover-banner.jpg"
                width: 540; height: 304
                fillMode: Image.PreserveAspectCrop
                anchors.horizontalCenter: parent.horizontalCenter
            }
            Text {
                text: qsTr("Six themes: Raspberry, Clover and Pop (light and dark)")
                font.pixelSize: 16; font.bold: true; color: "#143524"
                anchors.horizontalCenter: parent.horizontalCenter
            }
            Text {
                text: qsTr("One click in the Clover Control Center changes colours, icons and terminal.")
                font.pixelSize: 13; color: "#556"
                anchors.horizontalCenter: parent.horizontalCenter
            }
        }
    }

    Slide {
        anchors.fill: parent
        Rectangle {
            anchors.fill: parent
            color: "#f4f7fb"
        }
        Column {
            anchors.centerIn: parent
            spacing: 10
            Image {
                source: "clover-welcome.png"
                width: 190; height: 190
                fillMode: Image.PreserveAspectFit
                anchors.horizontalCenter: parent.horizontalCenter
            }
            Text {
                text: qsTr("Install to the disk with ease.")
                font.pixelSize: 20; font.bold: true; color: "#143524"
                anchors.horizontalCenter: parent.horizontalCenter
            }
            Text {
                text: qsTr("Calamares sets up GRUB for BIOS and UEFI, users, language and keyboard.")
                horizontalAlignment: Text.AlignHCenter
                font.pixelSize: 14; color: "#334155"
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
