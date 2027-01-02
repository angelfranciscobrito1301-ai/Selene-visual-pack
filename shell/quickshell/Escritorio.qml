import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Io

// Menu de clic derecho del escritorio Selene v3.3.
// Capa Bottom a pantalla completa, instanciado PRIMERO en shell.qml:
// queda bajo ventanas, instalador y demas widgets, nunca los tapa.
// Clic derecho en el escritorio vacio abre el menu en el punto del
// clic; clic fuera o Esc cierra. Textos ES/PT/EN segun el sistema.
PanelWindow {
    id: ventana
    WlrLayershell.layer: WlrLayer.Bottom
    WlrLayershell.namespace: "selene-escritorio"
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"
    exclusiveZone: 0

    property bool menuAbierto: false
    property bool soltandoArchivos: false
    // Rectangulo de seleccion al arrastrar con clic izquierdo
    // en el escritorio vacio (Angel): aparece pasado un umbral
    // de 4 px y se va al soltar. Solo visual: el escritorio no
    // tiene iconos de archivos que seleccionar todavia.
    property bool selActiva: false
    property real selInicioX: 0
    property real selInicioY: 0
    property real selX: 0
    property real selY: 0
    property real selAncho: 0
    property real selAlto: 0
    property real menuX: 0
    property real menuY: 0
    property bool esLive: false
    property string carpetaEscritorio: ""

    signal menuClicked()
    signal ajustesClicked()

    readonly property string idioma: {
        var loc = Qt.locale().name.toLowerCase()
        if (loc.startsWith("pt")) return "pt"
        if (loc.startsWith("en")) return "en"
        return "es"
    }
    readonly property var textos: ({
        es: { carpeta: "Nueva carpeta", archivo: "Nuevo archivo de texto",
              fondo: "Cambiar fondo", terminal: "Abrir terminal",
              archivos: "Archivos", aplicaciones: "Aplicaciones",
              ajustes: "Ajustes", instalar: "Instalar Selene OS" },
        pt: { carpeta: "Nova pasta", archivo: "Novo arquivo de texto",
              fondo: "Mudar papel de parede", terminal: "Abrir terminal",
              archivos: "Arquivos", aplicaciones: "Aplicativos",
              ajustes: "Ajustes", instalar: "Instalar Selene OS" },
        en: { carpeta: "New folder", archivo: "New text file",
              fondo: "Change wallpaper", terminal: "Open terminal",
              archivos: "Files", aplicaciones: "Applications",
              ajustes: "Settings", instalar: "Install Selene OS" }
    })[idioma]

    // Detecta live e carpeta de escritorio real (Escritorio/Desktop).
    Process {
        id: detector
        running: true
        command: ["bash", "-c",
            "if [ -d /run/archiso ] || [ -e /etc/selene-live ]; then echo LIVE; else echo INSTALADO; fi; " +
            "d=$(xdg-user-dir DESKTOP 2>/dev/null); " +
            "[ -n \"$d\" ] && [ -d \"$d\" ] || d=$HOME/Escritorio; " +
            "[ -d \"$d\" ] || d=$HOME/Desktop; [ -d \"$d\" ] || d=$HOME; echo \"DIR|$d\""]
        stdout: StdioCollector {
            onStreamFinished: {
                for (var linea of text.trim().split("\n")) {
                    if (linea === "LIVE") ventana.esLive = true
                    else if (linea.startsWith("DIR|")) ventana.carpetaEscritorio = linea.substring(4)
                }
            }
        }
    }

    function cerrar() { menuAbierto = false }
    function ejecutar(comando) {
        ventana.cerrar()
        Quickshell.execDetached(["bash", "-c", comando])
    }
    function accion(id) {
        var dir = ventana.carpetaEscritorio || "$HOME"
        if (id === "carpeta")
            ejecutar("d='" + dir + "'; n='Nueva carpeta'; i=1; " +
                     "while [ -e \"$d/$n\" ]; do i=$((i+1)); n=\"Nueva carpeta $i\"; done; " +
                     "mkdir -p \"$d/$n\" && notify-send 'Selene OS' \"Carpeta creada: $n\"")
        else if (id === "archivo")
            ejecutar("d='" + dir + "'; n='nuevo.txt'; i=1; " +
                     "while [ -e \"$d/$n\" ]; do i=$((i+1)); n=\"nuevo $i.txt\"; done; " +
                     "touch \"$d/$n\" && notify-send 'Selene OS' \"Archivo creado: $n\"")
        else if (id === "fondo")
            // Rota entre los fondos Selene instalados y lo aplica al momento.
            ejecutar("f=$(ls ~/.config/selene/wallpapers/*.png 2>/dev/null | shuf -n1); " +
                     "[ -n \"$f\" ] && bash ~/.config/hypr/selene-fondo.sh estatico \"$f\"")
        else if (id === "terminal")
            ejecutar("kitty --directory '" + dir + "'")
        else if (id === "archivos")
            ejecutar("thunar '" + dir + "'")
        else if (id === "instalar")
            ejecutar("selene-instalador")
        else if (id === "aplicaciones") { ventana.cerrar(); ventana.menuClicked() }
        else if (id === "ajustes") { ventana.cerrar(); ventana.ajustesClicked() }
    }

    function soltarArchivos(urls) {
        var rutas = []
        for (var i = 0; i < urls.length; i++) {
            var u = urls[i].toString()
            if (u.startsWith("file://"))
                rutas.push(decodeURIComponent(u.substring(7)))
        }
        if (rutas.length === 0) return
        var dir = ventana.carpetaEscritorio || "$HOME"
        var script = (dir === "$HOME" ? "d=\"$HOME\"; n=0; "
            : "d='" + dir.replace(/'/g, "'\\''") + "'; n=0; ")
        for (var j = 0; j < rutas.length; j++) {
            var r = rutas[j].replace(/'/g, "'\\''")
            script += "src='" + r + "'; "
                + "if [ -e \"$src\" ]; then base=$(basename \"$src\"); "
                + "dest=\"$d/$base\"; i=2; "
                + "while [ -e \"$dest\" ]; do case \"$base\" in *.*) dest=\"$d/${base%.*} ($i).${base##*.}\";; *) dest=\"$d/$base ($i)\";; esac; i=$((i+1)); done; cp -r -- \"$src\" \"$dest\" && n=$((n+1)); fi; "
        }
        script += "notify-send 'Selene OS' \"Copiado(s) al escritorio: $n\""
        Quickshell.execDetached(["bash", "-c", script])
    }

    DropArea {
        anchors.fill: parent
        onEntered: drag => {
            if (drag.hasUrls) {
                ventana.soltandoArchivos = true
                drag.accept(Qt.CopyAction)
            } else drag.accepted = false
        }
        onExited: ventana.soltandoArchivos = false
        onDropped: drop => {
            ventana.soltandoArchivos = false
            if (drop.hasUrls) {
                ventana.soltarArchivos(drop.urls)
                drop.accept(Qt.CopyAction)
            }
        }
    }

    Rectangle {
        anchors.fill: parent
        visible: ventana.soltandoArchivos
        color: Qt.rgba(Theme.acento1.r, Theme.acento1.g,
                       Theme.acento1.b, 0.12)
        border.color: Theme.acento1; border.width: 3
    }

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onPressed: mouse => {
            if (mouse.button === Qt.LeftButton && !ventana.menuAbierto) {
                ventana.selInicioX = mouse.x
                ventana.selInicioY = mouse.y
                ventana.selX = mouse.x
                ventana.selY = mouse.y
                ventana.selAncho = 0
                ventana.selAlto = 0
            }
        }
        onPositionChanged: mouse => {
            if (!(mouse.buttons & Qt.LeftButton) || ventana.menuAbierto)
                return
            var dx = mouse.x - ventana.selInicioX
            var dy = mouse.y - ventana.selInicioY
            if (!ventana.selActiva && Math.abs(dx) < 4 && Math.abs(dy) < 4)
                return
            ventana.selActiva = true
            ventana.selX = Math.min(ventana.selInicioX, mouse.x)
            ventana.selY = Math.min(ventana.selInicioY, mouse.y)
            ventana.selAncho = Math.abs(dx)
            ventana.selAlto = Math.abs(dy)
        }
        onReleased: ventana.selActiva = false
        onCanceled: ventana.selActiva = false
        onClicked: mouse => {
            if (mouse.button === Qt.RightButton) {
                ventana.menuX = Math.min(mouse.x, ventana.width - 268)
                ventana.menuY = Math.min(mouse.y, ventana.height - 420)
                ventana.menuAbierto = true
                focoMenu.forceActiveFocus()
            } else if (!ventana.selActiva) {
                ventana.cerrar()
            }
            ventana.selActiva = false
        }
    }

    Rectangle {
        id: seleccion
        visible: ventana.selActiva
        x: ventana.selX; y: ventana.selY
        width: ventana.selAncho; height: ventana.selAlto
        radius: 4
        color: Qt.rgba(Theme.acento1.r, Theme.acento1.g,
                       Theme.acento1.b, 0.18)
        border.color: Theme.acento1; border.width: 1
    }

    Rectangle {
        id: menu
        visible: ventana.menuAbierto
        x: ventana.menuX; y: ventana.menuY
        width: 252
        height: columnaMenu.implicitHeight + 20
        radius: 16
        color: Theme.panel
        border.color: Theme.borde; border.width: 1
        Cristal {}
        Item {
            id: focoMenu
            anchors.fill: parent
            focus: ventana.menuAbierto
            Keys.onEscapePressed: ventana.cerrar()
        }
        ColumnLayout {
            id: columnaMenu
            anchors { left: parent.left; right: parent.right; top: parent.top }
            anchors.margins: 10
            spacing: 4
            Repeater {
                model: {
                    var items = [
                        { id: "carpeta", icono: "󰉋", etiqueta: ventana.textos.carpeta },
                        { id: "archivo", icono: "󰈙", etiqueta: ventana.textos.archivo },
                        { id: "fondo", icono: "󰸉", etiqueta: ventana.textos.fondo },
                        { id: "terminal", icono: "󰆍", etiqueta: ventana.textos.terminal },
                        { id: "archivos", icono: "󰉋", etiqueta: ventana.textos.archivos },
                        { id: "aplicaciones", icono: "󰀻", etiqueta: ventana.textos.aplicaciones },
                        { id: "ajustes", icono: "󰒓", etiqueta: ventana.textos.ajustes }
                    ]
                    if (ventana.esLive)
                        items.push({ id: "instalar", icono: "󰐥", etiqueta: ventana.textos.instalar })
                    return items
                }
                Rectangle {
                    required property var modelData
                    Layout.fillWidth: true; height: 40; radius: 11
                    color: ratonItem.containsMouse ? Theme.acento2 : "transparent"
                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 14
                        spacing: 12
                        Text {
                            text: modelData.icono
                            color: Theme.acentoSuave
                            font { family: Theme.fuente; pixelSize: 16 }
                        }
                        Text {
                            text: modelData.etiqueta
                            color: Theme.texto
                            font { family: Theme.fuente; pixelSize: 13 }
                        }
                        Item { Layout.fillWidth: true }
                    }
                    MouseArea {
                        id: ratonItem
                        anchors.fill: parent; hoverEnabled: true
                        onClicked: ventana.accion(modelData.id)
                    }
                }
            }
        }
    }
}
