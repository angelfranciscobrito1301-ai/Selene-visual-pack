import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Io

// Dashboard basico Selene: fecha, Modo Juego y energia.
// Se abre con Ajustes en la barra/dock/menu (v3.3).
PanelWindow {
    WlrLayershell.layer: WlrLayer.Top
    id: dash
    visible: false
    anchors { top: true; right: true }
    margins { top: 50; right: 12 }
    implicitWidth: 300
    implicitHeight: 480
    color: "transparent"

    function toggle() { visible = !visible; confirmandoApagar = false }
    property bool confirmandoApagar: false
    signal bienvenidaClicked()
    signal widgetsClicked()
    signal controlesClicked()

    Process { id: proc }

    Rectangle {
        anchors.fill: parent
        radius: Theme.radio
        color: Theme.panel
        border.color: Theme.borde
        border.width: 1
        Cristal {}

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 16
            spacing: 12

            RowLayout {
                Layout.fillWidth: true
                Text {
                    text: "Selene OS"
                color: Theme.acento1
                font.family: Theme.fuente; font.pixelSize: 20; font.bold: true
            }
                Item { Layout.fillWidth: true }
                CerrarBoton { onCerrar: dash.visible = false }
            }
            Text {
                id: fecha
                color: Theme.textoSuave
                font.family: Theme.fuente; font.pixelSize: 13
                Timer {
                    interval: 60000; running: true; repeat: true; triggeredOnStart: true
                    onTriggered: fecha.text = Qt.formatDateTime(new Date(), "dddd dd 'de' MMMM")
                }
            }

            // Boton Modo Juego
            Rectangle {
                Layout.fillWidth: true; height: 40; radius: 10
                color: Theme.acento2
                Text {
                    anchors.centerIn: parent
                    text: "󰊗  Modo Juego (SUPER+G)"
                    color: Theme.texto
                    font.family: Theme.fuente; font.pixelSize: 13; font.bold: true
                }
                MouseArea {
                    anchors.fill: parent
                    onClicked: proc.exec(["bash", "-c", "bash ~/.config/hypr/modo-juego.sh"])
                }
            }

            // Selector de tema: Selene / Gris / Verde (cambia colores y fondo)
            Text {
                text: "Tema"
                color: Theme.textoSuave
                font.family: Theme.fuente; font.pixelSize: 12
            }
            RowLayout {
                spacing: 10
                Repeater {
                    model: [
                        { etiqueta: "Selene", id: "selene", punto: "#ff5fa2" },
                        { etiqueta: "Gris", id: "gris", punto: "#e8ebf0" },
                        { etiqueta: "Verde", id: "verde", punto: "#39ff8e" }
                    ]
                    Rectangle {
                        required property var modelData
                        Layout.fillWidth: true; height: 36; radius: 10
                        color: "transparent"
                        border.color: Theme.borde
                        RowLayout {
                            anchors.centerIn: parent
                            spacing: 6
                            Rectangle {
                                width: 10; height: 10; radius: 5
                                color: modelData.punto
                            }
                            Text {
                                text: modelData.etiqueta
                                color: Theme.texto
                                font.family: Theme.fuente; font.pixelSize: 12
                            }
                        }
                        MouseArea {
                            anchors.fill: parent
                            onClicked: proc.exec(["bash", "-c",
                                "bash ~/.config/selene/theme/cambiar-tema.sh " + modelData.id])
                        }
                    }
                }
            }

            RowLayout {
                spacing: 10
                Repeater {
                    model: [
                        { etiqueta: "Bloquear", cmd: "hyprlock" },
                        { etiqueta: "Suspender", cmd: "systemctl suspend" },
                        { etiqueta: "Apagar", cmd: "systemctl poweroff" }
                    ]
                    Rectangle {
                        required property var modelData
                        Layout.fillWidth: true; height: 36; radius: 10
                        color: "transparent"
                        border.color: Theme.borde
                        Text {
                            anchors.centerIn: parent
                            text: modelData.etiqueta
                            color: Theme.texto
                            font.family: Theme.fuente; font.pixelSize: 12
                        }
                        MouseArea {
                            anchors.fill: parent
                            onClicked: {
                                if (modelData.etiqueta === "Apagar" && !dash.confirmandoApagar) {
                                    dash.confirmandoApagar = true
                                } else {
                                    dash.confirmandoApagar = false
                                    proc.exec(["bash", "-c", modelData.cmd])
                                }
                            }
                        }
                    }
                }
            }
            RowLayout {
                spacing: 10
                Repeater {
                    model: [
                        { etiqueta: "Bienvenida", accion: "bienvenida" },
                        { etiqueta: "Widgets", accion: "widgets" },
                        { etiqueta: "Controles", accion: "controles" }
                    ]
                    Rectangle {
                        required property var modelData
                        Layout.fillWidth: true; height: 36; radius: 10
                        color: "transparent"
                        border.color: Theme.borde
                        Text {
                            anchors.centerIn: parent
                            text: modelData.etiqueta
                            color: Theme.texto
                            font.family: Theme.fuente; font.pixelSize: 12
                        }
                        MouseArea {
                            anchors.fill: parent
                            onClicked: {
                                dash.visible = false
                                if (modelData.accion === "bienvenida") dash.bienvenidaClicked()
                                else if (modelData.accion === "widgets") dash.widgetsClicked()
                                else dash.controlesClicked()
                            }
                        }
                    }
                }
            }
            Text {
                visible: dash.confirmandoApagar
                text: "¿Apagar ahora? Toca Apagar otra vez para confirmar."
                color: Theme.acento1
                font.family: Theme.fuente; font.pixelSize: 12
            }
            Item { Layout.fillHeight: true }
        }
    }
}
