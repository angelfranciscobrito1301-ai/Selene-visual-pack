import QtQuick
import Quickshell
import Quickshell.Wayland

// Barra de titulo integrada + botones fijos (1 ene 2027).
// Angel (foto Thunar, pack 20): la franja parecia una barra
// encima de la ventana, con linea morada y otra forma. Ahora va
// pegada sin hueco, mismo ancho, esquinas superiores con el
// radio de la ventana e inferiores rectas, sin borde: se lee
// como parte de la ventana, no como barra puesta encima.
// Angel (foto Thunar): la ventana debe tener su barrita delgada
// arriba, con los botones fijos dentro y el nombre de la app o
// la ruta/archivo abierto; antes el trio flotaba sobre la barra
// de herramientas de la propia app. La franja va encima del
// borde superior si hay sitio (no tapa contenido); pegada arriba
// se apoya en el borde. Arrastrar la franja mueve ESA ventana,
// doble clic maximiza. Titulo real de Hyprland (Ventanas._titulo:
// en Thunar, la carpeta/ruta abierta).
// Causa de "solo una X": v3.37 tiene UNA pastilla que sigue a la
// ventana activa; las demas ventanas solo muestran lo que dibuja
// cada app (muchas, solo su X de CSD) y los paneles propios de
// Selene no son clientes de Hyprland. Aqui cada ventana del
// escritorio activo tiene su fila rojo/amarillo/verde + asa.
//
// Seguridad tras v3.35: NO se repite su estructura. La raiz sigue
// siendo UN PanelWindow como en v3.37 (no Item + Variants de
// PanelWindows, una superficie por ventana). Una sola superficie
// transparente a pantalla completa, filas como Items y mascara
// Region solo sobre cada fila: fuera de los botones el click pasa
// a la ventana de abajo. Sin sondeo propio: Ventanas (500 ms).
PanelWindow {
    id: ventana
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.namespace: "selene-botones-ventana"
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"
    exclusiveZone: 0
    visible: Ventanas.clientes.length > 0 || Ventanas.minimizadas > 0
    mask: Region { regions: ventana.regiones }

    property var regiones: []
    function recogerRegiones() {
        var lista = []
        for (var i = 0; i < filas.count; i++) {
            var f = filas.itemAt(i)
            if (f) lista.push(f.region)
        }
        if (chipMin.visible) lista.push(chipMin.region)
        regiones = lista
    }

    function accion(expr) {
        Quickshell.execDetached(["hyprctl", "dispatch", expr])
    }
    // Minimizar = mandar al workspace especial SIN seguirla.
    // Ojo Hyprland 0.57 Lua: window.move no tiene campo `silent`
    // (se ignora sin error y la vista sigue a la ventana, que
    // queda visible en el especial encima del escritorio: el
    // fallo del video de Angel). Lo correcto es follow = false.
    // Si el especial ya estaba visible (bug anterior o chip
    // abierto), se esconde tras mover: minimizar siempre deja
    // la ventana fuera de pantalla, solo en el dock.
    function minimizar(addr) {
        Quickshell.execDetached(["bash", "-c",
            "addr=\"$1\"; "
            + "hyprctl dispatch \"hl.dsp.window.move({ workspace = \\\"special:minimizadas\\\", follow = false, window = \\\"address:$addr\\\" })\"; "
            + "if hyprctl monitors -j | grep -q 'special:minimizadas'; then "
            + "hyprctl dispatch 'hl.dsp.workspace.toggle_special(\"minimizadas\")'; fi",
            "selene-minimizar", addr])
    }
    // Arrastrar/maximizar actuan sobre la activa: enfocar ESA
    // ventana primero, en la misma orden, para no tocar otra.
    function enfocarY(addr, expr) {
        Quickshell.execDetached(["bash", "-c",
            "hyprctl dispatch 'hl.dsp.focus({ window = \"address:" + addr + "\" })'; "
            + "hyprctl dispatch '" + expr + "'"])
    }

    component BotonVentana: Rectangle {
        property string simbolo: ""
        property color colorSuave: "#28c840"
        property color colorHover: "#58e875"
        signal pulsado()
        width: 20; height: 20; radius: 10
        color: raton.containsMouse ? colorHover : colorSuave
        opacity: raton.containsMouse ? 0.98 : 0.88
        scale: raton.containsMouse ? 1.12 : 1.0
        border.color: "#66ffffff"; border.width: 1
        Behavior on color { ColorAnimation { duration: 130 } }
        Behavior on scale {
            NumberAnimation { duration: 130; easing.type: Easing.OutCubic }
        }
        Rectangle {
            anchors { top: parent.top; left: parent.left; right: parent.right; margins: 2 }
            height: 6; radius: 4
            color: "#55ffffff"
        }
        Text {
            anchors.centerIn: parent
            visible: raton.containsMouse
            text: simbolo
            color: "#1d0f33"
            font { family: Theme.fuente; pixelSize: 11; bold: true }
        }
        MouseArea {
            id: raton
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: parent.pulsado()
        }
    }

    Repeater {
        id: filas
        model: Ventanas.clientes
        onItemAdded: ventana.recogerRegiones()
        onItemRemoved: Qt.callLater(ventana.recogerRegiones)
        delegate: Item {
            id: filaVentana
            required property var modelData
            readonly property string addr: modelData.address || ""
            readonly property var geo: {
                var gs = Ventanas.geometrias
                for (var i = 0; i < gs.length; i++)
                    if (gs[i].address === filaVentana.addr) return gs[i]
                return null
            }
            readonly property bool esActiva: !!(Ventanas.activa
                && Ventanas.activa.address === filaVentana.addr)
            // No mostrar botones de una ventana tapada por otra mas
            // al frente (focusHistoryID menor) sobre su esquina.
            readonly property bool tapada: {
                if (!geo) return true
                var gs = Ventanas.geometrias
                for (var i = 0; i < gs.length; i++) {
                    var o = gs[i]
                    if (o.address === filaVentana.addr || o.minimizada
                            || o.focus >= geo.focus) continue
                    if (x < o.x + o.w && x + width > o.x
                            && y < o.y + o.h && y + height > o.y)
                        return true
                }
                return false
            }
            readonly property bool mostrar: !!(geo && geo.mapped
                && !geo.hidden && !geo.minimizada
                && geo.fullscreen !== 2 && geo.w >= 180
                && geo.ws === Ventanas.escritorioActivo && !tapada)

            readonly property string titulo: modelData._titulo
                || modelData._clase || ""
            width: geo ? Math.max(Math.min(geo.w,
                ventana.width - Math.max(geo.x, 0)), 0) : 0
            height: 36
            x: geo ? Math.max(geo.x, 0) : 0
            // Pegada al borde superior sin hueco si hay sitio: no
            // tapa el contenido ni la barra propia de la app. Sin
            // sitio (maximizada) se apoya en el borde.
            y: geo ? (geo.y >= height + 8 ? geo.y - height
                                      : Math.max(geo.y, 0)) : 0
            visible: mostrar
            opacity: esActiva ? 1.0 : 0.72
            Behavior on opacity { NumberAnimation { duration: 160 } }
            onVisibleChanged: ventana.recogerRegiones()

            property Region region: Region {
                x: filaVentana.x; y: filaVentana.y
                width: filaVentana.visible ? filaVentana.width : 0
                height: filaVentana.visible ? filaVentana.height : 0
            }

            Item {
                anchors.fill: parent
                clip: true
                Rectangle {
                    anchors { top: parent.top; left: parent.left
                              right: parent.right }
                    height: parent.height + Theme.radio
                    radius: Theme.radio
                    color: Theme.panelSolido
                    opacity: filaVentana.esActiva ? 1.0 : 0.82
                }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.SizeAllCursor
                    onPressed: ventana.enfocarY(filaVentana.addr,
                        'hl.dsp.window.drag()')
                    onDoubleClicked: ventana.enfocarY(filaVentana.addr,
                        'hl.dsp.window.fullscreen({ mode = "maximized" })')
                }
                Rectangle {
                    id: chipApp
                    anchors { left: parent.left; verticalCenter: parent.verticalCenter }
                    anchors.leftMargin: 8
                    width: 22; height: 22; radius: 7
                    color: "#22ffffff"
                    opacity: 0.9
                    Text {
                        anchors.centerIn: parent
                        text: (filaVentana.modelData._clase || "?")
                            .charAt(0).toUpperCase()
                        color: "#ffffff"
                        font { family: Theme.fuente; pixelSize: 12; bold: true }
                    }
                }
                Text {
                    anchors { left: chipApp.right; right: trio.left
                              verticalCenter: parent.verticalCenter }
                    anchors.leftMargin: 8; anchors.rightMargin: 8
                    text: filaVentana.titulo
                    elide: Text.ElideMiddle
                    color: filaVentana.esActiva
                        ? Theme.texto : Theme.textoSuave
                    font { family: Theme.fuente; pixelSize: 12
                           bold: filaVentana.esActiva }
                }
                Row {
                    id: trio
                    anchors { right: parent.right
                              verticalCenter: parent.verticalCenter }
                    anchors.rightMargin: 8
                    spacing: 8
                    BotonVentana {
                        colorSuave: "#ff5f57"; colorHover: "#ff817b"
                        simbolo: "✕"
                        onPulsado: ventana.accion(
                            'hl.dsp.window.close({ window = "address:'
                            + filaVentana.addr + '" })')
                    }
                    BotonVentana {
                        colorSuave: "#febc2e"; colorHover: "#ffd166"
                        simbolo: "—"
                        onPulsado: ventana.minimizar(filaVentana.addr)
                    }
                    BotonVentana {
                        colorSuave: "#28c840"; colorHover: "#58e875"
                        simbolo: "▢"
                        onPulsado: ventana.enfocarY(filaVentana.addr,
                            'hl.dsp.window.fullscreen({ mode = "maximized" })')
                    }
                }
            }
        }
    }

    // Chip de minimizadas, misma superficie.
    Rectangle {
        id: chipMin
        anchors { top: parent.top; right: parent.right }
        anchors.topMargin: 50; anchors.rightMargin: 12
        width: etiquetaMin.implicitWidth + 18; height: 32; radius: 9
        visible: Ventanas.minimizadas > 0
        color: ratonMin.containsMouse ? Theme.acento1 : Theme.panelSolido
        border.color: Theme.borde; border.width: 1
        onVisibleChanged: ventana.recogerRegiones()
        property Region region: Region {
            x: chipMin.x; y: chipMin.y
            width: chipMin.visible ? chipMin.width : 0
            height: chipMin.visible ? chipMin.height : 0
        }
        Text {
            id: etiquetaMin
            anchors.centerIn: parent
            text: "▾ Minimizada" + (Ventanas.minimizadas > 1
                ? "s (" + Ventanas.minimizadas + ")" : "")
            color: Theme.texto
            font { family: Theme.fuente; pixelSize: 12; bold: true }
        }
        MouseArea {
            id: ratonMin
            anchors.fill: parent
            hoverEnabled: true
            onClicked: ventana.accion(
                'hl.dsp.workspace.toggle_special("minimizadas")')
        }
    }
}
