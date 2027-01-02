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
    property bool visualPendiente: false
    property bool visualCancelado: false
    property bool archPendiente: false
    property bool archTrasVisual: false
    property bool errorVisual: false
    property bool instalandoVisual: false
    property string estadoVisual: ""
    property string visualNotas: ""
    property string visualInstalada: ""
    property bool errorArch: false
    property bool maximizado: false
    // Lista unica que ve el usuario: pack visual (con sus notas) y
    // paquetes de Arch. Antes la lista era solo de Arch, asi que con
    // un pack visual esperando decia "Sin cambios pendientes".
    property var cambios: []

    function reconstruirCambios() {
        var lista = []
        if (errorVisual)
            lista.push("Pack visual: no se pudo comprobar (sin conexion o DNS). Toca Buscar de nuevo.")
        if (visualDisponible !== "") {
            lista.push("Pack visual Selene " +
                (visualInstalada !== "" ? visualInstalada + " -> " : "") +
                visualDisponible)
            if (visualNotas !== "")
                lista.push(visualNotas)
        }
        if (errorArch) {
            lista.push("Arch: no se pudo comprobar esta vez. Toca Buscar de nuevo.")
        } else if (pendientes.length > 0) {
            lista.push("Arch: " + pendientes.length + " paquete(s)" +
                (hayKernel ? " (incluye el kernel)" : ""))
            for (var i = 0; i < pendientes.length; i++)
                lista.push(pendientes[i])
        }
        cambios = lista
    }

    function toggle() { abierto = !abierto; if (abierto) { comprobar(true); comprobarVisual(true) } }
    function comprobar(forzar) {
        if (comprobando) { if (forzar) archPendiente = true; return }
        comprobando = true; lector.running = true
    }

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

    function comprobarVisual(forzar) {
        // 1 ene 2027 (Angel): Buscar de nuevo no mostraba el pack
        // recien publicado y --check en terminal si. Dos huecos:
        // (1) si ya habia una comprobacion en curso, el clic se
        // perdia; ahora queda en cola y se repite al terminar.
        // (2) el lector leia el json de estado sin borrarlo: si
        // --check fallaba en silencio (script pre-16), el panel
        // releia el estado viejo y afirmaba "sin cambios".
        if (comprobandoVisual) { if (forzar) visualPendiente = true; return }
        comprobandoVisual = true
        lectorVisual.running = true
    }
    // Un solo boton para todo (Angel): si hay pack visual se
    // instala primero y, si tambien hay paquetes Arch, al
    // terminar se abre la terminal de pacman. Sin pack, directo
    // a Arch. Nada se instala sin tocar Actualizar ahora.
    function actualizarArch() {
        abierto = false
        // Terminal visible: el usuario ve todo y confirma con su
        // contrasena. Aviso de kernel sin reinicio forzado.
        Quickshell.execDetached(["bash", "-c",
            "kitty -e bash -c 'sudo pacman -Syu; echo; " +
            "if [ ! -d /usr/lib/modules/$(uname -r) ]; then " +
            "echo \"Kernel nuevo instalado: reinicia cuando quieras para usarlo.\"; fi; " +
            "echo \"Pulsa Enter para cerrar.\"; read'"])
    }
    function actualizarAhora() {
        if (instalandoVisual) return
        if (visualDisponible !== "") {
            archTrasVisual = pendientes.length > 0
            instalandoVisual = true
            estadoVisual = ""
            instaladorVisual.running = true
        } else if (pendientes.length > 0) {
            actualizarArch()
        }
    }
    // Aplica la salida del lector: json de estado fresco, o la
    // linea que imprime --check si el json no aparecio. Cualquier
    // otra cosa es error visible, nunca "al dia" inventado.
    function aplicarEstadoVisual(texto) {
        var t = (texto || "").trim()
        if (t !== "" && t !== "ERROR") {
            try {
                var ini = t.indexOf("{"), fin = t.lastIndexOf("}")
                var e = JSON.parse(t.substring(ini, fin + 1))
                errorVisual = false
                visualDisponible = e.hay_actualizacion
                    ? (e.version_disponible || "") : ""
                visualNotas = e.hay_actualizacion ? (e.notas || "") : ""
                visualInstalada = e.version_instalada || visualInstalada
                reconstruirCambios()
                return
            } catch (err) {}
            var m = t.match(/Pack visual ([0-9.]+) disponible \(instalada: ([0-9.]*)\)/)
            if (m) {
                errorVisual = false
                visualDisponible = m[1]
                visualNotas = ""
                if (m[2] !== "") visualInstalada = m[2]
                reconstruirCambios()
                return
            }
            m = t.match(/Pack visual al dia \(instalada: ([0-9.]*)\)/)
            if (m) {
                errorVisual = false
                visualDisponible = ""
                visualNotas = ""
                if (m[1] !== "") visualInstalada = m[1]
                reconstruirCambios()
                return
            }
        }
        errorVisual = true
        visualDisponible = ""
        visualNotas = ""
        reconstruirCambios()
    }
    // Si el lector se cuelga, el panel no queda "buscando" para
    // siempre ni bloquea los siguientes Buscar de nuevo.
    Timer {
        id: vigilanteVisual
        interval: 25000
        running: ventana.comprobandoVisual
        repeat: false
        onTriggered: {
            ventana.visualCancelado = true
            lectorVisual.running = false
            ventana.comprobandoVisual = false
            ventana.aplicarEstadoVisual("ERROR")
            if (ventana.visualPendiente) {
                ventana.visualPendiente = false
                reintentoVisual.start()
            }
        }
    }
    Timer {
        id: reintentoVisual
        interval: 1000
        repeat: false
        onTriggered: ventana.comprobarVisual(true)
    }
    // Pack visual desde el GitHub de Angel: busca solo al abrir y se
    // instala desde este panel, sin terminal ni comandos. El clic en
    // "Actualizar ahora" es la confirmacion del usuario.
    Process {
        id: lectorVisual
        command: ["bash", "-c",
            "estado=\"${XDG_CACHE_HOME:-$HOME/.cache}/selene/actualizacion-visual.json\"; " +
            "rm -f \"$estado\"; " +
            "salida=$(selene-actualizar-visual --check 2>&1); rc=$?; " +
            "if [ -r \"$estado\" ]; then cat \"$estado\"; " +
            "elif [ $rc -ne 0 ]; then echo ERROR; " +
            "else printf '%s' \"$salida\"; fi"]
        stdout: StdioCollector {
            onStreamFinished: {
                if (ventana.visualCancelado) {
                    ventana.visualCancelado = false
                    return
                }
                ventana.comprobandoVisual = false
                ventana.aplicarEstadoVisual(text)
                if (ventana.visualPendiente) {
                    ventana.visualPendiente = false
                    Qt.callLater(function() { ventana.comprobarVisual(true) })
                }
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
                ventana.comprobarVisual(true)
                if (ventana.archTrasVisual) {
                    ventana.archTrasVisual = false
                    if (text.indexOf("instalado") >= 0)
                        ventana.actualizarArch()
                }
            }
        }
    }
    Process {
        id: lector
        // v3.33: la ISO no trae fakeroot y checkupdates muere sin el
        // ("Cannot find the fakeroot binary", rc=1) aunque haya
        // internet: ese era el falso "sin conexion". Ahora: 1) si
        // hay fakeroot, checkupdates; 2) si no, descargar las bases
        // core/extra(/multilib) del espejo a una carpeta temporal y
        // pacman -Qu contra ella (fresco, sin root); 3) si eso
        // falla, pacman -Qu con la base ya sincronizada. Solo si
        // todo falla se marca error. El pack visual va aparte y
        // nunca queda tapado por un fallo de Arch.
        command: ["bash", "-c",
            "if command -v checkupdates >/dev/null 2>&1 && command -v fakeroot >/dev/null 2>&1; then " +
            "salida=$(checkupdates --nocolor 2>/dev/null); rc=$?; " +
            "if [ $rc -eq 0 ] || [ $rc -eq 2 ]; then printf '%s' \"$salida\"; exit 0; fi; fi; " +
            "mkdir -p \"${XDG_CACHE_HOME:-$HOME/.cache}\" 2>/dev/null; tmp=$(mktemp -d \"${XDG_CACHE_HOME:-$HOME/.cache}/selene-checkup.XXXXXX\" 2>/dev/null); " +
            "if [ -n \"$tmp\" ]; then mkdir -p \"$tmp/sync\"; ln -s /var/lib/pacman/local \"$tmp/local\" 2>/dev/null; " +
            "server=$(grep -m1 '^Server' /etc/pacman.d/mirrorlist 2>/dev/null | sed 's/^Server[[:space:]]*=[[:space:]]*//'); " +
            "repos='core extra'; grep -q '^\\[multilib\\]' /etc/pacman.conf 2>/dev/null && repos='core extra multilib'; " +
            "ok=1; for r in $repos; do url=$(printf '%s' \"$server\" | sed \"s|\\$repo|$r|g; s|\\$arch|$(uname -m)|g\"); " +
            "curl -fsSL --max-time 25 -o \"$tmp/sync/$r.db\" \"$url/$r.db\" 2>/dev/null || ok=0; done; " +
            "if [ $ok -eq 1 ]; then salida=$(pacman -Qu --dbpath \"$tmp\" 2>/dev/null); rc=$?; " +
            "rm -rf \"$tmp\"; if [ $rc -eq 0 ] || { [ $rc -eq 1 ] && [ -z \"$salida\" ]; }; then printf '%s' \"$salida\"; exit 0; fi; " +
            "else rm -rf \"$tmp\"; fi; fi; " +
            "salida=$(pacman -Qu 2>/dev/null); rc=$?; " +
            "if [ $rc -eq 0 ] || { [ $rc -eq 1 ] && [ -z \"$salida\" ]; }; then printf '%s' \"$salida\"; " +
            "else echo __ERROR_ARCH__; fi"]
        stdout: StdioCollector {
            onStreamFinished: {
                ventana.comprobando = false
                ventana.errorArch = text.trim() === "__ERROR_ARCH__"
                var lineas = (text.trim() === "" || ventana.errorArch)
                    ? [] : text.trim().split("\n")
                ventana.pendientes = lineas
                ventana.hayKernel = lineas.some(l =>
                    l.startsWith("linux ") || l.startsWith("linux-headers "))
                ventana.reconstruirCambios()
                if (lineas.length > 0 && lineas.length !== ventana.ultimoAviso) {
                    ventana.ultimoAviso = lineas.length
                    Quickshell.execDetached(["notify-send", "Selene OS",
                        lineas.length + " actualización(es) disponible(s) desde Arch. " +
                        "Ábrelas cuando quieras; nada se instala sin tu permiso."])
                }
                if (ventana.archPendiente) {
                    ventana.archPendiente = false
                    Qt.callLater(function() { ventana.comprobar(true) })
                }
            }
        }
    }

    MouseArea { anchors.fill: parent; onClicked: ventana.abierto = false }
    Rectangle {
        anchors.centerIn: parent
        width: ventana.maximizado ? parent.width - 36 : 720
        height: ventana.maximizado ? parent.height - 36 : 560
        radius: Theme.radio + 8
        color: Theme.panel
        border.color: Theme.borde; border.width: 1
        Cristal {}
        MouseArea { anchors.fill: parent }
        // Botones de ventana rojo/amarillo/verde en la esquina
        // superior derecha, como el resto de Selene (Angel).
        Row {
            anchors { top: parent.top; right: parent.right; margins: 16 }
            spacing: 8
            Repeater {
                model: [
                    { color: "#ff5f57", accion: "cerrar" },
                    { color: "#febc2e", accion: "minimizar" },
                    { color: "#28c840", accion: "maximizar" }
                ]
                Rectangle {
                    required property var modelData
                    width: 16; height: 16; radius: 8
                    color: modelData.color
                    border.color: "#40000000"; border.width: 1
                    MouseArea {
                        anchors.fill: parent
                        onClicked: {
                            if (modelData.accion === "cerrar")
                                ventana.abierto = false
                            else if (modelData.accion === "minimizar")
                                ventana.abierto = false
                            else
                                ventana.maximizado = !ventana.maximizado
                        }
                    }
                }
            }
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
                      : ventana.visualDisponible !== "" && ventana.errorArch
                        ? "Hay un pack visual de Selene por instalar. Arch no se pudo comprobar esta vez."
                      : ventana.visualDisponible !== ""
                        ? "Hay un pack visual de Selene por instalar. Arch está al día."
                      : ventana.errorArch
                        ? "No se pudo comprobar Arch esta vez. Toca Buscar de nuevo."
                        : ventana.pendientes.length + " paquete(s) por actualizar desde Arch" +
                          (ventana.hayKernel ? " — incluye el kernel." : ".")
                color: Theme.acentoSuave
                font { family: Theme.fuente; pixelSize: 14 }
            }
            Rectangle {
                width: parent.width; height: 240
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
                text: "Nada se instala sin tu permiso: Actualizar ahora instala todo lo de la lista."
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
            Flow {
                width: parent.width
                spacing: 10
                Rectangle {
                    width: 190; height: 44; radius: 22
                    color: (ventana.visualDisponible !== "" ||
                            ventana.pendientes.length > 0)
                           ? Theme.acento1 : Theme.borde
                    Text {
                        anchors.centerIn: parent
                        text: ventana.instalandoVisual
                              ? "Instalando…" : "Actualizar ahora"
                        color: Theme.texto
                        font { family: Theme.fuente; pixelSize: 15; bold: true }
                    }
                    MouseArea {
                        anchors.fill: parent
                        enabled: !ventana.instalandoVisual &&
                                 (ventana.visualDisponible !== "" ||
                                  ventana.pendientes.length > 0)
                        onClicked: ventana.actualizarAhora()
                    }
                }
                Rectangle {
                    width: 170; height: 44; radius: 22
                    color: Theme.panelSolido
                    border.color: Theme.borde; border.width: 1
                    Text {
                        anchors.centerIn: parent
                        text: (ventana.comprobando || ventana.comprobandoVisual)
                              ? "Buscando…" : "Buscar de nuevo"
                        color: Theme.textoSuave
                        font { family: Theme.fuente; pixelSize: 15 }
                    }
                    MouseArea {
                        anchors.fill: parent
                        onClicked: { ventana.comprobar(true); ventana.comprobarVisual(true) }
                    }
                }
                Rectangle {
                    width: 130; height: 44; radius: 22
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
            }
        }
    }
}
