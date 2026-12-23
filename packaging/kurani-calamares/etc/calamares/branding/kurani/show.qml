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
                source: "kurani-logo.png"
                width: 140; height: 140
                fillMode: Image.PreserveAspectFit
                anchors.horizontalCenter: parent.horizontalCenter
            }
            Text {
                text: qsTr("Kurani 1.0 (kurani-next)")
                font.pixelSize: 26; font.bold: true
                color: "#14324a"
                anchors.horizontalCenter: parent.horizontalCenter
            }
            Text {
                text: qsTr("Brasileiro, tradicional e leve.")
                font.pixelSize: 16
                color: "#334"
                anchors.horizontalCenter: parent.horizontalCenter
            }
            Text {
                text: qsTr("Devuan Excalibur (Debian 13 Trixie) · SysVinit · KDE Plasma 6")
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
                source: "kurani-banner.jpg"
                width: 520; height: 292
                fillMode: Image.PreserveAspectFit
                anchors.horizontalCenter: parent.horizontalCenter
            }
            Text {
                text: qsTr("Kernels atual (backports) e LTS · Calamares · Recuperação")
                font.pixelSize: 15; color: "#14324a"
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
                source: "kurani-logo.png"
                width: 110; height: 110
                fillMode: Image.PreserveAspectFit
                anchors.horizontalCenter: parent.horizontalCenter
            }
            Text {
                text: qsTr("Instale no disco com calma.\nO instalador usa o Calamares e cuida do GRUB (BIOS e UEFI).")
                horizontalAlignment: Text.AlignHCenter
                font.pixelSize: 15; color: "#334"
                anchors.horizontalCenter: parent.horizontalCenter
            }
            Text {
                text: qsTr("Depois: Central Kurani · kurani-doctor · kurani-rescue")
                font.pixelSize: 13; color: "#556"
                anchors.horizontalCenter: parent.horizontalCenter
            }
        }
    }
}
