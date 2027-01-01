import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Io

// Cortafuegos de Selene OS (firewalld).
// Por defecto: activado desde el primer arranque, zona "public" y
// NINGUN puerto abierto (ni ssh). Prioridad de Angel: gamer primero,
// seguridad segundo; ningun efecto ni servicio cuesta FPS.
// Reglas: ver el estado no pide contrasena; abrir/cerrar un puerto o
// apagar/encender el cortafuegos SIEMPRE pide contrasena, en una
// terminal kitty visible (sudo), nunca en silencio y nunca con
// NOPASSWD ni reglas polkit permisivas.
// Los juegos normales (salientes) no necesitan abrir puertos: solo
// hace falta abrir uno si el usuario monta un servidor local.
PanelWindow {
    id: ventana
    property bool abierto: false
    property bool maximizado: false
    property bool activo: false
    property bool comprobando: false
    property string zona: "public"
    property var puertos: []
    property var servicios: []
    property string protocolo: "tcp"

    function toggle() { abierto = !abierto; if (abierto) comprobar() }
    function comprobar() { if (!comprobando) { comprobando = true; lector.running = true } }

    // Todo cambio pasa por kitty visible + sudo: el usuario ve el
    // comando exacto y confirma con su contrasena.
    function conContrasena(comando) {
        ventana.abierto = false
        Quickshell.execDetached(["bash", "-c",
            "kitty -e bash -c '" + comando +
            "; echo; echo \"Pulsa Enter para cerrar.\"; read'"])
    }
    function puertoValido() {
        var n = parseInt(entrada.text)
        return !isNaN(n) && n >= 1 && n <= 65535 && String(n) === entrada.text.trim()
    }

    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"
    visible: abierto
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "selene-cortafuegos"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    exclusiveZone: 0

    // Lectura de estado sin contrasena (solo consulta, no cambia nada).
    Process {
        id: lector
        command: ["bash", "-c",
            "if firewall-cmd --state >/dev/null 2>&1; then echo ACTIVO; " +
            "echo \"ZONA $(firewall-cmd --get-default-zone 2>/dev/null)\"; " +
            "echo \"PUERTOS $(firewall-cmd --zone=public --list-ports 2>/dev/null)\"; " +
            "echo \"SERVICIOS $(firewall-cmd --zone=public --list-services 2>/dev/null)\"; " +
            "else echo INACTIVO; fi"]
        stdout: StdioCollector {
            onStreamFinished: {
                ventana.comprobando = false
                var lineas = text.trim().split("\n")
                ventana.activo = lineas[0] === "ACTIVO"
                ventana.puertos = []
                ventana.servicios = []
                for (var i = 1; i < lineas.length; i++) {
                    var resto = lineas[i].substring(lineas[i].indexOf(" ") + 1).trim()
                    if (lineas[i].startsWith("ZONA ") && resto !== "")
                        ventana.zona = resto
                    else if (lineas[i].startsWith("PUERTOS ") && resto !== "")
                        ventana.puertos = resto.split(" ")
                    else if (lineas[i].startsWith("SERVICIOS ") && resto !== "")
                        ventana.servicios = resto.split(" ")
                }
            }
        }
    }

    MouseArea { anchors.fill: parent; onClicked: ventana.abierto = false }
    Rectangle {
        anchors.centerIn: parent
        width: ventana.maximizado ? parent.width - 36 : Math.min(720, parent.width - 36)
        height: ventana.maximizado ? parent.height - 36 : Math.min(600, parent.height - 36)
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
            anchors.fill: parent; anchors.margins: 24; spacing: 14
            Text {
                text: "Cortafuegos"
                color: Theme.texto
                font { family: Theme.fuente; pixelSize: 26; bold: true }
            }
            Text {
                width: parent.width
                wrapMode: Text.Wrap
                text: ventana.comprobando ? "Comprobando…"
                    : ventana.activo
                      ? "🛡 Activado · zona «" + ventana.zona + "» · " +
                        (ventana.puertos.length === 0 && ventana.servicios.length === 0
                         ? "ningún puerto abierto. Así viene Selene por defecto."
                         : ventana.puertos.length + " puerto(s) y " +
                           ventana.servicios.length + " servicio(s) abiertos.")
                      : "⚠ Desactivado. Selene viene con el cortafuegos activado: " +
                        "vuelve a encenderlo cuando puedas."
                color: ventana.activo ? Theme.acentoSuave : Theme.acento1
                font { family: Theme.fuente; pixelSize: 14 }
            }
            Rectangle {
                width: parent.width; height: 210
                radius: Theme.radio
                color: Theme.panelSolido
                border.color: Theme.borde; border.width: 1
                ListView {
                    anchors.fill: parent; anchors.margins: 14
                    clip: true
                    model: ventana.puertos.concat(
                        ventana.servicios.map(s => "servicio: " + s))
                    delegate: Text {
                        required property var modelData
                        width: ListView.view.width
                        text: "abierto  " + modelData
                        color: Theme.texto
                        font { family: Theme.fuente; pixelSize: 13 }
                    }
                }
                Text {
                    anchors.centerIn: parent
                    visible: ventana.activo && ventana.puertos.length === 0 &&
                             ventana.servicios.length === 0 && !ventana.comprobando
                    text: "Sin puertos abiertos 🌙"
                    color: Theme.textoSuave
                    font { family: Theme.fuente; pixelSize: 15 }
                }
            }
            Text {
                width: parent.width
                wrapMode: Text.Wrap
                text: "Jugar no necesita abrir puertos. Abre uno solo si montas " +
                      "un servidor en tu equipo, y ciérralo al terminar. " +
                      "Todo cambio pide tu contraseña."
                color: Theme.textoSuave
                font { family: Theme.fuente; pixelSize: 12 }
            }
            Row {
                spacing: 12
                Rectangle {
                    width: 150; height: 44; radius: 22
                    color: Theme.panelSolido
                    border.color: Theme.borde; border.width: 1
                    TextInput {
                        id: entrada
                        anchors.fill: parent; anchors.margins: 12
                        verticalAlignment: TextInput.AlignVCenter
                        color: Theme.texto
                        font { family: Theme.fuente; pixelSize: 15 }
                        inputMethodHints: Qt.ImhDigitsOnly
                        maximumLength: 5
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            visible: entrada.text === ""
                            text: "puerto"
                            color: Theme.textoSuave
                            font { family: Theme.fuente; pixelSize: 15 }
                        }
                    }
                }
                Rectangle {
                    width: 90; height: 44; radius: 22
                    color: Theme.panelSolido
                    border.color: Theme.acento2; border.width: 1
                    Text {
                        anchors.centerIn: parent
                        text: ventana.protocolo.toUpperCase()
                        color: Theme.texto
                        font { family: Theme.fuente; pixelSize: 15; bold: true }
                    }
                    MouseArea {
                        anchors.fill: parent
                        onClicked: ventana.protocolo =
                            ventana.protocolo === "tcp" ? "udp" : "tcp"
                    }
                }
                Rectangle {
                    width: 130; height: 44; radius: 22
                    color: ventana.activo && ventana.puertoValido()
                           ? Theme.acento1 : Theme.borde
                    Text {
                        anchors.centerIn: parent
                        text: "Abrir"
                        color: Theme.texto
                        font { family: Theme.fuente; pixelSize: 15; bold: true }
                    }
                    MouseArea {
                        anchors.fill: parent
                        enabled: ventana.activo && ventana.puertoValido()
                        onClicked: ventana.conContrasena(
                            "sudo firewall-cmd --permanent --zone=public --add-port=" +
                            entrada.text.trim() + "/" + ventana.protocolo +
                            " && sudo firewall-cmd --reload && " +
                            "firewall-cmd --zone=public --list-ports")
                    }
                }
                Rectangle {
                    width: 130; height: 44; radius: 22
                    color: Theme.panelSolido
                    border.color: Theme.acento2; border.width: 1
                    Text {
                        anchors.centerIn: parent
                        text: "Cerrar"
                        color: Theme.texto
                        font { family: Theme.fuente; pixelSize: 15; bold: true }
                    }
                    MouseArea {
                        anchors.fill: parent
                        enabled: ventana.activo && ventana.puertoValido()
                        onClicked: ventana.conContrasena(
                            "sudo firewall-cmd --permanent --zone=public --remove-port=" +
                            entrada.text.trim() + "/" + ventana.protocolo +
                            " && sudo firewall-cmd --reload && " +
                            "firewall-cmd --zone=public --list-ports")
                    }
                }
            }
            Row {
                spacing: 12
                Rectangle {
                    width: 240; height: 44; radius: 22
                    color: Theme.panelSolido
                    border.color: ventana.activo ? Theme.borde : Theme.acento1
                    border.width: 1
                    Text {
                        anchors.centerIn: parent
                        text: ventana.activo ? "Desactivar cortafuegos"
                                             : "Activar cortafuegos"
                        color: Theme.texto
                        font { family: Theme.fuente; pixelSize: 15; bold: true }
                    }
                    MouseArea {
                        anchors.fill: parent
                        onClicked: ventana.conContrasena(ventana.activo
                            ? "echo \"Sin cortafuegos tu equipo queda expuesto.\"; " +
                              "sudo systemctl disable --now firewalld"
                            : "sudo systemctl enable --now firewalld && " +
                              "firewall-cmd --state")
                    }
                }
                Rectangle {
                    width: 180; height: 44; radius: 22
                    color: Theme.panelSolido
                    border.color: Theme.borde; border.width: 1
                    Text {
                        anchors.centerIn: parent
                        text: "Comprobar de nuevo"
                        color: Theme.textoSuave
                        font { family: Theme.fuente; pixelSize: 15 }
                    }
                    MouseArea {
                        anchors.fill: parent
                        onClicked: ventana.comprobar()
                    }
                }
                Rectangle {
                    width: 140; height: 44; radius: 22
                    color: Theme.panelSolido
                    border.color: Theme.borde; border.width: 1
                    Text {
                        anchors.centerIn: parent
                        text: "Cerrar ventana"
                        color: Theme.textoSuave
                        font { family: Theme.fuente; pixelSize: 15 }
                    }
                    MouseArea {
                        anchors.fill: parent
                        onClicked: ventana.abierto = false
                    }
                }
            }
        }
    }
}
