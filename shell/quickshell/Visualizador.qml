import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Io

// Visualizador de audio Selene abajo: barras reales desde cava si esta
// instalado; si cava no existe o no hay audio, no se muestra nada.
// En Modo Juego el proceso se detiene desde modo-juego.sh (pkill cava)
// para que ningun efecto cueste FPS.
// Barras fijas (48) que solo cambian de altura: recrear objetos a
// 30 fps hacia crecer la RAM en VM sin GPU (hallazgo 2026-12-24).
// v3.29 rendimiento: cava a 12 fps (antes 20) y silencio sin gasto.
// 1 ene 2027 (Angel): a veces habia DOS cava y consumo disparado.
// Causa probable: el bucle bash anterior podia dejar cava huerfano
// al apagar el Process en silencio o reiniciar la shell, y el
// reintento levantaba otro. Ahora manda selene-cava.sh: flock de
// instancia unica, mata huerfanos de la version anterior, no
// arranca cava sin audio en reproduccion, lo apaga tras 6 s de
// silencio o en Modo Juego, y lo limita (8 fps, nice, RSS 96 MiB).
// QML ya no mata ni relanza el Process: solo pinta lo que llega.
PanelWindow {
    WlrLayershell.layer: WlrLayer.Bottom
    id: viz
    anchors { bottom: true; left: true; right: true }
    margins { bottom: 8; left: 110; right: 330 }
    implicitHeight: 64
    color: "transparent"
    exclusiveZone: 0
    visible: hayAudio

    property bool hayAudio: false
    property var valores: []
    property int sinDatosSeg: 0

    Process {
        id: cava
        running: true
        command: ["bash", Quickshell.env("HOME") + "/.config/hypr/selene-cava.sh"]
        stdout: SplitParser {
            splitMarker: "\n"
            onRead: data => {
                if (data.trim() === "__SELENE_JUEGO__") {
                    viz.hayAudio = false
                    viz.valores = []
                    return
                }
                var v = data.trim().split(";").filter(x => x !== "").map(x => parseFloat(x) || 0)
                if (v.length > 0) {
                    viz.sinDatosSeg = 0
                    viz.hayAudio = v.some(x => x > 2)
                    if (viz.hayAudio)
                        viz.valores = v
                    else
                        viz.valores = []
                }
            }
        }
    }

    // Solo oculta las barras si el supervisor deja de mandar datos;
    // nunca mata ni relanza el proceso (eso creaba duplicados).
    Timer {
        interval: 1000; running: true; repeat: true
        onTriggered: {
            if (viz.hayAudio && ++viz.sinDatosSeg >= 3) {
                viz.hayAudio = false
                viz.valores = []
                viz.sinDatosSeg = 0
            }
        }
    }

    Row {
        anchors.bottom: parent.bottom
        anchors.horizontalCenter: parent.horizontalCenter
        spacing: 4
        Repeater {
            model: 48
            Rectangle {
                required property int index
                width: 10
                height: 4 + (viz.valores[index] || 0) * 0.56
                radius: 5
                anchors.bottom: parent.bottom
                color: Theme.acento1
                opacity: 0.55 + (viz.valores[index] || 0) / 220
            }
        }
    }
}
