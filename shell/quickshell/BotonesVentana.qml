import QtQuick
import Quickshell
import Quickshell.Wayland

// Botones de ventana Selene: Hyprland no dibuja barra de titulo,
// asi que ninguna app tenia botones de minimizar/maximizar/cerrar
// con el raton.
// v3.35 (Angel, 31 dic 2026: "botones independientes cada ventana,
// no uno corriendo"): antes habia UNA sola pastilla que corria
// detras de la ventana activa. Ahora CADA ventana abierta del
// escritorio activo tiene sus propios botones rojo/amarillo/verde
// y su asa de arrastre, pegados a su esquina superior derecha, y
// cada boton actua sobre SU ventana (por address), no sobre la
// activa. La ventana activa los muestra a plena opacidad y las
// demas atenuados. En pantalla completa real (juego) se ocultan:
// cero costo gamer. Posicion desde Ventanas.geometrias (sondeo
// compartido 500 ms, sin sondeo propio); el modelo es
// Ventanas.clientes, que solo cambia si cambia algo visible, asi
// los delegados no se recrean en cada sondeo.
Item {
    id: raiz

    function accion(expr) {
        Quickshell.execDetached(["hyprctl", "dispatch", expr])
    }
    // Maximizar y arrastrar actuan sobre la ventana activa en
    // Hyprland: primero se enfoca ESA ventana y despues la accion,
    // en la misma orden, para que el boton de una ventana inactiva
    // no maximice ni arrastre otra.
    function enfocarY(addr, expr) {
        Quickshell.execDetached(["bash", "-c",
            "hyprctl dispatch 'hl.dsp.focus({ window = \"address:" + addr + "\" })'; "
            + "hyprctl dispatch '" + expr + "'"])
    }

    // Botones de cristal: rojo/amarillo/verde en ese orden, sin
    // burbuja grande detras.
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

    // Una superficie por ventana abierta, cada una en la esquina
    // superior derecha de SU ventana.
    Variants {
        model: Ventanas.clientes
        delegate: Component {
            PanelWindow {
                id: botones
                required property var modelData
                readonly property string addr: modelData.address || ""
                readonly property var geo: {
                    var gs = Ventanas.geometrias
                    for (var i = 0; i < gs.length; i++)
                        if (gs[i].address === botones.addr) return gs[i]
                    return null
                }
                readonly property bool esActiva: !!(Ventanas.activa
                    && Ventanas.activa.address === botones.addr)
                readonly property bool mostrar: !!(botones.geo
                    && botones.geo.mapped && !botones.geo.hidden
                    && !botones.geo.minimizada
                    && botones.geo.fullscreen !== 2
                    && botones.geo.w >= 180
                    && Ventanas.activa && Ventanas.activa.workspace
                    && botones.geo.ws === Ventanas.activa.workspace.id)

                WlrLayershell.layer: WlrLayer.Top
                WlrLayershell.namespace: "selene-botones-ventana"
                exclusionMode: ExclusionMode.Ignore
                anchors { top: true; left: true }
                margins {
                    top: botones.geo ? Math.max(botones.geo.y + 6, 0) : 50
                    left: botones.geo
                        ? Math.max(botones.geo.x + botones.geo.w - implicitWidth - 8, 0)
                        : 12
                }
                implicitWidth: fila.implicitWidth + 16
                implicitHeight: 34
                color: "transparent"
                exclusiveZone: 0
                visible: botones.mostrar
                opacity: botones.esActiva ? 1.0 : 0.55
                Behavior on opacity { NumberAnimation { duration: 160 } }

                Row {
                    id: fila
                    anchors.centerIn: parent
                    spacing: 8
                    Rectangle {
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
                            onPressed: raiz.enfocarY(botones.addr,
                                'hl.dsp.window.drag()')
                        }
                    }
                    BotonVentana {
                        colorSuave: "#ff5f57"
                        colorHover: "#ff817b"
                        simbolo: "✕"
                        onPulsado: raiz.accion(
                            'hl.dsp.window.close({ window = "address:'
                            + botones.addr + '" })')
                    }
                    BotonVentana {
                        colorSuave: "#febc2e"
                        colorHover: "#ffd166"
                        simbolo: "—"
                        onPulsado: raiz.accion(
                            'hl.dsp.window.move({ workspace = "special:minimizadas", silent = true, window = "address:'
                            + botones.addr + '" })')
                    }
                    BotonVentana {
                        colorSuave: "#28c840"
                        colorHover: "#58e875"
                        simbolo: "▢"
                        onPulsado: raiz.enfocarY(botones.addr,
                            'hl.dsp.window.fullscreen({ mode = "maximized" })')
                    }
                }
            }
        }
    }

    // Chip de minimizadas: tocarlo las trae de vuelta (tambien
    // estan en el dock, una entrada por ventana).
    PanelWindow {
        WlrLayershell.layer: WlrLayer.Top
        WlrLayershell.namespace: "selene-botones-ventana"
        exclusionMode: ExclusionMode.Ignore
        anchors { top: true; right: true }
        margins { top: 50; right: 12 }
        implicitWidth: etiquetaMin.implicitWidth + 18
        implicitHeight: 32
        color: "transparent"
        exclusiveZone: 0
        visible: Ventanas.minimizadas > 0
        Rectangle {
            anchors.fill: parent
            radius: 9
            color: ratonMin.containsMouse ? Theme.acento1 : Theme.panelSolido
            border.color: Theme.borde; border.width: 1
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
                onClicked: raiz.accion(
                    'hl.dsp.workspace.toggle_special("minimizadas")')
            }
        }
    }
}
