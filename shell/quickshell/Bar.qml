import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower

// Barra superior Selene v3.13: solo iconos, sin nombres ni numeros;
// el dato completo va en tooltip al pasar el mouse (orden Angel 31 dic).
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
    implicitHeight: 88
    exclusiveZone: 42
    mask: Region {
        x: 0; y: 0
        width: bar.width
        height: bar.tooltipTexto !== "" ? 88 : 42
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
        property string tooltip: ""
        property bool activo: true
        signal pulsado()
        signal rueda(int direccion)
        implicitWidth: 34
        height: 28; radius: 9
        color: ratonBtn.containsMouse ? Theme.acento2 : "transparent"
        border.color: Theme.borde; border.width: 1
        Text {
            id: textoBtn
            anchors.centerIn: parent
            text: btn.etiqueta
            color: btn.activo ? Theme.texto : Theme.textoSuave
            font { family: Theme.fuente; pixelSize: 15 }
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
        height: 30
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
                implicitWidth: filaMenu.implicitWidth + 16
                height: 30; radius: 10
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
            Clima {}
            Text {
                id: reloj
                color: Theme.texto
                font.family: Theme.fuente; font.pixelSize: 13; font.bold: true
                Timer {
                    interval: 1000; running: true; repeat: true; triggeredOnStart: true
                    onTriggered: reloj.text = Qt.formatDateTime(new Date(), "ddd dd MMM  hh:mm")
                }
                MouseArea { anchors.fill: parent; onClicked: bar.calendarioClicked() }
            }
            Item { Layout.fillWidth: true }

            BotonBarra {
                etiqueta: bar.wifiActivo ? "󰖩" : "󰖪"
                tooltip: bar.wifiActivo ? "Wi-Fi: " + bar.wifiTexto : "Wi-Fi sin conexión"
                activo: bar.wifiActivo
                onPulsado: bar.controlesClicked()
            }
            BotonBarra {
                etiqueta: bar.btActivo ? "󰂯" : "󰂲"
                tooltip: bar.btActivo ? "Bluetooth activado" : "Bluetooth desactivado"
                activo: bar.btActivo
                onPulsado: bar.controlesClicked()
            }
            BotonBarra {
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
                visible: bar.brilloPct >= 0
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
                visible: bat && bat.isPresent
                etiqueta: "󰁹"
                tooltip: bat ? "Batería " + Math.round(bat.percentage * 100) + "%" : "Batería"
                onPulsado: bar.controlesClicked()
            }
            BotonBarra {
                etiqueta: "󰚰"
                tooltip: "Actualizaciones"
                onPulsado: bar.actualizacionesClicked()
            }
            BotonBarra {
                etiqueta: "󰒃"
                tooltip: "Cortafuegos"
                onPulsado: bar.cortafuegosClicked()
            }
            BotonBarra {
                etiqueta: "󰒓"
                tooltip: "Ajustes"
                onPulsado: bar.dashboardClicked()
            }
            Rectangle {
                width: 32; height: 28; radius: 9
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
        y: 44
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
