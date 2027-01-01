import QtQuick
import Quickshell
import Quickshell.Wayland

// Bienvenida de Selene: se abre en el primer arranque y desde el dock.
// Principiante: guia de comandos, apps listas y actualizaciones.
// Gamer: jugar, rendimiento y driver en lenguaje simple.
// Sin publicidad, sin cifras sin medir, sin pedir datos. Sin internet
// todo funciona salvo actualizaciones, y la tarjeta lo dice.
PanelWindow {
    id: ventana
    property bool abierto: false
    property bool maximizado: false
    property string perfil: "principiante"
    function toggle() { abierto = !abierto }
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"
    visible: abierto
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "selene-bienvenida"
    exclusiveZone: 0

    MouseArea { anchors.fill: parent; onClicked: ventana.abierto = false }
    Rectangle {
        anchors.centerIn: parent
        width: ventana.maximizado ? parent.width - 36 : Math.min(720, parent.width - 36)
        height: ventana.maximizado ? parent.height - 36 : Math.min(520, parent.height - 36)
        radius: ventana.maximizado ? 0 : Theme.radio + 8
        color: Theme.panel
        border.color: Theme.borde; border.width: 1
        Cristal {}
        MouseArea { anchors.fill: parent }
        // Trio propio fijo: panel Selene, no cliente Hyprland.
        // Minimizar oculta conservando estado (categoria/busqueda,
        // perfil o datos del cortafuegos); se reabre desde su icono.
        BotonesPanel {
            anchors { top: parent.top; right: parent.right; margins: 16 }
            z: 2
            onCerrar: ventana.abierto = false
            onMinimizar: ventana.abierto = false
            onMaximizar: ventana.maximizado = !ventana.maximizado
        }
        Column {
            anchors.fill: parent; anchors.margins: 28; spacing: 16
            Text {
                text: "Bienvenido a Selene OS"
                color: Theme.texto
                font { family: Theme.fuente; pixelSize: 28; bold: true }
            }
            Text {
                text: "gamer · ligera · hermosa"
                color: Theme.acentoSuave
                font { family: Theme.fuente; pixelSize: 14 }
            }
            Row {
                spacing: 10
                Repeater {
                    model: [{ id: "principiante", nombre: "Principiante" },
                            { id: "gamer", nombre: "Gamer" }]
                    Rectangle {
                        required property var modelData
                        width: 160; height: 40; radius: Theme.radio
                        color: ventana.perfil === modelData.id ? Theme.acento2 : Theme.panelSolido
                        Text {
                            anchors.centerIn: parent
                            text: modelData.nombre
                            color: Theme.texto
                            font { family: Theme.fuente; pixelSize: 14; bold: true }
                        }
                        MouseArea {
                            anchors.fill: parent
                            onClicked: ventana.perfil = modelData.id
                        }
                    }
                }
            }
            Grid {
                columns: 2; spacing: 12
                Repeater {
                    model: ventana.perfil === "principiante" ? [
                        { t: "Guía de comandos", d: "Aprende los comandos básicos, sin internet.", c: "xdg-open ~/.config/selene/guia-comandos.html" },
                        { t: "Tus aplicaciones", d: "Firefox, oficina, video y más, ya instaladas.", c: "qs ipc call selene lanzador" },
                        { t: "Actualizar el sistema", d: "Necesita internet. Tú decides cuándo.", c: "kitty -e sudo pacman -Syu" },
                        { t: "Cambiar el tema", d: "Selene, Gris, Verde o colores de tu fondo.", c: "kitty -e bash ~/.config/selene/theme/cambiar-tema.sh lista" }
                    ] : [
                        { t: "A jugar", d: "Steam y Proton listos para tus juegos.", c: "steam" },
                        { t: "Modo Juego", d: "SUPER+G apaga los efectos: ningún efecto te quita FPS. Toca para alternarlo.", c: "bash ~/.config/hypr/modo-juego.sh" },
                        { t: "Tu tarjeta gráfica", d: "El driver se eligió según tu equipo.", c: "kitty -e glxinfo -B" },
                        { t: "Actualizar el sistema", d: "Necesita internet. Tú decides cuándo.", c: "kitty -e sudo pacman -Syu" }
                    ]
                    Rectangle {
                        required property var modelData
                        width: 320; height: 104; radius: Theme.radio
                        color: Theme.panelSolido
                        border.color: raton.containsMouse ? Theme.acento1 : Theme.borde
                        border.width: 1
                        Column {
                            anchors.fill: parent; anchors.margins: 14; spacing: 6
                            Text {
                                text: modelData.t
                                color: Theme.texto
                                font { family: Theme.fuente; pixelSize: 16; bold: true }
                            }
                            Text {
                                width: parent.width
                                text: modelData.d
                                color: Theme.textoSuave
                                wrapMode: Text.Wrap
                                font { family: Theme.fuente; pixelSize: 12 }
                            }
                        }
                        MouseArea {
                            id: raton
                            anchors.fill: parent; hoverEnabled: true
                            onClicked: { ventana.abierto = false; Quickshell.execDetached(["bash", "-c", modelData.c]) }
                        }
                    }
                }
            }
            Text {
                text: "Selene OS — creado por Angel Brito y Jeanpiero Martínez"
                color: Theme.textoSuave
                font { family: Theme.fuente; pixelSize: 13 }
            }
            Text {
                text: "Cerrar"
                color: Theme.acentoSuave
                font { family: Theme.fuente; pixelSize: 14; underline: true }
                MouseArea {
                    anchors.fill: parent
                    onClicked: ventana.abierto = false
                }
            }
        }
    }
}
