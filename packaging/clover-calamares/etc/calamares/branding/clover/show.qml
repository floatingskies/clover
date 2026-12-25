/* Clover GNU/Linux - slideshow do Calamares (slideshowAPI 2)
 * Apresenta a distro, suas melhorias, recursos e dicas úteis durante a instalação.
 * Usa clover-wordmark.png (o wordmark configurado do Clover) e a fonte Zilla Slab
 * (Google Fonts, OFL 1.1). Textos em inglês neutro por padrão; em pt-BR quando
 * o idioma do instalador é português.
 */
import QtQuick 2.5;
import calamares.slideshow 1.0;

Presentation
{
    id: presentation
    property string localeName: Qt.locale().name
    property string cBg: "#f4f7fb"
    property string cCard: "#ffffff"
    property string cInk: "#16242f"
    property string cMuted: "#5a6a78"
    property string cAccent: "#35bfa4"
    property string cAccentDark: "#1f7a6b"
    property string cBorder: "#d5e0e8"

    function t(en, pt) {
        // Força a reavaliação dos bindings quando o idioma muda no Calamares.
        presentation.localeName;
        return presentation.localeName.toLowerCase().indexOf("pt") === 0 ? pt : en;
    }

    textColor: cInk
    titleColor: cAccentDark
    fontFamily: zillaRegular.name

    FontLoader { id: zillaRegular; source: "fonts/ZillaSlab-Regular.ttf" }
    FontLoader { id: zillaMedium; source: "fonts/ZillaSlab-Medium.ttf" }
    FontLoader { id: zillaSemiBold; source: "fonts/ZillaSlab-SemiBold.ttf" }
    FontLoader { id: zillaBold; source: "fonts/ZillaSlab-Bold.ttf" }
    FontLoader { id: zillaItalic; source: "fonts/ZillaSlab-Italic.ttf" }

    Timer {
        id: advanceTimer
        interval: 13000
        running: presentation.activatedInCalamares
        repeat: true
        onTriggered: presentation.goToNextSlide()
    }

    function onActivate() {
        localeName = Qt.locale().name;
        presentation.currentSlide = 0;
        advanceTimer.restart();
    }

    function onLeave() {
    }

    // --- 1. Capa com o wordmark Clover ---
    Slide {
        x: 0; y: 0
        width: presentation.width; height: presentation.height
        Rectangle {
            anchors.fill: parent
            gradient: Gradient {
                GradientStop { position: 0.0; color: "#f8fbfd" }
                GradientStop { position: 1.0; color: "#e8f5f2" }
            }
        }
        Rectangle { anchors.left: parent.left; anchors.top: parent.top; anchors.bottom: parent.bottom; width: 8; color: presentation.cAccent }
        Column {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.verticalCenter: parent.verticalCenter
            width: Math.min(parent.width * 0.86, 680)
            spacing: Math.max(7, parent.height * 0.020)
            Image {
                anchors.horizontalCenter: parent.horizontalCenter
                width: Math.min(parent.width * 0.68, parent.height * 1.35, 430)
                height: width * 0.427
                source: "clover-wordmark.png"
                fillMode: Image.PreserveAspectFit
                smooth: true
            }
            Text {
                width: parent.width; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap
                text: t("Clover GNU/Linux 26.12.1 (Alfredo)", "Clover GNU/Linux 26.12.1 (Alfredo)")
                font.family: zillaBold.name; font.bold: true
                font.pixelSize: Math.max(17, Math.min(28, presentation.height * 0.052))
                color: presentation.cInk
            }
            Text {
                width: parent.width; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap
                text: t("Simple, free and built to last.", "Simples, livre e feita para durar.")
                font.family: zillaItalic.name; font.italic: true
                font.pixelSize: Math.max(13, Math.min(20, presentation.height * 0.034))
                color: presentation.cAccentDark
            }
            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 8
                Rectangle {
                    width: b1.implicitWidth + 22; height: 28; radius: 14
                    color: presentation.cCard; border.width: 1; border.color: presentation.cAccent
                    Text { id: b1; anchors.centerIn: parent; text: "Devuan Excalibur"; font.family: zillaMedium.name; font.pixelSize: Math.max(10, Math.min(13, presentation.height * 0.024)); color: presentation.cInk }
                }
                Rectangle {
                    width: b2.implicitWidth + 22; height: 28; radius: 14
                    color: presentation.cCard; border.width: 1; border.color: presentation.cAccent
                    Text { id: b2; anchors.centerIn: parent; text: "SysVinit"; font.family: zillaMedium.name; font.pixelSize: Math.max(10, Math.min(13, presentation.height * 0.024)); color: presentation.cInk }
                }
                Rectangle {
                    width: b3.implicitWidth + 22; height: 28; radius: 14
                    color: presentation.cCard; border.width: 1; border.color: presentation.cAccent
                    Text { id: b3; anchors.centerIn: parent; text: "KDE Plasma 6"; font.family: zillaMedium.name; font.pixelSize: Math.max(10, Math.min(13, presentation.height * 0.024)); color: presentation.cInk }
                }
            }
        }
    }

    // --- 2. Liberdade de init e desempenho ---
    Slide {
        x: 0; y: 0
        width: presentation.width; height: presentation.height
        Rectangle {
            anchors.fill: parent
            gradient: Gradient {
                GradientStop { position: 0.0; color: "#f8fbfd" }
                GradientStop { position: 1.0; color: "#e8f5f2" }
            }
        }
        Rectangle { anchors.left: parent.left; anchors.top: parent.top; anchors.bottom: parent.bottom; width: 8; color: presentation.cAccent }
        Column {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: parent.top
            anchors.topMargin: Math.max(10, parent.height * 0.045)
            width: Math.min(parent.width * 0.86, 720)
            spacing: Math.max(6, parent.height * 0.014)
            Image {
                anchors.horizontalCenter: parent.horizontalCenter
                width: Math.min(parent.width * 0.36, parent.height * 0.72, 260)
                height: width * 0.427
                source: "clover-wordmark.png"
                fillMode: Image.PreserveAspectFit
                smooth: true
            }
            Text {
                width: parent.width; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap
                text: t("Init freedom, fast on old PCs", "Liberdade de init, rápido em PCs antigos")
                font.family: zillaBold.name; font.bold: true
                font.pixelSize: Math.max(16, Math.min(25, presentation.height * 0.046))
                color: presentation.cAccentDark
            }
            Rectangle {
                width: parent.width; height: Math.max(36, r2a.implicitHeight + 16); radius: 8
                color: presentation.cCard; border.width: 1; border.color: presentation.cBorder
                Rectangle { width: 4; height: parent.height; radius: 2; color: presentation.cAccent }
                Text { id: r2a; anchors.fill: parent; anchors.leftMargin: 16; anchors.rightMargin: 12; anchors.topMargin: 8; anchors.bottomMargin: 8; wrapMode: Text.WordWrap; font.family: zillaRegular.name; font.pixelSize: Math.max(11, Math.min(14, presentation.height * 0.028)); color: presentation.cInk; text: t("SysVinit by default: a simple, predictable boot. runit is optional with clover-init.", "SysVinit por padrão: boot simples e previsível. runit é opcional com clover-init.") }
            }
            Rectangle {
                width: parent.width; height: Math.max(36, r2b.implicitHeight + 16); radius: 8
                color: presentation.cCard; border.width: 1; border.color: presentation.cBorder
                Rectangle { width: 4; height: parent.height; radius: 2; color: presentation.cAccent }
                Text { id: r2b; anchors.fill: parent; anchors.leftMargin: 16; anchors.rightMargin: 12; anchors.topMargin: 8; anchors.bottomMargin: 8; wrapMode: Text.WordWrap; font.family: zillaRegular.name; font.pixelSize: Math.max(11, Math.min(14, presentation.height * 0.028)); color: presentation.cInk; text: t("zram with lz4 at 75% of RAM and low-RAM tuning: more swap, no disk wear.", "zram com lz4 em 75% da RAM e ajustes para pouca RAM: mais swap, sem desgastar o disco.") }
            }
            Rectangle {
                width: parent.width; height: Math.max(36, r2c.implicitHeight + 16); radius: 8
                color: presentation.cCard; border.width: 1; border.color: presentation.cBorder
                Rectangle { width: 4; height: parent.height; radius: 2; color: presentation.cAccent }
                Text { id: r2c; anchors.fill: parent; anchors.leftMargin: 16; anchors.rightMargin: 12; anchors.topMargin: 8; anchors.bottomMargin: 8; wrapMode: Text.WordWrap; font.family: zillaRegular.name; font.pixelSize: Math.max(11, Math.min(14, presentation.height * 0.028)); color: presentation.cInk; text: t("No systemd, no snap, no telemetry and no hidden dependencies.", "Sem systemd, sem snap, sem telemetria e sem dependências escondidas.") }
            }
        }
    }

    // --- 3. Desktop, loja e Yogurt ---
    Slide {
        x: 0; y: 0
        width: presentation.width; height: presentation.height
        Rectangle {
            anchors.fill: parent
            gradient: Gradient {
                GradientStop { position: 0.0; color: "#f8fbfd" }
                GradientStop { position: 1.0; color: "#e8f5f2" }
            }
        }
        Rectangle { anchors.left: parent.left; anchors.top: parent.top; anchors.bottom: parent.bottom; width: 8; color: presentation.cAccent }
        Column {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: parent.top
            anchors.topMargin: Math.max(10, parent.height * 0.045)
            width: Math.min(parent.width * 0.86, 720)
            spacing: Math.max(6, parent.height * 0.014)
            Image {
                anchors.horizontalCenter: parent.horizontalCenter
                width: Math.min(parent.width * 0.36, parent.height * 0.72, 260)
                height: width * 0.427
                source: "clover-wordmark.png"
                fillMode: Image.PreserveAspectFit
                smooth: true
            }
            Text {
                width: parent.width; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap
                text: t("KDE Plasma 6, Breath and Bamboo", "KDE Plasma 6, Breath e Bamboo")
                font.family: zillaBold.name; font.bold: true
                font.pixelSize: Math.max(16, Math.min(25, presentation.height * 0.046))
                color: presentation.cAccentDark
            }
            Rectangle {
                width: parent.width; height: Math.max(36, r3a.implicitHeight + 16); radius: 8
                color: presentation.cCard; border.width: 1; border.color: presentation.cBorder
                Rectangle { width: 4; height: parent.height; radius: 2; color: presentation.cAccent }
                Text { id: r3a; anchors.fill: parent; anchors.leftMargin: 16; anchors.rightMargin: 12; anchors.topMargin: 8; anchors.bottomMargin: 8; wrapMode: Text.WordWrap; font.family: zillaRegular.name; font.pixelSize: Math.max(11, Math.min(14, presentation.height * 0.028)); color: presentation.cInk; text: t("Plasma 6 with the original Breath colour scheme, Bamboo wallpaper and Breeze icons.", "Plasma 6 com o esquema de cores original do Breath, papel de parede Bamboo e ícones Breeze.") }
            }
            Rectangle {
                width: parent.width; height: Math.max(36, r3b.implicitHeight + 16); radius: 8
                color: presentation.cCard; border.width: 1; border.color: presentation.cBorder
                Rectangle { width: 4; height: parent.height; radius: 2; color: presentation.cAccent }
                Text { id: r3b; anchors.fill: parent; anchors.leftMargin: 16; anchors.rightMargin: 12; anchors.topMargin: 8; anchors.bottomMargin: 8; wrapMode: Text.WordWrap; font.family: zillaRegular.name; font.pixelSize: Math.max(11, Math.min(14, presentation.height * 0.028)); color: presentation.cInk; text: t("Yogurt: simple APT package manager. Use yogurt in the terminal or yogurt-gui on the desktop.", "Yogurt: gerenciador de pacotes APT simples. Use yogurt no terminal ou yogurt-gui na área de trabalho.") }
            }
            Rectangle {
                width: parent.width; height: Math.max(36, r3c.implicitHeight + 16); radius: 8
                color: presentation.cCard; border.width: 1; border.color: presentation.cBorder
                Rectangle { width: 4; height: parent.height; radius: 2; color: presentation.cAccent }
                Text { id: r3c; anchors.fill: parent; anchors.leftMargin: 16; anchors.rightMargin: 12; anchors.topMargin: 8; anchors.bottomMargin: 8; wrapMode: Text.WordWrap; font.family: zillaRegular.name; font.pixelSize: Math.max(11, Math.min(14, presentation.height * 0.028)); color: presentation.cInk; text: t("KDE Discover with APT, Flatpak opt-in, AM for AppImage apps and Clover Central.", "KDE Discover com APT, Flatpak opcional, AM para apps AppImage e a Central Clover.") }
            }
        }
    }

    // --- 4. Ferramentas e cuidado ---
    Slide {
        x: 0; y: 0
        width: presentation.width; height: presentation.height
        Rectangle {
            anchors.fill: parent
            gradient: Gradient {
                GradientStop { position: 0.0; color: "#f8fbfd" }
                GradientStop { position: 1.0; color: "#e8f5f2" }
            }
        }
        Rectangle { anchors.left: parent.left; anchors.top: parent.top; anchors.bottom: parent.bottom; width: 8; color: presentation.cAccent }
        Column {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: parent.top
            anchors.topMargin: Math.max(10, parent.height * 0.045)
            width: Math.min(parent.width * 0.86, 720)
            spacing: Math.max(6, parent.height * 0.014)
            Image {
                anchors.horizontalCenter: parent.horizontalCenter
                width: Math.min(parent.width * 0.36, parent.height * 0.72, 260)
                height: width * 0.427
                source: "clover-wordmark.png"
                fillMode: Image.PreserveAspectFit
                smooth: true
            }
            Text {
                width: parent.width; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap
                text: t("Tools that help you", "Ferramentas que ajudam")
                font.family: zillaBold.name; font.bold: true
                font.pixelSize: Math.max(16, Math.min(25, presentation.height * 0.046))
                color: presentation.cAccentDark
            }
            Rectangle {
                width: parent.width; height: Math.max(36, r4a.implicitHeight + 16); radius: 8
                color: presentation.cCard; border.width: 1; border.color: presentation.cBorder
                Rectangle { width: 4; height: parent.height; radius: 2; color: presentation.cAccent }
                Text { id: r4a; anchors.fill: parent; anchors.leftMargin: 16; anchors.rightMargin: 12; anchors.topMargin: 8; anchors.bottomMargin: 8; wrapMode: Text.WordWrap; font.family: zillaRegular.name; font.pixelSize: Math.max(11, Math.min(14, presentation.height * 0.028)); color: presentation.cInk; text: t("Clover Central: apps, drivers, themes, updates and settings in one window.", "Central Clover: apps, drivers, temas, atualizações e ajustes em uma janela.") }
            }
            Rectangle {
                width: parent.width; height: Math.max(36, r4b.implicitHeight + 16); radius: 8
                color: presentation.cCard; border.width: 1; border.color: presentation.cBorder
                Rectangle { width: 4; height: parent.height; radius: 2; color: presentation.cAccent }
                Text { id: r4b; anchors.fill: parent; anchors.leftMargin: 16; anchors.rightMargin: 12; anchors.topMargin: 8; anchors.bottomMargin: 8; wrapMode: Text.WordWrap; font.family: zillaRegular.name; font.pixelSize: Math.max(11, Math.min(14, presentation.height * 0.028)); color: presentation.cInk; text: t("Clover Help, Rescue, Services, Doctor, Backup and update check: offline help and care.", "Ajuda, Recuperação, Serviços, Diagnóstico, Backup e aviso de atualizações: ajuda e cuidado offline.") }
            }
            Rectangle {
                width: parent.width; height: Math.max(36, r4c.implicitHeight + 16); radius: 8
                color: presentation.cCard; border.width: 1; border.color: presentation.cBorder
                Rectangle { width: 4; height: parent.height; radius: 2; color: presentation.cAccent }
                Text { id: r4c; anchors.fill: parent; anchors.leftMargin: 16; anchors.rightMargin: 12; anchors.topMargin: 8; anchors.bottomMargin: 8; wrapMode: Text.WordWrap; font.family: zillaRegular.name; font.pixelSize: Math.max(11, Math.min(14, presentation.height * 0.028)); color: presentation.cInk; text: t("clover-migrate updates and syncs without reinstalling; --rollback restores /etc.", "clover-migrate atualiza e sincroniza sem reinstalar; --rollback restaura /etc.") }
            }
        }
    }

    // --- 5. Dicas para o primeiro boot ---
    Slide {
        x: 0; y: 0
        width: presentation.width; height: presentation.height
        Rectangle {
            anchors.fill: parent
            gradient: Gradient {
                GradientStop { position: 0.0; color: "#f8fbfd" }
                GradientStop { position: 1.0; color: "#e8f5f2" }
            }
        }
        Rectangle { anchors.left: parent.left; anchors.top: parent.top; anchors.bottom: parent.bottom; width: 8; color: presentation.cAccent }
        Column {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: parent.top
            anchors.topMargin: Math.max(10, parent.height * 0.045)
            width: Math.min(parent.width * 0.86, 720)
            spacing: Math.max(6, parent.height * 0.014)
            Image {
                anchors.horizontalCenter: parent.horizontalCenter
                width: Math.min(parent.width * 0.36, parent.height * 0.72, 260)
                height: width * 0.427
                source: "clover-wordmark.png"
                fillMode: Image.PreserveAspectFit
                smooth: true
            }
            Text {
                width: parent.width; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap
                text: t("First boot: useful commands", "Primeiro boot: comandos úteis")
                font.family: zillaBold.name; font.bold: true
                font.pixelSize: Math.max(16, Math.min(25, presentation.height * 0.046))
                color: presentation.cAccentDark
            }
            Rectangle {
                width: parent.width; height: Math.max(34, r5a.implicitHeight + 14); radius: 8
                color: presentation.cCard; border.width: 1; border.color: presentation.cBorder
                Rectangle { width: 4; height: parent.height; radius: 2; color: presentation.cAccent }
                Text { id: r5a; anchors.fill: parent; anchors.leftMargin: 16; anchors.rightMargin: 12; anchors.topMargin: 7; anchors.bottomMargin: 7; wrapMode: Text.WordWrap; font.family: zillaRegular.name; font.pixelSize: Math.max(11, Math.min(14, presentation.height * 0.028)); color: presentation.cInk; text: "yogurt search app   •   yogurt install app   •   yogurt update   •   yogurt upgrade" }
            }
            Rectangle {
                width: parent.width; height: Math.max(34, r5b.implicitHeight + 14); radius: 8
                color: presentation.cCard; border.width: 1; border.color: presentation.cBorder
                Rectangle { width: 4; height: parent.height; radius: 2; color: presentation.cAccent }
                Text { id: r5b; anchors.fill: parent; anchors.leftMargin: 16; anchors.rightMargin: 12; anchors.topMargin: 7; anchors.bottomMargin: 7; wrapMode: Text.WordWrap; font.family: zillaRegular.name; font.pixelSize: Math.max(11, Math.min(14, presentation.height * 0.028)); color: presentation.cInk; text: "clover-migrate --check   •   clover-doctor --text   •   clover-init status" }
            }
            Rectangle {
                width: parent.width; height: Math.max(34, r5c.implicitHeight + 14); radius: 8
                color: presentation.cCard; border.width: 1; border.color: presentation.cBorder
                Rectangle { width: 4; height: parent.height; radius: 2; color: presentation.cAccent }
                Text { id: r5c; anchors.fill: parent; anchors.leftMargin: 16; anchors.rightMargin: 12; anchors.topMargin: 7; anchors.bottomMargin: 7; wrapMode: Text.WordWrap; font.family: zillaRegular.name; font.pixelSize: Math.max(11, Math.min(14, presentation.height * 0.028)); color: presentation.cInk; text: t("Open Clover Help on the desktop or Start menu for offline guides. Use Clover Central for drivers, themes and updates.", "Abra a Ajuda do Clover na área de trabalho ou no menu Iniciar para guias offline. Use a Central Clover para drivers, temas e atualizações.") }
            }
        }
    }

    // --- 6. Fechamento ---
    Slide {
        x: 0; y: 0
        width: presentation.width; height: presentation.height
        Rectangle {
            anchors.fill: parent
            gradient: Gradient {
                GradientStop { position: 0.0; color: "#f8fbfd" }
                GradientStop { position: 1.0; color: "#e8f5f2" }
            }
        }
        Rectangle { anchors.left: parent.left; anchors.top: parent.top; anchors.bottom: parent.bottom; width: 8; color: presentation.cAccent }
        Column {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.verticalCenter: parent.verticalCenter
            width: Math.min(parent.width * 0.86, 680)
            spacing: Math.max(8, parent.height * 0.022)
            Image {
                anchors.horizontalCenter: parent.horizontalCenter
                width: Math.min(parent.width * 0.58, parent.height * 1.10, 380)
                height: width * 0.427
                source: "clover-wordmark.png"
                fillMode: Image.PreserveAspectFit
                smooth: true
            }
            Text {
                width: parent.width; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap
                text: t("Clover GNU/Linux 26.12.1 (Alfredo)", "Clover GNU/Linux 26.12.1 (Alfredo)")
                font.family: zillaBold.name; font.bold: true
                font.pixelSize: Math.max(15, Math.min(23, presentation.height * 0.042))
                color: presentation.cAccentDark
            }
            Text {
                width: parent.width; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap
                text: t("Thank you for choosing freedom.", "Obrigado por escolher a liberdade.")
                font.family: zillaItalic.name; font.italic: true
                font.pixelSize: Math.max(13, Math.min(20, presentation.height * 0.034))
                color: presentation.cInk
            }
            Text {
                width: parent.width; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap
                text: t("Reboot and enjoy Clover. Help is always one click away.", "Reinicie e aproveite o Clover. A ajuda está sempre a um clique.")
                font.family: zillaRegular.name
                font.pixelSize: Math.max(11, Math.min(15, presentation.height * 0.028))
                color: presentation.cMuted
            }
        }
    }
}
