import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

// Procesos Selene v3.30: seccion en la barra superior para ver los
// procesos en segundo plano que mas consumen (CPU/RAM) y parar los
// que el usuario elija, con confirmacion. Solo procesos del propio
// usuario; los del sistema criticos (Hyprland, Quickshell, PipeWire,
// systemd, red, sesion...) se muestran marcados como protegidos y
// nunca se pueden parar desde aqui. La lista solo se refresca con
// el panel abierto (cada 3 s): cerrado no gasta nada.
PanelWindow {
    id: ventana
    property bool abierto: false
    property var lista: []
    property int confirmarPid: -1
    property string confirmarNombre: ""
    property string aviso: ""

    readonly property string idioma: {
        var loc = Qt.locale().name.toLowerCase()
        if (loc.startsWith("pt")) return "pt"
        if (loc.startsWith("en")) return "en"
        return "es"
    }
    readonly property var textos: ({
        es: { titulo: "Procesos en segundo plano",
              ayuda: "Los que mas consumen. Parar cierra ese programa.",
              parar: "Parar", protegido: "Sistema",
              confirmar: "¿Parar ", si: "Si, parar", no: "No",
              vacio: "Cargando procesos...",
              parado: "Proceso parado: ",
              fallo: "No se pudo parar: " },
        pt: { titulo: "Processos em segundo plano",
              ayuda: "Os que mais consomem. Parar fecha esse programa.",
              parar: "Parar", protegido: "Sistema",
              confirmar: "Parar ", si: "Sim, parar", no: "Não",
              vacio: "Carregando processos...",
              parado: "Processo parado: ",
              fallo: "Não foi possível parar: " },
        en: { titulo: "Background processes",
              ayuda: "The heaviest ones. Stopping closes that program.",
              parar: "Stop", protegido: "System",
              confirmar: "Stop ", si: "Yes, stop", no: "No",
              vacio: "Loading processes...",
              parado: "Process stopped: ",
              fallo: "Could not stop: " }
    })[idioma]

    // Nunca se paran desde aqui: compositor, shell, audio, sesion,
    // red y servicios base. Sin ellos el escritorio se cae.
    readonly property var protegidos: [
        "Hyprland", "quickshell", "qs", "systemd", "sddm",
        "sddm-helper", "pipewire", "pipewire-pulse", "wireplumber",
        "dbus-daemon", "dbus-broker", "NetworkManager",
        "polkitd", "hyprpolkitagent", "Xwayland", "swaybg",
        "mpvpaper", "bluetoothd", "upowerd", "udisksd",
        "gnome-keyring-d", "xdg-desktop-por", "gvfsd",
        "at-spi-bus-laun", "dbus-run-sessio", "start-hyprland",
        "hyprlock", "cava", "ps", "bash"
    ]
    function esProtegido(nombre) {
        return protegidos.indexOf(nombre) >= 0
    }

    function toggle() {
        abierto = !abierto
        confirmarPid = -1
        if (abierto && !sondeo.running) sondeo.running = true
    }

    // ps ordenado por CPU; solo procesos del usuario, sin hilos del
    // kernel. Salida: pid|cpu|mem|nombre
    Process {
        id: sondeo
        command: ["bash", "-c",
            "ps -u \"$(id -u)\" -o pid=,%cpu=,%mem=,comm= --sort=-%cpu 2>/dev/null | head -n 14 | awk '{printf \"%s|%s|%s|%s\\n\", $1, $2, $3, $4}'"]
        stdout: StdioCollector {
            onStreamFinished: {
                var salida = []
                for (var linea of text.trim().split("\n")) {
                    if (linea === "") continue
                    var p = linea.split("|")
                    if (p.length < 4) continue
                    salida.push({
                        pid: parseInt(p[0]),
                        cpu: parseFloat(p[1]) || 0,
                        mem: parseFloat(p[2]) || 0,
                        nombre: p[3],
                        protegido: ventana.esProtegido(p[3])
                    })
                }
                ventana.lista = salida
            }
        }
    }
    Timer {
        interval: 3000; repeat: true
        running: ventana.abierto
        onTriggered: if (!sondeo.running) sondeo.running = true
    }

    // Parar con doble chequeo en el propio script: mismo usuario,
    // nombre no protegido, senal TERM (cierre amable, no KILL).
    Process {
        id: pararProc
        property string nombreObjetivo: ""
        stdout: StdioCollector {
            onStreamFinished: {
                ventana.aviso = text.trim() === "OK"
                    ? ventana.textos.parado + pararProc.nombreObjetivo
                    : ventana.textos.fallo + pararProc.nombreObjetivo
                if (!sondeo.running) sondeo.running = true
            }
        }
    }
    function parar(pid, nombre) {
        confirmarPid = -1
        pararProc.nombreObjetivo = nombre
        pararProc.command = ["bash", "-c",
            "pid=" + pid + "; " +
            "nom=$(cat /proc/$pid/comm 2>/dev/null); " +
            "uid=$(stat -c %u /proc/$pid 2>/dev/null); " +
            "case \" Hyprland quickshell qs systemd sddm sddm-helper pipewire pipewire-pulse wireplumber dbus-daemon dbus-broker NetworkManager polkitd hyprpolkitagent Xwayland swaybg mpvpaper bluetoothd upowerd udisksd gnome-keyring-d xdg-desktop-por gvfsd hyprlock start-hyprland \" in *\" $nom \"*) echo NO; exit 0;; esac; " +
            "if [ \"$uid\" = \"$(id -u)\" ] && kill -TERM $pid 2>/dev/null; then echo OK; else echo NO; fi"]
        pararProc.running = true
    }

    anchors { top: true; right: true }
    margins { top: 52; right: 14 }
    implicitWidth: 380
    implicitHeight: Math.max(1, panel.implicitHeight)
    color: "transparent"
    visible: abierto
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "selene-procesos"
    exclusiveZone: 0

    Rectangle {
        id: panel
        width: parent.width
        implicitHeight: contenido.implicitHeight + 28
        radius: Theme.radio
        color: Theme.panel
        border.color: Theme.borde
        border.width: 1
        Cristal {}

        Column {
            id: contenido
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 14 }
            spacing: 8

            RowLayout {
                width: parent.width
                Text {
                    text: ventana.textos.titulo
                    color: Theme.texto
                    font { family: Theme.fuente; pixelSize: 15; bold: true }
                    Layout.fillWidth: true
                }
                Text {
                    text: "✕"
                    color: Theme.textoSuave
                    font { family: Theme.fuente; pixelSize: 14 }
                    MouseArea {
                        anchors.fill: parent
                        onClicked: ventana.abierto = false
                    }
                }
            }
            Text {
                width: parent.width
                text: ventana.textos.ayuda
                color: Theme.textoSuave
                wrapMode: Text.Wrap
                font { family: Theme.fuente; pixelSize: 11 }
            }
            Text {
                width: parent.width
                visible: ventana.aviso !== ""
                text: ventana.aviso
                color: Theme.acentoSuave
                wrapMode: Text.Wrap
                font { family: Theme.fuente; pixelSize: 11; bold: true }
            }
            Text {
                visible: ventana.lista.length === 0
                text: ventana.textos.vacio
                color: Theme.textoSuave
                font { family: Theme.fuente; pixelSize: 12 }
            }

            Repeater {
                model: ventana.lista
                Rectangle {
                    required property var modelData
                    width: contenido.width
                    implicitHeight: fila.implicitHeight + 14
                    radius: 10
                    color: Theme.panelSolido
                    border.color: Theme.borde
                    border.width: 1

                    Column {
                        id: fila
                        anchors { left: parent.left; right: parent.right; top: parent.top; margins: 7 }
                        spacing: 4
                        RowLayout {
                            width: parent.width
                            spacing: 8
                            Text {
                                text: modelData.nombre
                                color: Theme.texto
                                elide: Text.ElideRight
                                font { family: Theme.fuente; pixelSize: 13; bold: true }
                                Layout.fillWidth: true
                            }
                            Text {
                                text: "CPU " + modelData.cpu.toFixed(1) + "%"
                                color: modelData.cpu >= 50 ? "#ff7a7a" : Theme.acentoSuave
                                font { family: Theme.fuente; pixelSize: 11; bold: true }
                            }
                            Text {
                                text: "RAM " + modelData.mem.toFixed(1) + "%"
                                color: Theme.textoSuave
                                font { family: Theme.fuente; pixelSize: 11 }
                            }
                            Rectangle {
                                visible: !modelData.protegido
                                         && ventana.confirmarPid !== modelData.pid
                                implicitWidth: txtParar.implicitWidth + 16
                                implicitHeight: 24
                                radius: 8
                                color: "transparent"
                                border.color: "#ff7a7a"
                                border.width: 1
                                Text {
                                    id: txtParar
                                    anchors.centerIn: parent
                                    text: ventana.textos.parar
                                    color: "#ff7a7a"
                                    font { family: Theme.fuente; pixelSize: 11; bold: true }
                                }
                                MouseArea {
                                    anchors.fill: parent
                                    onClicked: {
                                        ventana.confirmarPid = modelData.pid
                                        ventana.confirmarNombre = modelData.nombre
                                        ventana.aviso = ""
                                    }
                                }
                            }
                            Text {
                                visible: modelData.protegido
                                text: ventana.textos.protegido
                                color: Theme.textoSuave
                                font { family: Theme.fuente; pixelSize: 10 }
                            }
                        }
                        RowLayout {
                            width: parent.width
                            visible: ventana.confirmarPid === modelData.pid
                            spacing: 8
                            Text {
                                text: ventana.textos.confirmar + modelData.nombre + "?"
                                color: Theme.texto
                                elide: Text.ElideRight
                                font { family: Theme.fuente; pixelSize: 11 }
                                Layout.fillWidth: true
                            }
                            Rectangle {
                                implicitWidth: txtSi.implicitWidth + 16
                                implicitHeight: 24
                                radius: 8
                                color: "#ff7a7a"
                                Text {
                                    id: txtSi
                                    anchors.centerIn: parent
                                    text: ventana.textos.si
                                    color: "#1d0f33"
                                    font { family: Theme.fuente; pixelSize: 11; bold: true }
                                }
                                MouseArea {
                                    anchors.fill: parent
                                    onClicked: ventana.parar(modelData.pid, modelData.nombre)
                                }
                            }
                            Rectangle {
                                implicitWidth: txtNo.implicitWidth + 16
                                implicitHeight: 24
                                radius: 8
                                color: "transparent"
                                border.color: Theme.borde
                                border.width: 1
                                Text {
                                    id: txtNo
                                    anchors.centerIn: parent
                                    text: ventana.textos.no
                                    color: Theme.texto
                                    font { family: Theme.fuente; pixelSize: 11 }
                                }
                                MouseArea {
                                    anchors.fill: parent
                                    onClicked: ventana.confirmarPid = -1
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
