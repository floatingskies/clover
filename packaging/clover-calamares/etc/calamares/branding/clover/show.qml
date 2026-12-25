/* Clover GNU/Linux - slideshow do Calamares (slideshowAPI 2)
 * Apresenta a distro, suas melhorias e recursos durante a instalacao.
 * Usa a arte clovertextlogo.png e a fonte Zilla Slab (Google Fonts, OFL 1.1).
 * Textos em ingles neutro por padrao; em portugues quando o idioma e pt-BR.
 */
import QtQuick 2.5;
import calamares.slideshow 1.0;

Presentation
{
    id: presentation
    property string localeName: Qt.locale().name

    function t(en, pt) {
        // Forca a reevaluacao dos bindings quando o idioma muda no Calamares.
        presentation.localeName;
        return presentation.localeName.toLowerCase().indexOf("pt") === 0 ? pt : en;
    }

    textColor: "#16281d"
    titleColor: "#143524"
    fontFamily: zillaRegular.name

    FontLoader { id: zillaRegular; source: "fonts/ZillaSlab-Regular.ttf" }
    FontLoader { id: zillaMedium; source: "fonts/ZillaSlab-Medium.ttf" }
    FontLoader { id: zillaSemiBold; source: "fonts/ZillaSlab-SemiBold.ttf" }
    FontLoader { id: zillaBold; source: "fonts/ZillaSlab-Bold.ttf" }
    FontLoader { id: zillaItalic; source: "fonts/ZillaSlab-Italic.ttf" }

    Timer {
        id: advanceTimer
        interval: 14000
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

    // --- 1. Abertura com o logo Clover ---
    Slide {
        x: 0; y: 0
        width: presentation.width; height: presentation.height
        Rectangle { anchors.fill: parent; color: "#eef5ef" }
        Column {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: parent.top
            anchors.topMargin: Math.max(10, parent.height * 0.05)
            width: Math.min(parent.width * 0.86, 720)
            spacing: Math.max(6, parent.height * 0.018)
            Image {
                anchors.horizontalCenter: parent.horizontalCenter
                width: Math.min(parent.width * 0.62, 480)
                height: width * 0.427
                source: "clovertextlogo.png"
                fillMode: Image.PreserveAspectFit
                smooth: true
            }
            Text {
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                text: t("Clover GNU/Linux 26.12.0 (Alfredo)", "Clover GNU/Linux 26.12.0 (Alfredo)")
                font.family: zillaBold.name
                font.bold: true
                font.pixelSize: Math.max(18, Math.min(30, presentation.height * 0.055))
                color: "#143524"
                wrapMode: Text.WordWrap
            }
            Text {
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                text: t("Simple, free and built to last.", "Simples, livre e feita para durar.")
                font.family: zillaItalic.name
                font.italic: true
                font.pixelSize: Math.max(13, Math.min(20, presentation.height * 0.034))
                color: "#2f7d3a"
                wrapMode: Text.WordWrap
            }
            Text {
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                text: t("Devuan Testing Freia base (semi-rolling)  •  SysVinit  •  KDE Plasma 6",
                        "Base Devuan Testing Freia (semi-rolling)  •  SysVinit  •  KDE Plasma 6")
                font.family: zillaMedium.name
                font.pixelSize: Math.max(11, Math.min(16, presentation.height * 0.026))
                color: "#16281d"
                wrapMode: Text.WordWrap
            }
        }
    }

    // --- 2. Liberdade de init ---
    Slide {
        x: 0; y: 0
        width: presentation.width; height: presentation.height
        Rectangle { anchors.fill: parent; color: "#eef5ef" }
        Column {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: parent.top
            anchors.topMargin: Math.max(10, parent.height * 0.05)
            width: Math.min(parent.width * 0.86, 760)
            spacing: Math.max(5, parent.height * 0.018)
            Image {
                anchors.horizontalCenter: parent.horizontalCenter
                width: Math.min(parent.width * 0.34, 250)
                height: width * 0.427
                source: "clovertextlogo.png"
                fillMode: Image.PreserveAspectFit
                smooth: true
            }
            Text {
                width: parent.width
                text: t("Init freedom, without systemd", "Liberdade de init, sem systemd")
                font.family: zillaBold.name
                font.bold: true
                font.pixelSize: Math.max(18, Math.min(28, presentation.height * 0.052))
                color: "#143524"
                wrapMode: Text.WordWrap
            }
            Text {
                width: parent.width; wrapMode: Text.WordWrap
                text: "•  " + t("SysVinit by default: a simple, predictable boot.",
                                "SysVinit por padrão: boot simples e previsível.")
                font.family: zillaRegular.name
                font.pixelSize: Math.max(12, Math.min(18, presentation.height * 0.030))
                color: "#16281d"
            }
            Text {
                width: parent.width; wrapMode: Text.WordWrap
                text: "•  " + t("runit is optional at any time with clover-init.",
                                "runit é opcional a qualquer momento com o clover-init.")
                font.family: zillaRegular.name
                font.pixelSize: Math.max(12, Math.min(18, presentation.height * 0.030))
                color: "#16281d"
            }
            Text {
                width: parent.width; wrapMode: Text.WordWrap
                text: "•  " + t("No systemd, no snap and no hidden dependencies.",
                                "Sem systemd, sem snap e sem dependências escondidas.")
                font.family: zillaRegular.name
                font.pixelSize: Math.max(12, Math.min(18, presentation.height * 0.030))
                color: "#16281d"
            }
            Text {
                width: parent.width; wrapMode: Text.WordWrap
                text: "•  " + t("PipeWire, WirePlumber and Plasma audio start with the session.",
                                "PipeWire, WirePlumber e o som do Plasma iniciam junto com a sessão.")
                font.family: zillaRegular.name
                font.pixelSize: Math.max(12, Math.min(18, presentation.height * 0.030))
                color: "#16281d"
            }
        }
    }

    // --- 3. KDE Plasma 6 original e loja ---
    Slide {
        x: 0; y: 0
        width: presentation.width; height: presentation.height
        Rectangle { anchors.fill: parent; color: "#eef5ef" }
        Column {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: parent.top
            anchors.topMargin: Math.max(10, parent.height * 0.05)
            width: Math.min(parent.width * 0.86, 760)
            spacing: Math.max(5, parent.height * 0.018)
            Image {
                anchors.horizontalCenter: parent.horizontalCenter
                width: Math.min(parent.width * 0.34, 250)
                height: width * 0.427
                source: "clovertextlogo.png"
                fillMode: Image.PreserveAspectFit
                smooth: true
            }
            Text {
                width: parent.width
                text: t("KDE Plasma 6, kept original", "KDE Plasma 6, sem descaracterizar")
                font.family: zillaBold.name
                font.bold: true
                font.pixelSize: Math.max(18, Math.min(28, presentation.height * 0.052))
                color: "#143524"
                wrapMode: Text.WordWrap
            }
            Text {
                width: parent.width; wrapMode: Text.WordWrap
                text: "•  " + t("Dolphin, Konsole, Kate, Discover, Spectacle and Gwenview.",
                                "Dolphin, Konsole, Kate, Discover, Spectacle e Gwenview.")
                font.family: zillaRegular.name
                font.pixelSize: Math.max(12, Math.min(18, presentation.height * 0.030))
                color: "#16281d"
            }
            Text {
                width: parent.width; wrapMode: Text.WordWrap
                text: "•  " + t("Original Breeze theme, with the Clover logo in the menus.",
                                "Tema Breeze original, com o logo Clover nos menus.")
                font.family: zillaRegular.name
                font.pixelSize: Math.max(12, Math.min(18, presentation.height * 0.030))
                color: "#16281d"
            }
            Text {
                width: parent.width; wrapMode: Text.WordWrap
                text: "•  " + t("Discover store: APT, signed Clover repository and optional Flatpak.",
                                "Loja Discover: APT, repositório Clover assinado e Flatpak opcional.")
                font.family: zillaRegular.name
                font.pixelSize: Math.max(12, Math.min(18, presentation.height * 0.030))
                color: "#16281d"
            }
            Text {
                width: parent.width; wrapMode: Text.WordWrap
                text: "•  " + t("Audio volume applet working with PipeWire and WirePlumber.",
                                "Controle de volume do Plasma funcionando com PipeWire e WirePlumber.")
                font.family: zillaRegular.name
                font.pixelSize: Math.max(12, Math.min(18, presentation.height * 0.030))
                color: "#16281d"
            }
        }
    }

    // --- 4. Central Clover e ferramentas ---
    Slide {
        x: 0; y: 0
        width: presentation.width; height: presentation.height
        Rectangle { anchors.fill: parent; color: "#eef5ef" }
        Column {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: parent.top
            anchors.topMargin: Math.max(10, parent.height * 0.05)
            width: Math.min(parent.width * 0.86, 760)
            spacing: Math.max(5, parent.height * 0.018)
            Image {
                anchors.horizontalCenter: parent.horizontalCenter
                width: Math.min(parent.width * 0.34, 250)
                height: width * 0.427
                source: "clovertextlogo.png"
                fillMode: Image.PreserveAspectFit
                smooth: true
            }
            Text {
                width: parent.width
                text: t("Clover Control Center", "Central Clover")
                font.family: zillaBold.name
                font.bold: true
                font.pixelSize: Math.max(18, Math.min(28, presentation.height * 0.052))
                color: "#143524"
                wrapMode: Text.WordWrap
            }
            Text {
                width: parent.width; wrapMode: Text.WordWrap
                text: "•  " + t("Drivers, firmware, apps, themes and maintenance in one place.",
                                "Drivers, firmware, apps, temas e manutenção em um só lugar.")
                font.family: zillaRegular.name
                font.pixelSize: Math.max(12, Math.min(18, presentation.height * 0.030))
                color: "#16281d"
            }
            Text {
                width: parent.width; wrapMode: Text.WordWrap
                text: "•  " + t("Safe updates with backup and rollback (clover-backup, clover-migrate).",
                                "Atualização segura com backup e rollback (clover-backup, clover-migrate).")
                font.family: zillaRegular.name
                font.pixelSize: Math.max(12, Math.min(18, presentation.height * 0.030))
                color: "#16281d"
            }
            Text {
                width: parent.width; wrapMode: Text.WordWrap
                text: "•  " + t("Brazilian Portuguese and neutral English: choose on first run.",
                                "Português do Brasil e inglês neutro: você escolhe na primeira execução.")
                font.family: zillaRegular.name
                font.pixelSize: Math.max(12, Math.min(18, presentation.height * 0.030))
                color: "#16281d"
            }
            Text {
                width: parent.width; wrapMode: Text.WordWrap
                text: "•  " + t("Help, rescue and diagnosis made to solve problems without the terminal.",
                                "Ajuda, resgate e diagnóstico feitos para resolver sem terminal.")
                font.family: zillaRegular.name
                font.pixelSize: Math.max(12, Math.min(18, presentation.height * 0.030))
                color: "#16281d"
            }
        }
    }

    // --- 5. PCs antigos e notebooks atuais ---
    Slide {
        x: 0; y: 0
        width: presentation.width; height: presentation.height
        Rectangle { anchors.fill: parent; color: "#eef5ef" }
        Column {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: parent.top
            anchors.topMargin: Math.max(10, parent.height * 0.05)
            width: Math.min(parent.width * 0.86, 760)
            spacing: Math.max(5, parent.height * 0.018)
            Image {
                anchors.horizontalCenter: parent.horizontalCenter
                width: Math.min(parent.width * 0.34, 250)
                height: width * 0.427
                source: "clovertextlogo.png"
                fillMode: Image.PreserveAspectFit
                smooth: true
            }
            Text {
                width: parent.width
                text: t("For older PCs and current laptops", "Para PCs antigos e notebooks atuais")
                font.family: zillaBold.name
                font.bold: true
                font.pixelSize: Math.max(18, Math.min(28, presentation.height * 0.052))
                color: "#143524"
                wrapMode: Text.WordWrap
            }
            Text {
                width: parent.width; wrapMode: Text.WordWrap
                text: "•  " + t("zram with lz4 (75% of RAM), Devuan Testing semi-rolling (no version pin).",
                                "zram com lz4 (75% da RAM), Devuan Testing semi-rolling (sem versão fixa).")
                font.family: zillaRegular.name
                font.pixelSize: Math.max(12, Math.min(18, presentation.height * 0.030))
                color: "#16281d"
            }
            Text {
                width: parent.width; wrapMode: Text.WordWrap
                text: "•  " + t("Intel/AMD microcode and MediaTek, Realtek, Intel and Broadcom firmware.",
                                "Microcódigo Intel/AMD e firmware MediaTek, Realtek, Intel e Broadcom.")
                font.family: zillaRegular.name
                font.pixelSize: Math.max(12, Math.min(18, presentation.height * 0.030))
                color: "#16281d"
            }
            Text {
                width: parent.width; wrapMode: Text.WordWrap
                text: "•  " + t("MacBook support (applespi, bcm5974, hid-apple, apple-gmux).",
                                "Suporte a MacBooks (applespi, bcm5974, hid-apple, apple-gmux).")
                font.family: zillaRegular.name
                font.pixelSize: Math.max(12, Math.min(18, presentation.height * 0.030))
                color: "#16281d"
            }
            Text {
                width: parent.width; wrapMode: Text.WordWrap
                text: "•  " + t("BIOS or UEFI installation, with GRUB configured for both modes.",
                                "Instalação em BIOS ou UEFI, com GRUB configurado para os dois modos.")
                font.family: zillaRegular.name
                font.pixelSize: Math.max(12, Math.min(18, presentation.height * 0.030))
                color: "#16281d"
            }
        }
    }

    // --- 6. Fechamento ---
    Slide {
        x: 0; y: 0
        width: presentation.width; height: presentation.height
        Rectangle { anchors.fill: parent; color: "#eef5ef" }
        Column {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.verticalCenter: parent.verticalCenter
            width: Math.min(parent.width * 0.86, 760)
            spacing: Math.max(6, parent.height * 0.022)
            Text {
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                text: t("Ready for everyday use", "Pronta para o dia a dia")
                font.family: zillaBold.name
                font.bold: true
                font.pixelSize: Math.max(18, Math.min(30, presentation.height * 0.055))
                color: "#143524"
                wrapMode: Text.WordWrap
            }
            Text {
                width: parent.width; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap
                text: t("Signed APT repository with +clover1 packages (nano, fastfetch, htop, tmux, tree).",
                        "Repositório APT assinado com pacotes +clover1 (nano, fastfetch, htop, tmux, tree).")
                font.family: zillaRegular.name
                font.pixelSize: Math.max(12, Math.min(18, presentation.height * 0.030))
                color: "#16281d"
            }
            Text {
                width: parent.width; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap
                text: t("Upgrade without reinstalling, and a backup of your home folder.",
                        "Atualização sem reinstalar e backup da sua pasta pessoal.")
                font.family: zillaRegular.name
                font.pixelSize: Math.max(12, Math.min(18, presentation.height * 0.030))
                color: "#16281d"
            }
            Image {
                anchors.horizontalCenter: parent.horizontalCenter
                width: Math.min(parent.width * 0.46, 360)
                height: width * 0.427
                source: "clovertextlogo.png"
                fillMode: Image.PreserveAspectFit
                smooth: true
            }
            Text {
                width: parent.width; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap
                text: t("Thank you for choosing freedom.", "Obrigado por escolher a liberdade.")
                font.family: zillaItalic.name
                font.italic: true
                font.pixelSize: Math.max(13, Math.min(20, presentation.height * 0.034))
                color: "#2f7d3a"
            }
        }
    }
}
