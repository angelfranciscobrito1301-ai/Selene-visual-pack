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

    Process {
        id: cava
        running: true
        command: ["bash", "-c",
            "command -v cava >/dev/null 2>&1 || exit 0; " +
            "while true; do " +
            "while [ -f \"${XDG_RUNTIME_DIR:-/tmp}/selene-modo-juego\" ]; do sleep 2; done; " +
            "printf '[general]\\nbars=48\\nframerate=20\\n[output]\\nmethod=raw\\nraw_target=/dev/stdout\\ndata_format=ascii\\nascii_max_range=100\\n' > /tmp/selene-cava.conf; " +
            "cava -p /tmp/selene-cava.conf; sleep 1; done"]
        stdout: SplitParser {
            splitMarker: "\n"
            onRead: data => {
                var v = data.trim().split(";").filter(x => x !== "").map(x => parseFloat(x) || 0)
                if (v.length > 0) {
                    viz.valores = v
                    viz.hayAudio = v.some(x => x > 2)
                }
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
