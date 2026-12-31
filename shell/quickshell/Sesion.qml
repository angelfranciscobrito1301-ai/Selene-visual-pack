import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Io

// Menu de sesion Selene v3.25: bloquear, cerrar sesion, suspender,
// reiniciar y apagar. Flechas arriba/abajo + Enter, resaltado al
// pasar el mouse. Idea adaptada del menu de sesion de
// arch-rice-dotfiles (GodGMN, licencia MIT,
// https://github.com/GodGMN/arch-rice-dotfiles); codigo propio.
// Se abre desde el boton de encendido de la barra (extremo derecho).
// Textos ES/PT/EN segun el idioma del sistema. Apagar, reiniciar y
// cerrar sesion piden confirmacion; suspender es inmediato.
// Sin contrasena en sesion normal (systemctl/logind lo permite al
// usuario activo), igual en el live y en el sistema instalado.
PanelWindow {
    id: ventana
    property bool abierto: false
    property string confirmando: ""
    property int seleccionado: 0
    readonly property var acciones: ["bloquear", "salir", "suspender",
                                     "reiniciar", "apagar"]

    readonly property string idioma: {
        var loc = Qt.locale().name.toLowerCase()
        if (loc.startsWith("pt")) return "pt"
        if (loc.startsWith("en")) return "en"
        return "es"
    }
    readonly property var textos: ({
        es: { titulo: "Sesión", bloquear: "Bloquear", salir: "Cerrar sesión", suspender: "Suspender",
              reiniciar: "Reiniciar", apagar: "Apagar", cancelar: "Cancelar",
              seguro: "¿Seguro?", aviso: "Guarda tu trabajo antes de continuar." },
        pt: { titulo: "Sessão", bloquear: "Bloquear", salir: "Encerrar sessão", suspender: "Suspender",
              reiniciar: "Reiniciar", apagar: "Desligar", cancelar: "Cancelar",
              seguro: "Tem certeza?", aviso: "Salve seu trabalho antes de continuar." },
        en: { titulo: "Session", bloquear: "Lock", salir: "Log out", suspender: "Suspend",
              reiniciar: "Restart", apagar: "Shut down", cancelar: "Cancel",
              seguro: "Are you sure?", aviso: "Save your work before continuing." }
    })[idioma]

    function toggle() { abierto = !abierto; confirmando = ""; seleccionado = 0 }
    function ejecutar(accion) {
        abierto = false
        confirmando = ""
        var cmd = accion === "bloquear" ? "hyprlock"
            : accion === "salir" ? "hyprctl dispatch 'hl.dsp.exit()'"
            : accion === "suspender" ? "systemctl suspend"
            : accion === "reiniciar" ? "systemctl reboot"
            : "systemctl poweroff"
        // Si falla, aviso visible: ningun boton muere en silencio.
        Quickshell.execDetached(["bash", "-c",
            cmd + " || notify-send -u critical 'Selene OS' 'No se pudo completar la accion de sesion.'"])
    }
    function pedir(accion) {
        if (accion === "suspender" || accion === "bloquear") ejecutar(accion)
        else confirmando = accion
    }

    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"
    visible: abierto
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "selene-sesion"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    exclusiveZone: 0

    MouseArea { anchors.fill: parent; onClicked: ventana.toggle() }

    Rectangle {
        anchors { top: parent.top; right: parent.right }
        anchors.topMargin: 50
        anchors.rightMargin: 12
        width: 300
        height: ventana.confirmando === "" ? 392 : 250
        radius: Theme.radio + 8
        color: Theme.panel
        border.color: Theme.borde; border.width: 1
        Cristal {}
        MouseArea { anchors.fill: parent } // no cerrar al tocar el panel
        Item {
            anchors.fill: parent
            focus: ventana.abierto
            Keys.onEscapePressed: ventana.toggle()
            Keys.onDownPressed: ventana.seleccionado =
                Math.min(ventana.acciones.length - 1, ventana.seleccionado + 1)
            Keys.onUpPressed: ventana.seleccionado =
                Math.max(0, ventana.seleccionado - 1)
            Keys.onReturnPressed: {
                if (ventana.confirmando !== "")
                    ventana.ejecutar(ventana.confirmando)
                else
                    ventana.pedir(ventana.acciones[ventana.seleccionado])
            }
        }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 18
            spacing: 10
            visible: ventana.confirmando === ""

            RowLayout {
                Layout.fillWidth: true
                Text {
                    text: ventana.textos.titulo
                color: Theme.texto
                    font { family: Theme.fuente; pixelSize: 20; bold: true }
                }
                Item { Layout.fillWidth: true }
                CerrarBoton { onCerrar: ventana.toggle() }
            }
            Repeater {
                model: [
                    { accion: "bloquear",  icono: "\uf033e", etiqueta: ventana.textos.bloquear },
                    { accion: "salir",     icono: "󰍃", etiqueta: ventana.textos.salir },
                    { accion: "suspender", icono: "󰤄", etiqueta: ventana.textos.suspender },
                    { accion: "reiniciar", icono: "󰜉", etiqueta: ventana.textos.reiniciar },
                    { accion: "apagar",    icono: "󰐥", etiqueta: ventana.textos.apagar }
                ]
                Rectangle {
                    required property var modelData
                    required property int index
                    readonly property bool resaltado:
                        ventana.seleccionado === index || raton.containsMouse
                    Layout.fillWidth: true; height: 52; radius: 14
                    color: resaltado
                        ? Qt.rgba(Theme.acento1.r, Theme.acento1.g,
                                  Theme.acento1.b, 0.35)
                        : Theme.panelSolido
                    border.color: modelData.accion === "apagar" || resaltado
                                  ? Theme.acento1 : Theme.borde
                    border.width: 1
                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 16
                        spacing: 14
                        Text {
                            text: modelData.icono
                            color: modelData.accion === "apagar"
                                   ? Theme.acento1 : Theme.acentoSuave
                            font { family: Theme.fuente; pixelSize: 22 }
                        }
                        Text {
                            text: modelData.etiqueta
                            color: Theme.texto
                            font { family: Theme.fuente; pixelSize: 16; bold: true }
                        }
                        Item { Layout.fillWidth: true }
                    }
                    MouseArea {
                        id: raton
                        anchors.fill: parent
                        hoverEnabled: true
                        onEntered: ventana.seleccionado = index
                        onClicked: ventana.pedir(modelData.accion)
                    }
                }
            }
            Item { Layout.fillHeight: true }
        }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 18
            spacing: 12
            visible: ventana.confirmando !== ""

            Text {
                text: ventana.textos.seguro
                color: Theme.texto
                font { family: Theme.fuente; pixelSize: 20; bold: true }
            }
            Text {
                Layout.fillWidth: true
                wrapMode: Text.Wrap
                text: ventana.textos.aviso
                color: Theme.textoSuave
                font { family: Theme.fuente; pixelSize: 13 }
            }
            Item { Layout.fillHeight: true }
            RowLayout {
                spacing: 10
                Rectangle {
                    Layout.fillWidth: true; height: 48; radius: 14
                    color: Theme.panelSolido
                    border.color: Theme.borde; border.width: 1
                    Text {
                        anchors.centerIn: parent
                        text: ventana.textos.cancelar
                        color: Theme.textoSuave
                        font { family: Theme.fuente; pixelSize: 15; bold: true }
                    }
                    MouseArea {
                        anchors.fill: parent
                        onClicked: ventana.confirmando = ""
                    }
                }
                Rectangle {
                    Layout.fillWidth: true; height: 48; radius: 14
                    color: Theme.acento1
                    Text {
                        anchors.centerIn: parent
                        text: ventana.confirmando === "apagar" ? ventana.textos.apagar
                            : ventana.confirmando === "reiniciar" ? ventana.textos.reiniciar
                            : ventana.textos.salir
                        color: Theme.texto
                        font { family: Theme.fuente; pixelSize: 15; bold: true }
                    }
                    MouseArea {
                        anchors.fill: parent
                        onClicked: ventana.ejecutar(ventana.confirmando)
                    }
                }
            }
        }
    }
}
