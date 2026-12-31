import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower

// Barra superior Selene v3.16: personalizable desde Ajustes >
// Personalizacion (iconos visibles, etiquetas con nombre/numero,
// tamano, reloj 12/24 h) via Preferencias.qml, al instante.
// Por defecto solo iconos, sin nombres ni numeros (orden Angel
// 31 dic); el dato completo va en tooltip al pasar el mouse.
// [logo Selene = menu de aplicaciones] workspaces | clima+reloj |
// wifi, bluetooth, volumen, brillo, bateria, actualizaciones,
// cortafuegos, ajustes, sesion. Wifi/bluetooth/volumen/brillo/
// bateria abren Controles.qml; la rueda sobre volumen/brillo ajusta.
PanelWindow {
    id: bar
    anchors { top: true; left: true; right: true }
    // Superficie mas alta para que el tooltip bajo la barra no se
    // recorte; exclusiveZone conserva los 42 px de la barra y la
    // mascara solo abre la franja del tooltip al pasar el mouse.
    readonly property int altoZona: Math.round(42 * Preferencias.escalaBarra)
    implicitHeight: altoZona + 46
    exclusiveZone: altoZona
    mask: Region {
        x: 0; y: 0
        width: bar.width
        height: bar.tooltipTexto !== "" ? bar.altoZona + 46 : bar.altoZona
    }
    color: "transparent"
    property string tooltipTexto: ""
    property real tooltipX: 0
    function mostrarTooltip(texto, item) {
        tooltipTexto = texto
        tooltipX = item.mapToItem(null, 0, 0).x + item.width / 2
    }
    function ocultarTooltip() { tooltipTexto = "" }
    signal menuClicked()
    signal calendarioClicked()
    signal controlesClicked()
    signal actualizacionesClicked()
    signal cortafuegosClicked()
    signal dashboardClicked()
    signal sesionClicked()

    property string wifiTexto: "Wi-Fi"
    property bool wifiActivo: false
    property bool btActivo: false
    property int brilloPct: -1

    // Estado real de red/bluetooth/brillo, refrescado cada 5 s.
    Process {
        id: estado
        command: ["bash", "-c",
            "echo \"WIFI|$(nmcli -t -f STATE general 2>/dev/null)\"; " +
            "echo \"SSID|$(nmcli -t -f ACTIVE,SSID dev wifi 2>/dev/null | awk -F: '$1==\\\"yes\\\"{print $2; exit}')\"; " +
            "echo \"BT|$(bluetoothctl show 2>/dev/null | awk '/Powered:/{print $2}')\"; " +
            "echo \"BRILLO|$(brightnessctl -m 2>/dev/null | awk -F, '{gsub(/%/,\"\",$4); print $4}')\""]
        stdout: StdioCollector {
            onStreamFinished: {
                for (var linea of text.trim().split("\n")) {
                    var p = linea.split("|")
                    if (p[0] === "WIFI") bar.wifiActivo = (p[1] || "").includes("connected")
                    else if (p[0] === "SSID") bar.wifiTexto = p[1] ? p[1] : "Wi-Fi"
                    else if (p[0] === "BT") bar.btActivo = p[1] === "yes"
                    else if (p[0] === "BRILLO") bar.brilloPct = parseInt(p[1]) || -1
                }
            }
        }
    }
    Timer {
        interval: 5000; running: true; repeat: true; triggeredOnStart: true
        onTriggered: if (!estado.running) estado.running = true
    }

    component BotonBarra : Rectangle {
        id: btn
        property string etiqueta: ""
        property string textoEtiqueta: ""
        property string tooltip: ""
        property bool activo: true
        signal pulsado()
        signal rueda(int direccion)
        implicitWidth: Math.round(34 * Preferencias.escalaBarra)
            + (Preferencias.barraEtiquetas && textoEtiqueta !== ""
               ? textoNombre.implicitWidth + 8 : 0)
        height: Math.round(28 * Preferencias.escalaBarra); radius: 9
        color: ratonBtn.containsMouse ? Theme.acento2 : "transparent"
        border.color: Theme.borde; border.width: 1
        Row {
            anchors.centerIn: parent
            spacing: 5
            Text {
                text: btn.etiqueta
                color: btn.activo ? Theme.texto : Theme.textoSuave
                font { family: Theme.fuente
                       pixelSize: Math.round(15 * Preferencias.escalaBarra) }
            }
            Text {
                id: textoNombre
                visible: Preferencias.barraEtiquetas && btn.textoEtiqueta !== ""
                text: btn.textoEtiqueta
                color: btn.activo ? Theme.texto : Theme.textoSuave
                font { family: Theme.fuente
                       pixelSize: Math.round(12 * Preferencias.escalaBarra) }
            }
        }
        MouseArea {
            id: ratonBtn
            anchors.fill: parent
            hoverEnabled: true
            onEntered: if (btn.tooltip !== "") bar.mostrarTooltip(btn.tooltip, btn)
            onExited: bar.ocultarTooltip()
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            onClicked: mouse => {
                if (mouse.button === Qt.RightButton) btn.rueda(0)
                else btn.pulsado()
            }
            onWheel: wheel => btn.rueda(wheel.angleDelta.y > 0 ? 1 : -1)
        }
    }

    Rectangle {
        anchors.top: parent.top; anchors.left: parent.left; anchors.right: parent.right
        height: Math.round(30 * Preferencias.escalaBarra)
        anchors.margins: 6
        radius: Theme.radio
        color: Theme.panel
        border.color: Theme.borde
        border.width: 1

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 8
            anchors.rightMargin: 10
            spacing: 8

            // MENU PRINCIPAL: logo Selene en la esquina, como en las
            // distros. Clic abre/cierra el menu de aplicaciones.
            Rectangle {
                visible: Preferencias.barraLogo
                implicitWidth: filaMenu.implicitWidth + 16
                height: Math.round(30 * Preferencias.escalaBarra); radius: 10
                color: ratonMenu.containsMouse ? Theme.acento2 : Theme.panelSolido
                border.color: Theme.acento1; border.width: 1
                Row {
                    id: filaMenu
                    anchors.centerIn: parent
                    spacing: 7
                    Image {
                        anchors.verticalCenter: parent.verticalCenter
                        width: 22; height: 22
                        source: Qt.resolvedUrl("logo-selene-os.png")
                        sourceClipRect: Qt.rect(90, 95, 330, 220)
                        fillMode: Image.PreserveAspectFit
                        smooth: true
                    }
                }
                MouseArea {
                    id: ratonMenu
                    anchors.fill: parent
                    hoverEnabled: true
                    onEntered: bar.mostrarTooltip("Menú de aplicaciones", parent)
                    onExited: bar.ocultarTooltip()
                    onClicked: bar.menuClicked()
                }
            }

            Row {
                visible: Preferencias.barraEscritorios
                spacing: 6
                Repeater {
                    model: Hyprland.workspaces
                    Rectangle {
                        required property var modelData
                        width: 26; height: 24; radius: 8
                        color: modelData.active ? Theme.acento2 : "transparent"
                        border.color: modelData.active ? Theme.acento1 : Theme.borde
                        Text {
                            anchors.centerIn: parent
                            text: modelData.active ? "●" : "○"
                            color: modelData.active ? Theme.texto : Theme.textoSuave
                            font.family: Theme.fuente; font.pixelSize: 12
                        }
                        MouseArea {
                            anchors.fill: parent
                            onClicked: modelData.activate()
                        }
                    }
                }
            }

            Item { Layout.fillWidth: true }
            Item {
                visible: Preferencias.barraClima
                implicitWidth: climaBarra.implicitWidth
                implicitHeight: climaBarra.implicitHeight
                Clima { id: climaBarra }
            }
            Text {
                id: reloj
                visible: Preferencias.barraReloj
                color: Theme.texto
                font.family: Theme.fuente
                font.pixelSize: Math.round(13 * Preferencias.escalaBarra)
                font.bold: true
                Timer {
                    interval: 1000; running: true; repeat: true; triggeredOnStart: true
                    onTriggered: reloj.text = Qt.formatDateTime(new Date(),
                        Preferencias.reloj24h ? "ddd dd MMM  hh:mm"
                                              : "ddd dd MMM  h:mm AP")
                }
                MouseArea { anchors.fill: parent; onClicked: bar.calendarioClicked() }
            }
            Item { Layout.fillWidth: true }

            BotonBarra {
                visible: Preferencias.barraWifi
                textoEtiqueta: bar.wifiTexto
                etiqueta: bar.wifiActivo ? "󰖩" : "󰖪"
                tooltip: bar.wifiActivo ? "Wi-Fi: " + bar.wifiTexto : "Wi-Fi sin conexión"
                activo: bar.wifiActivo
                onPulsado: bar.controlesClicked()
            }
            BotonBarra {
                visible: Preferencias.barraBluetooth
                textoEtiqueta: "BT"
                etiqueta: bar.btActivo ? "󰂯" : "󰂲"
                tooltip: bar.btActivo ? "Bluetooth activado" : "Bluetooth desactivado"
                activo: bar.btActivo
                onPulsado: bar.controlesClicked()
            }
            BotonBarra {
                visible: Preferencias.barraVolumen
                textoEtiqueta: sink && sink.audio
                    ? Math.round(sink.audio.volume * 100) + "%" : ""
                readonly property var sink: Pipewire.defaultAudioSink
                etiqueta: sink && sink.audio && sink.audio.muted ? "󰖁" : "󰕾"
                tooltip: sink && sink.audio
                    ? (sink.audio.muted ? "Volumen silenciado" : "Volumen " + Math.round(sink.audio.volume * 100) + "%")
                    : "Volumen"
                onPulsado: bar.controlesClicked()
                onRueda: direccion => Quickshell.execDetached(["bash", "-c",
                    direccion === 0
                        ? "wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"
                        : "wpctl set-volume -l 1.0 @DEFAULT_AUDIO_SINK@ 5%" + (direccion > 0 ? "+" : "-")])
            }
            BotonBarra {
                visible: Preferencias.barraBrillo && bar.brilloPct >= 0
                textoEtiqueta: bar.brilloPct + "%"
                etiqueta: "󰃠"
                tooltip: "Brillo " + bar.brilloPct + "%"
                onPulsado: bar.controlesClicked()
                onRueda: direccion => {
                    if (direccion !== 0)
                        Quickshell.execDetached(["brightnessctl", "set", direccion > 0 ? "5%+" : "5%-"])
                }
            }
            BotonBarra {
                readonly property var bat: UPower.displayDevice
                visible: Preferencias.barraBateria && bat && bat.isPresent
                textoEtiqueta: bat ? Math.round(bat.percentage * 100) + "%" : ""
                etiqueta: "󰁹"
                tooltip: bat ? "Batería " + Math.round(bat.percentage * 100) + "%" : "Batería"
                onPulsado: bar.controlesClicked()
            }
            BotonBarra {
                visible: Preferencias.barraActualizaciones
                textoEtiqueta: "Actualizaciones"
                etiqueta: "󰚰"
                tooltip: "Actualizaciones"
                onPulsado: bar.actualizacionesClicked()
            }
            BotonBarra {
                visible: Preferencias.barraCortafuegos
                textoEtiqueta: "Cortafuegos"
                etiqueta: "󰒃"
                tooltip: "Cortafuegos"
                onPulsado: bar.cortafuegosClicked()
            }
            BotonBarra {
                visible: Preferencias.barraAjustes
                textoEtiqueta: "Ajustes"
                etiqueta: "󰒓"
                tooltip: "Ajustes"
                onPulsado: bar.dashboardClicked()
            }
            Rectangle {
                visible: Preferencias.barraSesion
                width: 32; height: Math.round(28 * Preferencias.escalaBarra); radius: 9
                color: ratonSesion.containsMouse ? Theme.acento2 : "transparent"
                border.color: Theme.acento1; border.width: 1
                Text {
                    anchors.centerIn: parent
                    text: "󰐥"
                    color: Theme.acento1
                    font.family: Theme.fuente; font.pixelSize: 14
                }
                MouseArea {
                    id: ratonSesion
                    anchors.fill: parent
                    hoverEnabled: true
                    onEntered: bar.mostrarTooltip("Sesión", parent)
                    onExited: bar.ocultarTooltip()
                    onClicked: bar.sesionClicked()
                }
            }
        }
    }

    // Tooltip bajo la barra, centrado en el icono, sin salirse.
    Rectangle {
        visible: bar.tooltipTexto !== ""
        x: Math.max(6, Math.min(bar.width - width - 6, bar.tooltipX - width / 2))
        y: bar.altoZona + 2
        width: textoTooltip.implicitWidth + 18; height: 28; radius: 9
        color: Theme.panelSolido; border.color: Theme.borde; border.width: 1
        Text {
            id: textoTooltip
            anchors.centerIn: parent
            text: bar.tooltipTexto
            color: Theme.texto
            font.family: Theme.fuente; font.pixelSize: 12
        }
    }
}
