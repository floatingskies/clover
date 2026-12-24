/* Clover GNU/Linux - slideshow do Calamares (slideshowAPI 2)
 * Chave obrigatoria em versoes novas do Calamares. Mostra so o logo do Clover
 * no fundo claro da barra lateral: sem imagens de slideshow e sem papel de parede.
 */
import QtQuick 2.0;
import calamares.slideshow 1.0;

Presentation
{
    id: presentation

    function onActivate() {
        presentation.currentSlide = 0;
    }

    function onLeave() {
    }

    Slide {
        Rectangle {
            anchors.fill: parent
            color: "#eef5ef"
        }
        Image {
            id: logo
            source: "clover-logo.png"
            width: 220
            height: 220
            fillMode: Image.PreserveAspectFit
            anchors.centerIn: parent
        }
    }
}
