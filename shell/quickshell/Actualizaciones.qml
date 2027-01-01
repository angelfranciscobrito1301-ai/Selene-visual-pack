import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Io

// Actualizaciones de Selene OS.
// Fuente: repositorios publicos oficiales de Arch (pacman), incluido el
// kernel (linux / linux-headers) y la base. Selene no usa un servidor
// propio para esto: lo que Arch publica, Selene lo ofrece.
// Reglas (Angel): avisar, mostrar que cambia, nunca forzar reinicio ni
// actualizar sin que el usuario confirme con su contrasena.
// Deteccion sin tocar el sistema: checkupdates (paquete pacman-contrib)
// sincroniza una copia temporal de la base de datos; no instala nada.
PanelWindow {
    id: ventana
    property bool abierto: false
    property var pendientes: []
    property bool comprobando: false
    property bool hayKernel: false
    property int ultimoAviso: 0
    property string visualDisponible: ""
    property bool comprobandoVisual: false
    property bool errorVisual: false
    property bool instalandoVisual: false
    property string estadoVisual: ""
    property string visualNotas: ""
    property string visualInstalada: ""
    property bool errorArch: false
    // Lista unica que ve el usuario: pack visual (con sus notas) y
    // paquetes de Arch. Antes la lista era solo de Arch, asi que con
    // un pack visual esperando decia "Sin cambios pendientes".
    property var cambios: []

    function reconstruirCambios() {
        var lista = []
        if (visualDisponible !== "") {
            lista.push("Pack visual Selene " +
                (visualInstalada !== "" ? visualInstalada + " -> " : "") +
                visualDisponible)
            if (visualNotas !== "")
                lista.push(visualNotas)
        }
        if (errorArch) {
            lista.push("No se pudo comprobar Arch (sin conexion o error).")
        } else if (pendientes.length > 0) {
            lista.push("Arch: " + pendientes.length + " paquete(s)" +
                (hayKernel ? " (incluye el kernel)" : ""))
            for (var i = 0; i < pendientes.length; i++)
                lista.push(pendientes[i])
        }
        cambios = lista
    }

    function toggle() { abierto = !abierto; if (abierto) { comprobar(); comprobarVisual() } }
    function comprobar() { if (!comprobando) { comprobando = true; lector.running = true } }

    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"
    visible: abierto
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "selene-actualizaciones"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    exclusiveZone: 0

    // Comprobacion automatica al abrir sesion y cada 6 horas.
    // Solo avisa; jamas instala ni reinicia sola.
    Timer {
        interval: 6 * 60 * 60 * 1000
        running: true; repeat: true; triggeredOnStart: true
        onTriggered: { ventana.comprobar(); ventana.comprobarVisual() }
    }

    function comprobarVisual() {
        if (!comprobandoVisual) { comprobandoVisual = true; lectorVisual.running = true }
    }
    // Pack visual desde el GitHub de Angel: busca solo al abrir y se
    // instala desde este panel, sin terminal ni comandos. El clic en
    // "Instalar pack visual" es la confirmacion del usuario.
    Process {
        id: lectorVisual
        command: ["bash", "-c",
            "if selene-actualizar-visual --check >/dev/null 2>&1; then " +
            "cat ~/.cache/selene/actualizacion-visual.json 2>/dev/null; else echo ERROR; fi"]
        stdout: StdioCollector {
            onStreamFinished: {
                ventana.comprobandoVisual = false
                ventana.errorVisual = text.trim() === "ERROR"
                try {
                    var e = JSON.parse(text)
                    ventana.visualDisponible = e.hay_actualizacion
                        ? e.version_disponible : ""
                    ventana.visualNotas = e.hay_actualizacion
                        ? (e.notas || "") : ""
                    ventana.visualInstalada = e.version_instalada || ""
                } catch (err) {
                    ventana.visualDisponible = ""
                    ventana.visualNotas = ""
                }
                ventana.reconstruirCambios()
            }
        }
    }
    Process {
        id: instaladorVisual
        command: ["bash", "-c",
            "printf 's\\n' | selene-actualizar-visual --instalar"]
        stdout: StdioCollector {
            onStreamFinished: {
                ventana.instalandoVisual = false
                if (text.indexOf("instalado") >= 0) {
                    ventana.visualDisponible = ""
                    ventana.visualNotas = ""
                    ventana.reconstruirCambios()
                    ventana.estadoVisual = "Pack visual instalado. La pantalla se recarga sola."
                } else {
                    ventana.estadoVisual = "No se pudo instalar. Revisa tu conexion y prueba de nuevo."
                }
                ventana.comprobarVisual()
            }
        }
    }
    Process {
        id: lector
        command: ["bash", "-c",
            "if command -v checkupdates >/dev/null 2>&1; then " +
            "salida=$(checkupdates 2>/dev/null); rc=$?; " +
            "if [ $rc -eq 0 ] || [ $rc -eq 2 ]; then printf '%s' \"$salida\"; " +
            "else echo __ERROR_ARCH__; fi; " +
            "else salida=$(pacman -Qu 2>/dev/null); rc=$?; " +
            "if [ $rc -eq 0 ]; then printf '%s' \"$salida\"; " +
            "else echo __ERROR_ARCH__; fi; fi"]
        stdout: StdioCollector {
            onStreamFinished: {
                ventana.comprobando = false
                ventana.errorArch = text.trim() === "__ERROR_ARCH__"
                var lineas = (text.trim() === "" || ventana.errorArch)
                    ? [] : text.trim().split("\n")
                ventana.pendientes = lineas
                ventana.reconstruirCambios()
                ventana.hayKernel = lineas.some(l =>
                    l.startsWith("linux ") || l.startsWith("linux-headers "))
                if (lineas.length > 0 && lineas.length !== ventana.ultimoAviso) {
                    ventana.ultimoAviso = lineas.length
                    Quickshell.execDetached(["notify-send", "Selene OS",
                        lineas.length + " actualización(es) disponible(s) desde Arch. " +
                        "Ábrelas cuando quieras; nada se instala sin tu permiso."])
                }
            }
        }
    }

    MouseArea { anchors.fill: parent; onClicked: ventana.abierto = false }
    Rectangle {
        anchors.centerIn: parent
        width: 720; height: 560
        radius: Theme.radio + 8
        color: Theme.panel
        border.color: Theme.borde; border.width: 1
        Cristal {}
        MouseArea { anchors.fill: parent }
        CerrarBoton {
            anchors { top: parent.top; right: parent.right; margins: 16 }
            onCerrar: ventana.abierto = false
        }
        Column {
            anchors.fill: parent; anchors.margins: 24; spacing: 14
            Text {
                text: "Actualizaciones"
                color: Theme.texto
                font { family: Theme.fuente; pixelSize: 26; bold: true }
            }
            Text {
                width: parent.width
                wrapMode: Text.Wrap
                text: (ventana.comprobando || ventana.comprobandoVisual) ? "Buscando en Arch y en el GitHub de Selene…"
                    : ventana.cambios.length === 0
                      ? "Tu sistema está al día. Kernel y base vienen de los repositorios públicos de Arch."
                      : ventana.visualDisponible !== "" && ventana.pendientes.length > 0
                        ? "Hay un pack visual de Selene y " + ventana.pendientes.length +
                          " paquete(s) de Arch por actualizar."
                      : ventana.visualDisponible !== ""
                        ? "Hay un pack visual de Selene por instalar. Arch está al día."
                      : ventana.errorArch
                        ? "No se pudo comprobar Arch. Revisa tu conexion y busca de nuevo."
                        : ventana.pendientes.length + " paquete(s) por actualizar desde Arch" +
                          (ventana.hayKernel ? " — incluye el kernel." : ".")
                color: Theme.acentoSuave
                font { family: Theme.fuente; pixelSize: 14 }
            }
            Rectangle {
                width: parent.width; height: 300
                radius: Theme.radio
                color: Theme.panelSolido
                border.color: Theme.borde; border.width: 1
                ListView {
                    anchors.fill: parent; anchors.margins: 14
                    clip: true
                    model: ventana.cambios
                    delegate: Text {
                        required property var modelData
                        width: ListView.view.width
                        wrapMode: Text.Wrap
                        text: modelData
                        color: (modelData.startsWith("Pack visual Selene") ||
                                modelData.startsWith("Arch: ") ||
                                modelData.startsWith("linux ") ||
                                modelData.startsWith("linux-headers "))
                               ? Theme.acento1 : Theme.texto
                        font { family: Theme.fuente; pixelSize: 13
                               bold: modelData.startsWith("Pack visual Selene") ||
                                     modelData.startsWith("Arch: ") }
                    }
                }
                Text {
                    anchors.centerIn: parent
                    visible: ventana.cambios.length === 0
                    text: (ventana.comprobando || ventana.comprobandoVisual)
                          ? "Buscando actualizaciones…"
                          : "Sin cambios pendientes 🌙"
                    color: Theme.textoSuave
                    font { family: Theme.fuente; pixelSize: 15 }
                }
            }
            Text {
                width: parent.width
                wrapMode: Text.Wrap
                text: "Tú decides cuándo. Si se actualiza el kernel, reinicia cuando quieras " +
                      "para usarlo: Selene nunca reinicia sola ni a la fuerza."
                color: Theme.textoSuave
                font { family: Theme.fuente; pixelSize: 12 }
            }
            Text {
                width: parent.width; wrapMode: Text.Wrap
                visible: ventana.errorVisual
                text: "No se pudo comprobar el pack visual (sin conexion o error). El sistema sigue funcionando."
                color: Theme.acento1
                font { family: Theme.fuente; pixelSize: 13 }
            }
            Text {
                width: parent.width; wrapMode: Text.Wrap
                visible: ventana.visualDisponible !== ""
                text: "Nada se instala sin tu permiso: el pack visual se instala con el boton de abajo."
                color: Theme.textoSuave
                font { family: Theme.fuente; pixelSize: 12 }
            }
            Text {
                width: parent.width; wrapMode: Text.Wrap
                visible: ventana.instalandoVisual || ventana.estadoVisual !== ""
                text: ventana.instalandoVisual
                      ? "Instalando pack visual… no cierres esta ventana."
                      : ventana.estadoVisual
                color: Theme.acento2
                font { family: Theme.fuente; pixelSize: 14; bold: true }
            }
            Row {
                spacing: 12
                Rectangle {
                    width: 220; height: 44; radius: 22
                    color: ventana.pendientes.length > 0 ? Theme.acento1 : Theme.borde
                    Text {
                        anchors.centerIn: parent
                        text: "Actualizar ahora"
                        color: Theme.texto
                        font { family: Theme.fuente; pixelSize: 15; bold: true }
                    }
                    MouseArea {
                        anchors.fill: parent
                        enabled: ventana.pendientes.length > 0
                        onClicked: {
                            ventana.abierto = false
                            // Terminal visible: el usuario ve todo y confirma
                            // con su contrasena. Al terminar, aviso de kernel
                            // sin reinicio forzado.
                            Quickshell.execDetached(["bash", "-c",
                                "kitty -e bash -c 'sudo pacman -Syu; echo; " +
                                "if [ ! -d /usr/lib/modules/$(uname -r) ]; then " +
                                "echo \"Kernel nuevo instalado: reinicia cuando quieras para usarlo.\"; fi; " +
                                "echo \"Pulsa Enter para cerrar.\"; read'"])
                        }
                    }
                }
                Rectangle {
                    width: 200; height: 44; radius: 22
                    visible: ventana.visualDisponible !== ""
                    color: Theme.acento2
                    Text {
                        anchors.centerIn: parent
                        text: ventana.instalandoVisual ? "Instalando…" : "Instalar pack visual"
                        color: Theme.texto
                        font { family: Theme.fuente; pixelSize: 15; bold: true }
                    }
                    MouseArea {
                        anchors.fill: parent
                        enabled: !ventana.instalandoVisual
                        onClicked: {
                            ventana.instalandoVisual = true
                            ventana.estadoVisual = ""
                            instaladorVisual.running = true
                        }
                    }
                }
                Rectangle {
                    width: 160; height: 44; radius: 22
                    color: Theme.panelSolido
                    border.color: Theme.acento2; border.width: 1
                    Text {
                        anchors.centerIn: parent
                        text: "Ahora no"
                        color: Theme.texto
                        font { family: Theme.fuente; pixelSize: 15; bold: true }
                    }
                    MouseArea {
                        anchors.fill: parent
                        onClicked: ventana.abierto = false
                    }
                }
                Rectangle {
                    width: 180; height: 44; radius: 22
                    color: Theme.panelSolido
                    border.color: Theme.borde; border.width: 1
                    Text {
                        anchors.centerIn: parent
                        text: "Buscar de nuevo"
                        color: Theme.textoSuave
                        font { family: Theme.fuente; pixelSize: 15 }
                    }
                    MouseArea {
                        anchors.fill: parent
                        onClicked: { ventana.comprobar(); ventana.comprobarVisual() }
                    }
                }
            }
        }
    }
}
