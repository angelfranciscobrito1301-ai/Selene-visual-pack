import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Notifications

// Notificaciones Selene v3.25: tarjetas arriba a la derecha y centro
// de notificaciones (campana de la barra o qs ipc call selene
// notificaciones) con historial de la sesion, no molestar, limpiar
// todo y boton "Lanzar un aviso" de prueba. Sin daemon externo:
// Quickshell escucha el bus de notificaciones.
// Idea adaptada del centro de notificaciones de arch-rice-dotfiles
// (GodGMN, licencia MIT, https://github.com/GodGMN/arch-rice-dotfiles);
// codigo propio de Selene, sin copiar sus archivos.
PanelWindow {
    id: ventana
    property bool abierto: false
    property bool noMolestar: false
    property var historial: []

    readonly property string idioma: {
        var loc = Qt.locale().name.toLowerCase()
        if (loc.startsWith("pt")) return "pt"
        if (loc.startsWith("en")) return "en"
        return "es"
    }
    readonly property var textos: ({
        es: { titulo: "Notificaciones", vacio: "Sin notificaciones todavia.",
              limpiar: "Limpiar todo", noMolestar: "No molestar",
              lanzar: "Lanzar un aviso",
              pruebaTitulo: "Aviso de prueba",
              pruebaCuerpo: "Asi se ven las notificaciones en Selene OS." },
        pt: { titulo: "Notificações", vacio: "Sem notificações ainda.",
              limpiar: "Limpar tudo", noMolestar: "Não perturbe",
              lanzar: "Enviar um aviso",
              pruebaTitulo: "Aviso de teste",
              pruebaCuerpo: "É assim que as notificações aparecem no Selene OS." },
        en: { titulo: "Notifications", vacio: "No notifications yet.",
              limpiar: "Clear all", noMolestar: "Do not disturb",
              lanzar: "Send a test notice",
              pruebaTitulo: "Test notice",
              pruebaCuerpo: "This is how notifications look on Selene OS." }
    })[idioma]

    function toggle() { abierto = !abierto }
    function lanzarAviso() {
        Quickshell.execDetached(["notify-send", "-a", "Selene OS",
            ventana.textos.pruebaTitulo, ventana.textos.pruebaCuerpo])
    }
    function registrar(n) {
        var copia = historial.slice()
        copia.unshift({
            app: n.appName !== "" ? n.appName : "Selene OS",
            titulo: n.summary,
            cuerpo: n.body,
            hora: Qt.formatDateTime(new Date(), "hh:mm")
        })
        historial = copia.slice(0, 30)
    }

    anchors { top: true; right: true }
    margins { top: 52; right: 14 }
    implicitWidth: 360
    implicitHeight: Math.max(1, abierto ? centro.implicitHeight
                                        : columna.implicitHeight)
    color: "transparent"
    visible: abierto || (!noMolestar
             && servidor.trackedNotifications.values.length > 0)
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "selene-notificaciones"
    exclusiveZone: 0

    NotificationServer {
        id: servidor
        keepOnReload: false
        onNotification: n => { n.tracked = true; ventana.registrar(n) }
    }

    // Tarjetas emergentes
    Column {
        id: columna
        visible: !ventana.abierto
        width: parent.width
        spacing: 8
        Repeater {
            model: servidor.trackedNotifications
            Rectangle {
                required property var modelData
                width: columna.width
                implicitHeight: contenido.implicitHeight + 24
                radius: Theme.radio
                color: Theme.panel
                border.color: Theme.borde
                border.width: 1
                Cristal {}
                Timer {
                    interval: modelData.expireTimeout > 0 ? modelData.expireTimeout : 6000
                    running: true
                    onTriggered: modelData.expire()
                }
                Column {
                    id: contenido
                    anchors { left: parent.left; right: parent.right; top: parent.top; margins: 12 }
                    spacing: 4
                    Text {
                        text: modelData.appName !== "" ? modelData.appName : "Selene OS"
                        color: Theme.acentoSuave
                        font { family: Theme.fuente; pixelSize: 11; bold: true }
                    }
                    Text {
                        width: parent.width
                        text: modelData.summary
                        color: Theme.texto
                        wrapMode: Text.Wrap
                        font { family: Theme.fuente; pixelSize: 14; bold: true }
                    }
                    Text {
                        width: parent.width
                        visible: modelData.body !== ""
                        text: modelData.body
                        color: Theme.textoSuave
                        wrapMode: Text.Wrap
                        font { family: Theme.fuente; pixelSize: 12 }
                    }
                }
                MouseArea {
                    anchors.fill: parent
                    onClicked: modelData.dismiss()
                }
                CerrarBoton {
                    anchors { top: parent.top; right: parent.right; margins: 6 }
                    width: 26; height: 26; radius: 13
                    onCerrar: modelData.dismiss()
                }
            }
        }
    }

    // Centro de notificaciones: historial + no molestar + prueba
    Rectangle {
        id: centro
        visible: ventana.abierto
        width: parent.width
        implicitHeight: centroCol.implicitHeight + 28
        radius: Theme.radio + 8
        color: Theme.panel
        border.color: Theme.borde; border.width: 1
        Cristal {}
        ColumnLayout {
            id: centroCol
            anchors { left: parent.left; right: parent.right; top: parent.top }
            anchors.margins: 14
            spacing: 10

            RowLayout {
                Layout.fillWidth: true
                Text {
                    text: ventana.textos.titulo
                    color: Theme.texto
                    font { family: Theme.fuente; pixelSize: 18; bold: true }
                }
                Item { Layout.fillWidth: true }
                CerrarBoton { onCerrar: ventana.abierto = false }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 8
                Rectangle {
                    Layout.fillWidth: true; height: 40; radius: 12
                    color: ventana.noMolestar ? Theme.acento1 : Theme.panelSolido
                    border.color: Theme.borde; border.width: 1
                    Text {
                        anchors.centerIn: parent
                        text: ventana.textos.noMolestar
                        color: Theme.texto
                        font { family: Theme.fuente; pixelSize: 13; bold: true }
                    }
                    MouseArea {
                        anchors.fill: parent
                        onClicked: ventana.noMolestar = !ventana.noMolestar
                    }
                }
                Rectangle {
                    Layout.fillWidth: true; height: 40; radius: 12
                    color: Theme.panelSolido
                    border.color: Theme.borde; border.width: 1
                    Text {
                        anchors.centerIn: parent
                        text: ventana.textos.lanzar
                        color: Theme.texto
                        font { family: Theme.fuente; pixelSize: 13; bold: true }
                    }
                    MouseArea {
                        anchors.fill: parent
                        onClicked: ventana.lanzarAviso()
                    }
                }
            }

            Text {
                visible: ventana.historial.length === 0
                text: ventana.textos.vacio
                color: Theme.textoSuave
                font { family: Theme.fuente; pixelSize: 13 }
            }

            Repeater {
                model: ventana.historial
                Rectangle {
                    required property var modelData
                    Layout.fillWidth: true
                    implicitHeight: itemCol.implicitHeight + 20
                    radius: 12
                    color: Theme.panelSolido
                    border.color: Theme.borde; border.width: 1
                    Column {
                        id: itemCol
                        anchors { left: parent.left; right: parent.right
                                  top: parent.top; margins: 10 }
                        spacing: 2
                        Row {
                            width: parent.width
                            Text {
                                text: modelData.app
                                color: Theme.acentoSuave
                                font { family: Theme.fuente; pixelSize: 11; bold: true }
                            }
                            Text {
                                text: "  " + modelData.hora
                                color: Theme.textoSuave
                                font { family: Theme.fuente; pixelSize: 11 }
                            }
                        }
                        Text {
                            width: parent.width
                            text: modelData.titulo
                            color: Theme.texto
                            wrapMode: Text.Wrap
                            font { family: Theme.fuente; pixelSize: 14; bold: true }
                        }
                        Text {
                            width: parent.width
                            visible: modelData.cuerpo !== ""
                            text: modelData.cuerpo
                            color: Theme.textoSuave
                            wrapMode: Text.Wrap
                            font { family: Theme.fuente; pixelSize: 12 }
                        }
                    }
                }
            }

            Rectangle {
                visible: ventana.historial.length > 0
                Layout.fillWidth: true; height: 40; radius: 12
                color: Theme.panelSolido
                border.color: Theme.acento1; border.width: 1
                Text {
                    anchors.centerIn: parent
                    text: ventana.textos.limpiar
                    color: Theme.texto
                    font { family: Theme.fuente; pixelSize: 13; bold: true }
                }
                MouseArea {
                    anchors.fill: parent
                    onClicked: ventana.historial = []
                }
            }
        }
    }
}
