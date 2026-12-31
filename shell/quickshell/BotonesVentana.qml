import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Io

// Botones de ventana Selene (28 dic 2026, pedido de Angel tras la
// prueba fisica v3.4): Hyprland no dibuja barra de titulo, asi que
// ninguna app (kitty, Firefox, Thunar...) tenia botones de
// minimizar/maximizar/cerrar con el raton. Esta pastilla flotante
// aparece pegada a la esquina superior derecha DE LA VENTANA ACTIVA
// (geometria at/size de hyprctl activewindow, correccion 31 dic 2026:
// antes estaba anclada a la esquina de la pantalla con margen fijo y
// en la foto de Angel flotaba dentro del contenido, lejos de la
// esquina de la ventana) y actua sobre ella con hyprctl:
//   —  minimizar: manda la ventana a special:minimizadas
//   ▢  maximizar/restaurar: fullscreen 1 (maximize de Hyprland)
//   ✕  cerrar: killactive
// Si hay ventanas minimizadas, la pastilla muestra cuantas y al
// tocar ese chip las trae de vuelta (togglespecialworkspace).
// En pantalla completa real (juego) se oculta: cero costo gamer.
PanelWindow {
    id: ventana
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.namespace: "selene-botones-ventana"
    // CORRECCION v3.17 (31 dic 2026, Angel: botones fuera de lugar):
    // sin exclusionMode Ignore, el compositor desplazaba esta
    // superficie hacia abajo por la zona exclusiva de la barra
    // superior (42 px), asi que los margenes absolutos calculados
    // desde hyprctl caian 42 px dentro del contenido de la ventana.
    // Con Ignore los margenes son coordenadas reales de pantalla.
    exclusionMode: ExclusionMode.Ignore
    // Anclada arriba-izquierda de la PANTALLA solo como sistema de
    // coordenadas: los margenes se calculan desde la esquina superior
    // derecha de la ventana activa, asi los botones quedan en su
    // esquina (maximizada o flotante), nunca en medio del contenido.
    anchors { top: true; left: true }
    margins {
        // 6 px bajo el borde superior real de la ventana activa.
        top: geometriaValida ? Math.max(ventanaY + 6, 0) : 50
        // Borde derecho de los botones a 16 px del borde derecho de
        // la ventana (8 de margen + 8 de relleno interno de la fila).
        left: geometriaValida
            ? Math.max(ventanaX + ventanaAncho - implicitWidth - 8, 0)
            : 12
    }
    implicitWidth: fila.implicitWidth + 16
    implicitHeight: 34
    color: "transparent"
    exclusiveZone: 0
    visible: hayActiva || minimizadas > 0

    property bool hayActiva: false
    property bool pantallaCompleta: false
    property int minimizadas: 0
    property string titulo: ""
    // Geometria de la ventana activa (hyprctl activewindow: at/size).
    // Se conserva la ultima valida: al minimizar, el chip de
    // minimizadas queda donde estaba la ventana.
    property bool geometriaValida: false
    property int ventanaX: 0
    property int ventanaY: 0
    property int ventanaAncho: 0

    Process {
        id: lector
        // Sin python3 por sondeo: ambos JSON se parsean aqui en QML.
        command: ["bash", "-c",
            "hyprctl activewindow -j 2>/dev/null; echo ---; " +
            "hyprctl workspaces -j 2>/dev/null"]
        stdout: StdioCollector {
            onStreamFinished: {
                var partes = text.split("---")
                try {
                    var a = JSON.parse(partes[0])
                    ventana.hayActiva = !!(a && a.class)
                    ventana.pantallaCompleta = !!(a && a.fullscreen === 2)
                    ventana.titulo = (a && a.title) ? a.title : ""
                    if (ventana.hayActiva && a.at && a.size
                            && a.size[0] > 0 && a.size[1] > 0) {
                        ventana.ventanaX = a.at[0]
                        ventana.ventanaY = a.at[1]
                        ventana.ventanaAncho = a.size[0]
                        ventana.geometriaValida = true
                    }
                } catch (e) { ventana.hayActiva = false }
                try {
                    var ws = JSON.parse(partes[1])
                    var total = 0
                    for (var i = 0; i < ws.length; i++)
                        if (ws[i].name === "special:minimizadas")
                            total += ws[i].windows || 0
                    ventana.minimizadas = total
                } catch (e) { ventana.minimizadas = 0 }
                if (ventana.pantallaCompleta) ventana.hayActiva = false
            }
        }
    }
    Timer {
        // 300 ms: los botones siguen foco/movimiento sin quedarse
        // sobre la ventana anterior (antes 600 con python3 extra).
        interval: 300; running: true; repeat: true; triggeredOnStart: true
        onTriggered: if (!lector.running) lector.running = true
    }

    function accion(expr) {
        // Hyprland 0.57 lua: dispatch con expresion hl.dsp (keyword/dispatch clasico muertos)
        Quickshell.execDetached(["hyprctl", "dispatch", expr])
    }

    // Botones de cristal del paquete de Carlos, corregidos:
    // rojo/amarillo/verde en ese orden, sin burbuja grande detras.
    // El cristal va en cada boton: color translucido, borde claro,
    // brillo superior y blur de Hyprland solo detras del boton
    // (layerrule selene-botones-ventana con ignorealpha).
    component BotonVentana: Rectangle {
        property string simbolo: ""
        property bool peligro: false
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
        // Brillo superior del cristal.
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

    // Sin burbuja ni pastilla: los tres botones van directos,
    // integrados en la franja superior de la ventana.
    Item {
        anchors.fill: parent
        Row {
            id: fila
            anchors.centerIn: parent
            spacing: 8
            // Chip de minimizadas: tocar trae la ventana de vuelta
            Rectangle {
                visible: ventana.minimizadas > 0
                width: etiquetaMin.implicitWidth + 18; height: 32; radius: 9
                color: ratonMin.containsMouse ? Theme.acento1 : Theme.panelSolido
                border.color: Theme.borde; border.width: 1
                Text {
                    id: etiquetaMin
                    anchors.centerIn: parent
                    text: "▾ Minimizada" + (ventana.minimizadas > 1
                        ? "s (" + ventana.minimizadas + ")" : "")
                    color: Theme.texto
                    font { family: Theme.fuente; pixelSize: 12; bold: true }
                }
                MouseArea {
                    id: ratonMin
                    anchors.fill: parent
                    hoverEnabled: true
                    onClicked: ventana.accion('hl.dsp.workspace.toggle_special("minimizadas")')
                }
            }
            // Asa de arrastre (v3.17, Angel: las ventanas no se
            // dejaban arrastrar): Hyprland no dibuja barra de titulo
            // y arrastrar el contenido de kitty/Steam no mueve la
            // ventana. Mantener presionada esta asa y mover el raton
            // arrastra la ventana activa, sin teclas. ALT+arrastrar
            // y SUPER+arrastrar siguen valiendo en cualquier punto.
            Rectangle {
                visible: ventana.hayActiva
                width: 30; height: 20; radius: 10
                color: ratonAsa.containsMouse ? "#5a4a8a" : "#33265c"
                opacity: 0.92
                border.color: "#66ffffff"; border.width: 1
                Text {
                    anchors.centerIn: parent
                    text: "⠿"
                    color: "#ffffff"
                    font { family: Theme.fuente; pixelSize: 13; bold: true }
                }
                MouseArea {
                    id: ratonAsa
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.SizeAllCursor
                    onPressed: ventana.accion('hl.dsp.window.drag()')
                }
            }
            BotonVentana {
                visible: ventana.hayActiva
                colorSuave: "#ff5f57"
                colorHover: "#ff817b"
                simbolo: "✕"
                peligro: true
                onPulsado: ventana.accion('hl.dsp.window.close()')
            }
            BotonVentana {
                visible: ventana.hayActiva
                colorSuave: "#febc2e"
                colorHover: "#ffd166"
                simbolo: "—"
                onPulsado: ventana.accion(
                    'hl.dsp.window.move({ workspace = "special:minimizadas", silent = true })')
            }
            BotonVentana {
                visible: ventana.hayActiva
                colorSuave: "#28c840"
                colorHover: "#58e875"
                simbolo: "▢"
                onPulsado: ventana.accion('hl.dsp.window.fullscreen({ mode = "maximized" })')
            }
        }
    }
}
