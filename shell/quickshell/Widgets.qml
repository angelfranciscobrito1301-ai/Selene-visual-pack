import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Io

// Panel de widgets Selene arriba a la derecha: reloj grande, fecha,
// calendario del mes y medidores reales de RAM, CPU y temperatura.
// Datos reales del sistema (/proc y sensores), actualizados cada 2 s.
// Sin datos inventados: si no hay sensor de temperatura, se oculta.
PanelWindow {
    WlrLayershell.layer: WlrLayer.Top
    id: widgets
    anchors { top: true; right: true }
    margins { top: 52; right: 12 }
    implicitWidth: 292
    implicitHeight: 430
    color: "transparent"
    exclusiveZone: 0
    visible: false
    function toggle() { visible = !visible }

    property real ramPct: 0
    property real cpuPct: 0
    property real tempC: -1
    property string ramTexto: ""
    property string musica: ""

    Process {
        id: medidores
        command: ["bash", "-c",
            "awk '/MemTotal/{t=$2} /MemAvailable/{a=$2} END{printf \"%.0f %.1f %.1f\\n\", (t-a)*100/t, (t-a)/1048576, t/1048576}' /proc/meminfo; " +
            "read _ u1 n1 s1 i1 w1 q1 q2 q3 _ < /proc/stat; sleep 0.25; read _ u2 n2 s2 i2 w2 q1 q2 q3 _ < /proc/stat; " +
            "awk -v du=$((u2+n2+s2-u1-n1-s1)) -v dt=$((u2+n2+s2+i2+w2-u1-n1-s1-i1-w1)) 'BEGIN{printf \"%.0f\\n\", dt>0?du*100/dt:0}'; " +
            "for f in /sys/class/hwmon/hwmon*/temp*_input; do [ -r \"$f\" ] && awk '{printf \"%.0f\\n\", $1/1000}' \"$f\" && break; done; " +
            "playerctl metadata --format '{{artist}} - {{title}}' 2>/dev/null || true"]
        // StdioCollector entrega la salida completa: SplitParser sin
        // splitMarker entregaba linea a linea y el parseo de 4 lineas
        // nunca recibia CPU/temp/musica (fallo auditoria 28 dic).
        stdout: StdioCollector {
            onStreamFinished: {
                var lineas = text.trim().split("\n")
                if (lineas.length >= 1) {
                    var p = lineas[0].split(" ")
                    widgets.ramPct = parseFloat(p[0]) || 0
                    widgets.ramTexto = p[1] + " / " + p[2] + " GB"
                }
                if (lineas.length >= 2) widgets.cpuPct = parseFloat(lineas[1]) || 0
                widgets.tempC = lineas.length >= 3 && lineas[2].match(/^-?\d+$/) ? parseFloat(lineas[2]) : -1
                widgets.musica = lineas.length >= 4 ? lineas.slice(3).join(" ") : ""
            }
        }
    }
    Timer {
        interval: 3000; running: widgets.visible; repeat: true; triggeredOnStart: true
        onTriggered: if (widgets.visible && !medidores.running) medidores.running = true
    }

    Rectangle {
        anchors.fill: parent
        radius: Theme.radio
        color: Theme.panel
        border.color: Theme.borde
        border.width: 1
        Cristal {}
        CerrarBoton {
            anchors { top: parent.top; right: parent.right; margins: 12 }
            onCerrar: widgets.visible = false
        }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 16
            spacing: 8

            Text {
                id: hora
                color: Theme.texto
                font.family: Theme.fuente; font.pixelSize: 40; font.bold: true
                Timer {
                    interval: 5000; running: widgets.visible; repeat: true; triggeredOnStart: true
                    onTriggered: hora.text = Qt.formatDateTime(new Date(), "hh:mm")
                }
            }
            Text {
                id: fecha
                color: Theme.textoSuave
                font.family: Theme.fuente; font.pixelSize: 13
                Timer {
                    interval: 60000; running: widgets.visible; repeat: true; triggeredOnStart: true
                    onTriggered: fecha.text = Qt.formatDateTime(new Date(), "dddd dd 'de' MMMM")
                }
            }

            // Medidores circulares reales, en su propia fila bajo el calendario
            // (orden de Angel 2026-12-24: circulares, no barras, fuera del calendario)
            RowLayout {
                Layout.fillWidth: true
                spacing: 10
                Repeater {
                    model: [
                        { etiqueta: "RAM", pct: widgets.ramPct, texto: widgets.ramTexto },
                        { etiqueta: "CPU", pct: widgets.cpuPct, texto: Math.round(widgets.cpuPct) + "%" },
                        { etiqueta: "Temp", pct: Math.max(0, Math.min(100, widgets.tempC)), texto: Math.round(widgets.tempC) + "°C", ocultar: widgets.tempC < 0 }
                    ]
                    ColumnLayout {
                        required property var modelData
                        visible: !modelData.ocultar
                        spacing: 2
                        Canvas {
                            width: 72; height: 72
                            property real pct: Math.max(0, Math.min(100, modelData.pct))
                            onPctChanged: requestPaint()
                            onPaint: {
                                var ctx = getContext("2d")
                                ctx.clearRect(0, 0, width, height)
                                ctx.lineWidth = 7
                                ctx.strokeStyle = Theme.panelSolido
                                ctx.beginPath(); ctx.arc(36, 36, 30, 0, Math.PI * 2); ctx.stroke()
                                ctx.strokeStyle = Theme.acento1
                                ctx.lineCap = "round"
                                ctx.beginPath()
                                ctx.arc(36, 36, 30, -Math.PI / 2, -Math.PI / 2 + Math.PI * 2 * pct / 100)
                                ctx.stroke()
                            }
                            Text {
                                anchors.centerIn: parent
                                text: Math.round(parent.pct) + "%"
                                color: Theme.texto
                                font.family: Theme.fuente; font.pixelSize: 13; font.bold: true
                            }
                        }
                        Text {
                            Layout.alignment: Qt.AlignHCenter
                            text: modelData.etiqueta
                            color: Theme.textoSuave
                            font.family: Theme.fuente; font.pixelSize: 11
                        }
                        Text {
                            Layout.alignment: Qt.AlignHCenter
                            text: modelData.texto
                            color: Theme.texto
                            font.family: Theme.fuente; font.pixelSize: 10
                        }
                    }
                }
            }

            Text {
                visible: widgets.musica !== ""
                text: widgets.musica
                color: Theme.acentoSuave
                font.family: Theme.fuente; font.pixelSize: 12
                elide: Text.ElideRight
                Layout.fillWidth: true
            }
            Item { Layout.fillHeight: true }
        }
    }
}
