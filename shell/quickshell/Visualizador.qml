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
// v3.29 rendimiento: cava a 12 fps (antes 20) y si hay silencio
// 6 s el proceso se apaga y reintenta cada 15 s: en reposo no
// gasta CPU ni calienta; con musica sigue continuo.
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
    property int silencioSeg: 0

    Process {
        id: cava
        running: true
        command: ["bash", "-c",
            "command -v cava >/dev/null 2>&1 || exit 0; " +
            "while true; do " +
            "while [ -f \"${XDG_RUNTIME_DIR:-/tmp}/selene-modo-juego\" ]; do sleep 2; done; " +
            "printf '[general]\\nbars=48\\nframerate=12\\n[output]\\nmethod=raw\\nraw_target=/dev/stdout\\ndata_format=ascii\\nascii_max_range=100\\n' > /tmp/selene-cava.conf; " +
            "cava -p /tmp/selene-cava.conf; sleep 1; done"]
        stdout: SplitParser {
            splitMarker: "\n"
            onRead: data => {
                var v = data.trim().split(";").filter(x => x !== "").map(x => parseFloat(x) || 0)
                if (v.length > 0) {
                    viz.hayAudio = v.some(x => x > 2)
                    if (viz.hayAudio) {
                        viz.silencioSeg = 0
                        viz.valores = v
                    }
                }
            }
        }
    }

    Timer {
        interval: 1000; running: true; repeat: true
        onTriggered: {
            if (cava.running && !viz.hayAudio) {
                viz.silencioSeg++
                if (viz.silencioSeg >= 6) {
                    cava.running = false
                    viz.silencioSeg = 0
                    reintento.restart()
                }
            }
        }
    }
    Timer { id: reintento; interval: 15000
            onTriggered: cava.running = true }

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
