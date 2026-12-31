import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io

// Dock lateral Selene v3.23: ventanas abiertas/minimizadas con
// indicador y clic para restaurar/enfocar (Angel tuvo que instalar
// Plank porque el dock no las mostraba). Posicion izquierda/derecha y
// magnificacion personalizables en Ajustes > Personalizacion
// (Preferencias.qml, se aplica al instante). Siempre lateral,
// nunca inferior. Ligero: solo reacciona al mouse.
// v3.23 (Angel): al pasar el mouse NO se pone borde ni fondo de
// color sobre el icono; el icono solo se agranda un poquito (1.15,
// de 34 a ~39 px, dentro de su pastilla de 42 y su casilla de 44)
// sin cubrir a los vecinos, que ya no se magnifican.
PanelWindow {
    id: dock
    readonly property bool aLaDerecha: Preferencias.dockPosicion === "derecha"
    anchors {
        left: !dock.aLaDerecha; right: dock.aLaDerecha
        top: true; bottom: true
    }
    margins { left: 10; right: 10 }
    implicitWidth: 264
    // Superficie ancha para que el tooltip no se recorte; la mascara
    // limita el clic a la pastilla del dock y, al pasar el mouse, a
    // la franja del tooltip. Sin mascara, el resto es transparente
    // pero bloquearia el clic derecho del escritorio.
    mask: Region {
        x: dock.aLaDerecha && dock.hover < 0 ? 264 - 76 : 0; y: 0
        width: dock.hover >= 0 ? 264 : 76
        height: dock.height
    }
    color: "transparent"
    exclusiveZone: 0

    Process { id: proc }
    signal menuClicked()
    signal tiendaClicked()
    signal ajustesClicked()
    property bool esLive: false
    Process {
        running: true
        command: ["bash", "-c", "[ -d /run/archiso ] || [ -e /etc/selene-live ] && echo LIVE || echo INSTALADO"]
        stdout: StdioCollector { onStreamFinished: dock.esLive = text.trim() === "LIVE" }
    }

    property int hover: -1
    // Iconos reales del tema Selene aprobado por Angel
    // accion: senal interna; cmd: comando real. Instalar solo en live:
    // en el sistema instalado la entrada desaparece (no boton muerto).
    property var apps: {
        var lista = [
            { icono: "", logo: true, etiqueta: "Menú de aplicaciones", accion: "menu" },
            { icono: "firefox", clase: "firefox", etiqueta: "Firefox", cmd: "firefox" },
            { icono: "thunar", clase: "thunar", etiqueta: "Archivos", cmd: "thunar" },
            { icono: "kitty", clase: "kitty", etiqueta: "Terminal", cmd: "kitty" },
            { icono: "steam", clase: "steam", etiqueta: "Steam", cmd: "steam" },
            { icono: "org.kde.discover", clase: "org.kde.discover", etiqueta: "Tienda Selene", accion: "tienda" },
            { icono: "selene-guia", etiqueta: "Guía de comandos", cmd: "xdg-open ~/.config/selene/guia-comandos.html" },
            { icono: "gparted", clase: "gparted", etiqueta: "Discos (formatear)", cmd: "pkexec gparted" },
            { icono: "systemsettings", clase: "systemsettings", etiqueta: "Ajustes", accion: "ajustes" }
        ]
        if (dock.esLive)
            lista.splice(1, 0, { icono: "selene-bienvenida", etiqueta: "Instalar Selene OS", cmd: "selene-instalador" })
        return lista
    }

    // Ventanas abiertas (hyprctl clients). Minimizada = en
    // special:minimizadas (asi minimiza BotonesVentana).
    property var clientes: []
    Process {
        id: procClientes
        command: ["hyprctl", "clients", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                try { dock.clientes = JSON.parse(text) } catch (e) { dock.clientes = [] }
            }
        }
    }
    Timer {
        interval: 900; running: true; repeat: true; triggeredOnStart: true
        onTriggered: if (!procClientes.running) procClientes.running = true
    }
    function infoVentana(clase) {
        var r = { abierta: false, minimizada: false, address: "", titulo: "", cuenta: 0 }
        if (!clase) return r
        for (var i = 0; i < dock.clientes.length; i++) {
            var c = dock.clientes[i]
            if ((c.class || "").toLowerCase() !== clase.toLowerCase()) continue
            r.cuenta++
            var min = c.workspace && c.workspace.name === "special:minimizadas"
            if (!r.abierta || (r.minimizada && !min)) {
                r.address = c.address; r.titulo = c.title || ""; r.minimizada = !!min
            }
            r.abierta = true
        }
        return r
    }
    // Fijas con estado + abiertas no fijas al final (como Plank).
    property var entradas: {
        var lista = []
        var fijas = {}
        for (var i = 0; i < dock.apps.length; i++) {
            var a = dock.apps[i]
            var e = { icono: a.icono, logo: !!a.logo, etiqueta: a.etiqueta,
                      accion: a.accion || "", cmd: a.cmd || "", clase: a.clase || "" }
            var info = dock.infoVentana(e.clase)
            e.abierta = info.abierta; e.minimizada = info.minimizada
            e.address = info.address; e.titulo = info.titulo; e.cuenta = info.cuenta
            e.esExtra = false
            if (e.clase) fijas[e.clase.toLowerCase()] = true
            lista.push(e)
        }
        var vistas = {}
        for (var j = 0; j < dock.clientes.length; j++) {
            var c = dock.clientes[j]
            var clase = c.class || ""
            if (!clase || fijas[clase.toLowerCase()] || vistas[clase.toLowerCase()]) continue
            vistas[clase.toLowerCase()] = true
            var inf = dock.infoVentana(clase)
            lista.push({ icono: clase.toLowerCase(), logo: false,
                etiqueta: inf.titulo || clase, accion: "", cmd: "", clase: clase,
                abierta: true, minimizada: inf.minimizada, address: inf.address,
                titulo: inf.titulo, cuenta: inf.cuenta, esExtra: true })
        }
        return lista
    }
    function restaurar(address, minimizada) {
        // CORRECCION v3.19: en v3.18 este script llevaba \\' dentro de
        // una cadena JS de comilla simple, error de sintaxis QML que
        // impedia cargar shell.qml entero (sin barra, sin dock, sin
        // medidor de temperaturas en la Samsung de Angel). Ahora las
        // cadenas JS son de comilla doble y las simples del sed van
        // libres dentro. Verificado con qmllint del arbol v39h.
        Quickshell.execDetached(["bash", "-c",
            "addr=\"$1\"; if [ \"$2\" = 1 ]; then " +
            "ws=$(hyprctl activeworkspace -j | sed -n 's/.*\"id\": *\\([-0-9]*\\).*/\\1/p' | head -1); " +
            "[ -n \"$ws\" ] && hyprctl dispatch \"hl.dsp.window.move({ workspace = $ws, window = \\\"address:$addr\\\" })\"; fi; " +
            "hyprctl dispatch \"hl.dsp.focus({ window = \\\"address:$addr\\\" })\"",
            "selene-dock", address, minimizada ? "1" : "0"])
    }


    Rectangle {
        anchors.left: dock.aLaDerecha ? undefined : parent.left
        anchors.right: dock.aLaDerecha ? parent.right : undefined
        anchors.verticalCenter: parent.verticalCenter
        width: 62
        height: columna.implicitHeight + 24
        radius: 20
        color: Theme.panel
        border.color: Theme.borde
        border.width: 1
        Cristal {}

        Column {
            id: columna
            anchors.centerIn: parent
            spacing: 10

            Repeater {
                model: dock.entradas
                Item {
                    id: entrada
                    required property var modelData
                    required property int index
                    width: 44; height: 44

                    // Solo el icono bajo el mouse, un poquito (1.15):
                    // 34 px -> ~39 px, cabe en la pastilla de 42 y en
                    // la casilla de 44, no tapa a los vecinos.
                    readonly property real escala: Preferencias.dockMagnificacion
                        && dock.hover === index ? 1.15 : 1.0

                    Rectangle {
                        anchors.centerIn: parent
                        width: 42; height: 42; radius: 13
                        // Sin borde y sin cambio de fondo al hover:
                        // nada se pone encima del icono (Angel v3.23).
                        color: Theme.panelSolido
                        border.width: 0
                        Image {
                            id: iconoDock
                            anchors.centerIn: parent
                            width: 34; height: 34
                            scale: entrada.escala
                            Behavior on scale { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
                            source: modelData.logo ? Qt.resolvedUrl("logo-selene-os.png")
                                : "file:///usr/share/icons/Selene/scalable/apps/" + modelData.icono + ".svg"
                            sourceClipRect: modelData.logo ? Qt.rect(90, 95, 330, 220) : Qt.rect(0, 0, 0, 0)
                            fillMode: Image.PreserveAspectFit
                            smooth: true
                            opacity: modelData.minimizada ? 0.45 : 1.0
                        }
                        // Respaldo visible si el icono no carga: inicial
                        Text {
                            anchors.centerIn: parent
                            scale: entrada.escala
                            Behavior on scale { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
                            visible: iconoDock.status !== Image.Ready
                            text: modelData.etiqueta.charAt(0)
                            color: Theme.texto
                            font { family: Theme.fuente; pixelSize: 18; bold: true }
                        }
                    }
                    // Indicador: ventana abierta (punto) / minimizada (anillo)
                    Rectangle {
                        visible: !!modelData.abierta
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.bottom: parent.bottom; anchors.bottomMargin: -2
                        width: 6; height: 6; radius: 3
                        color: modelData.minimizada ? "transparent" : Theme.acento1
                        border.color: Theme.acento1; border.width: 1
                    }
                    Rectangle {
                        visible: dock.hover === index
                        anchors.left: dock.aLaDerecha ? undefined : parent.right
                        anchors.leftMargin: 14
                        anchors.right: dock.aLaDerecha ? parent.left : undefined
                        anchors.rightMargin: 14
                        anchors.verticalCenter: parent.verticalCenter
                        width: etiqueta.implicitWidth + 18; height: 28; radius: 9
                        color: Theme.panelSolido; border.color: Theme.borde
                        Text {
                            id: etiqueta
                            anchors.centerIn: parent
                            text: modelData.etiqueta + (modelData.minimizada ? " (minimizada)" : "") + (modelData.cuenta > 1 ? " ×" + modelData.cuenta : "")
                            color: Theme.texto
                            font.family: Theme.fuente; font.pixelSize: 12
                        }
                    }
                    MouseArea {
                        anchors.fill: parent
                        hoverEnabled: true
                        onEntered: dock.hover = index
                        onExited: if (dock.hover === index) dock.hover = -1
                        onClicked: {
                            if (modelData.abierta && modelData.address)
                                dock.restaurar(modelData.address, modelData.minimizada)
                            else if (modelData.accion === "menu") dock.menuClicked()
                            else if (modelData.accion === "tienda") dock.tiendaClicked()
                            else if (modelData.accion === "ajustes") dock.ajustesClicked()
                            else proc.exec(["bash", "-c", modelData.cmd])
                        }
                    }
                }
            }
        }
    }
}
