import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Io

// Reproductor de musica de Selene, a la izquierda como en la referencia:
// cancion actual real (playerctl) y controles anterior/pausa/siguiente.
// Sin musica sonando, se oculta. Las barras que se mueven con la musica
// son el Visualizador de abajo.
PanelWindow {
    WlrLayershell.layer: WlrLayer.Bottom
    id: ventana
    anchors { left: true; bottom: true }
    margins { left: 92; bottom: 90 }
    implicitWidth: 300
    implicitHeight: 96
    color: "transparent"
    visible: titulo !== "" && !oculto
    exclusiveZone: 0

    property string titulo: ""
    property string artista: ""
    property string estado: ""
    property bool oculto: false
    onTituloChanged: oculto = false

    Process {
        id: lector
        command: ["playerctl", "metadata", "--format",
            "{{status}}\t{{artist}}\t{{title}}"]
        stdout: StdioCollector {
            onStreamFinished: {
                var p = text.trim().split("\t")
                if (p.length >= 3) {
                    ventana.estado = p[0]
                    ventana.artista = p[1]
                    ventana.titulo = p[2]
                } else {
                    ventana.titulo = ""
                }
            }
        }
    }
    Timer {
        interval: 3000; running: true; repeat: true; triggeredOnStart: true
        onTriggered: if (!lector.running) lector.running = true
    }

    Rectangle {
        anchors.fill: parent
        radius: Theme.radio
        color: Theme.panel
        border.color: Theme.borde; border.width: 1
        Cristal {}
        Column {
            anchors.fill: parent; anchors.margins: 14; spacing: 4
            Row {
                width: parent.width
                spacing: 8
                Text {
                    width: parent.width - 40
                    text: ventana.titulo
                color: Theme.texto
                    elide: Text.ElideRight
                    font { family: Theme.fuente; pixelSize: 15; bold: true }
                }
                CerrarBoton {
                    width: 26; height: 26; radius: 13
                    onCerrar: ventana.oculto = true
                }
            }
            Text {
                width: parent.width
                text: ventana.artista
                color: Theme.textoSuave
                elide: Text.ElideRight
                font { family: Theme.fuente; pixelSize: 12 }
            }
            Row {
                spacing: 18
                Repeater {
                    model: [
                        { s: "⏮ Anterior", c: "playerctl previous" },
                        { s: ventana.estado === "Playing" ? "⏸ Pausa" : "▶ Play", c: "playerctl play-pause" },
                        { s: "Siguiente ⏭", c: "playerctl next" }
                    ]
                    Text {
                        required property var modelData
                        text: modelData.s
                        color: Theme.acentoSuave
                        font { family: Theme.fuente; pixelSize: 13; bold: true }
                        MouseArea {
                            anchors.fill: parent
                            onClicked: Quickshell.execDetached(["bash", "-c", modelData.c])
                        }
                    }
                }
            }
        }
    }
}
