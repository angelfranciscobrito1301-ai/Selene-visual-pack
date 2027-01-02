import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower

// Barra Selene v3.31: iconos sin cajita ni circulo, uno al lado
// del otro (orden Angel 31 dic); al pasar el mouse solo cambia el
// color del icono. Base v3.25: campana de notificaciones (centro con
// historial). Base v3.21: modo edicion desde Ajustes > Personalizacion
// (posicion arriba/abajo/lateral izquierda-derecha/central flotante,
// transparencia, color de fondo y de acento, iconos, etiquetas,
// tamano, reloj 12/24 h) via Preferencias.qml, al instante.
// Base v3.16: personalizable desde Ajustes >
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
    readonly property string posicion: Preferencias.barraPosicion
    readonly property bool vertical: Preferencias.barraVertical
    anchors {
        top: bar.posicion !== "abajo"
        bottom: bar.posicion !== "arriba" && bar.posicion !== "central"
        left: bar.posicion !== "derecha"
        right: bar.posicion !== "izquierda"
    }
    // Superficie mas grande para que el tooltip junto a la barra no
    // se recorte; exclusiveZone conserva la franja de la barra y la
    // mascara solo abre la franja del tooltip al pasar el mouse.
    readonly property int altoZona: Math.round(42 * Preferencias.escalaBarra)
    readonly property int anchoZona: Math.round(56 * Preferencias.escalaBarra)
    implicitWidth: vertical ? (menuAbierto ? 280 : anchoZona + 46) : 0
    implicitHeight: vertical ? 0 : (menuAbierto ? 280 : altoZona + 46)
    exclusiveZone: vertical ? anchoZona : altoZona
    mask: Region {
        x: bar.menuAbierto ? 0
           : bar.vertical && bar.posicion === "derecha"
           ? bar.width - (bar.tooltipTexto !== "" ? bar.anchoZona + 46 : bar.anchoZona) : 0
        y: bar.menuAbierto ? 0
           : !bar.vertical && bar.posicion === "abajo"
           ? bar.height - (bar.tooltipTexto !== "" ? bar.altoZona + 46 : bar.altoZona) : 0
        width: bar.menuAbierto ? bar.width
               : bar.vertical
               ? (bar.tooltipTexto !== "" ? bar.anchoZona + 46 : bar.anchoZona)
               : bar.width
        height: bar.menuAbierto ? bar.height
                : bar.vertical ? bar.height
                : (bar.tooltipTexto !== "" ? bar.altoZona + 46 : bar.altoZona)
    }
    color: "transparent"
    // Fondo y acento del modo edicion: "tema" sigue a Theme.qml; un
    // color elegido se tiñe con la opacidad elegida (0 = transparente,
    // los iconos quedan visibles).
    readonly property color colorAcento: Preferencias.barraAcento === "tema"
        ? Theme.acento1 : Qt.color(Preferencias.barraAcento)
    readonly property bool fondoTransparente:
        Preferencias.barraColor === "transparente"
        || Preferencias.barraOpacidad <= 0
    readonly property color colorFondo: {
        var op = Preferencias.barraOpacidad / 100
        if (bar.fondoTransparente)
            return "transparent"
        if (Preferencias.barraColor === "tema")
            return Qt.rgba(Theme.panel.r, Theme.panel.g, Theme.panel.b,
                           Theme.panel.a * op)
        var c = Qt.color(Preferencias.barraColor)
        return Qt.rgba(c.r, c.g, c.b, op * 0.92)
    }
    property string tooltipTexto: ""
    property real tooltipX: 0
    property real tooltipY: 0
    function mostrarTooltip(texto, item) {
        tooltipTexto = texto
        tooltipX = item.mapToItem(null, 0, 0).x + item.width / 2
        tooltipY = item.mapToItem(null, 0, 0).y + item.height / 2
    }
    function ocultarTooltip() { tooltipTexto = "" }
    signal menuClicked()
    signal calendarioClicked()
    signal controlesSeccion(string seccion)
    signal actualizacionesClicked()
    signal cortafuegosClicked()
    signal dashboardClicked()
    signal sesionClicked()
    signal notificacionesClicked()
    signal procesosClicked()
    signal ajustesSeccion(string seccion)
    // Menu contextual (clic derecho en zona vacia de la barra,
    // borrador Carlos integrado dentro de la propia Bar: sin
    // superficie nueva; la superficie crece solo con menu abierto)
    property bool menuAbierto: false
    property real menuX: 0
    property real menuY: 0
    function abrirMenu(x, y) {
        // La superficie crece a 280 al abrir (implicitWidth/Height):
        // clampar contra ese tamano final, no contra el cerrado
        // (88), o menuY quedaba pegado arriba y en barra de abajo
        // el menu nacia fuera de sitio.
        var anchoFinal = bar.vertical ? 280 : bar.width
        var altoFinal = bar.vertical ? bar.height : 280
        menuX = Math.max(6, Math.min(x, anchoFinal - 226))
        menuY = Math.max(6, Math.min(y, altoFinal - 232))
        menuAbierto = true
    }
    // Clic derecho en cualquier punto de la barra. OJO: nunca
    // mapToItem(bar, ...): bar es el PanelWindow (ventana, no
    // Item) y el handler moria con error sin abrir nada (v3.48,
    // Angel: "no hace nada"). Coordenadas a mano: fondoBarra es
    // hijo directo de la superficie, item es descendiente suyo.
    function abrirMenuDesde(item, mouse) {
        var p = item.mapToItem(fondoBarra, mouse.x, mouse.y)
        var x = fondoBarra.x + p.x
        var y = fondoBarra.y + p.y
        if (!bar.vertical)
            y = bar.posicion === "abajo" ? 280 - 36 - 232 : 48
        else if (bar.posicion === "derecha")
            x = 280 - 226
        else
            x = bar.anchoZona + 6
        bar.abrirMenu(x, y)
    }

    property string wifiTexto: "Wi-Fi"
    property bool wifiActivo: false
    property int wifiSenal: -1
    // Icono segun intensidad real: 4/3/2/1 arcos; conectado sin
    // porcentaje fiable = icono generico (nunca vacio ni 0% falso).
    function wifiIcono() {
        if (!wifiActivo) return "󰖪"
        if (wifiSenal >= 75) return "󰤨"
        if (wifiSenal >= 50) return "󰤥"
        if (wifiSenal >= 25) return "󰤢"
        if (wifiSenal >= 10) return "󰤟"
        if (wifiSenal >= 0) return "󰤯"
        return "󰖩"
    }
    // Parseo robusto nmcli: ACTIVE puede venir yes/si/* segun
    // locale/version; SIGNAL 0 o vacio con conexion activa es
    // "desconocido" (v3.36 mostraba vacio + 0%); SSID con dos
    // puntos se respeta; sin SSID se usa el nombre de la conexion.
    function wifiParsear(red, conexion) {
        var ssid = "", senal = -1
        for (var linea of (red || "").split("\n")) {
            var p = linea.split(":")
            if (p.length < 3) continue
            var act = p[0].trim().toLowerCase()
            if (act !== "yes" && act !== "si" && act !== "sí"
                    && act !== "*" && act !== "true") continue
            var s = parseInt(p[1])
            senal = (!isNaN(s) && s > 0) ? Math.min(100, s) : -1
            ssid = p.slice(2).join(":").replace(/\\:/g, ":").trim()
            break
        }
        if (!ssid && conexion) {
            for (var l2 of conexion.split("\n")) {
                var q = l2.split(":")
                if (q.length >= 2 && q[1].indexOf("wireless") >= 0) {
                    ssid = q[0].trim(); break
                }
            }
        }
        bar.wifiSenal = bar.wifiActivo ? senal : -1
        bar.wifiTexto = ssid ? ssid : "Wi-Fi"
    }
    property string _redCruda: ""
    property bool btActivo: false
    property int brilloPct: -1

    // Estado real de red/bluetooth/brillo, refrescado cada 15 s
    // (v3.29 rendimiento: nmcli/bluetoothctl no necesitan mas).
    Process {
        id: estado
        command: ["bash", "-c",
            "echo \"WIFI|$(nmcli -t -f STATE general 2>/dev/null)\"; " +
            "echo \"RED|$(nmcli -t -f ACTIVE,SIGNAL,SSID dev wifi list --rescan no 2>/dev/null | tr '\\n' ';')\"; " +
            "echo \"CONEXION|$(nmcli -t -f NAME,TYPE connection show --active 2>/dev/null | tr '\\n' ';')\"; " +
            "echo \"BT|$(bluetoothctl show 2>/dev/null | awk '/Powered:/{print $2}')\"; " +
            "echo \"BRILLO|$(brightnessctl -m 2>/dev/null | awk -F, '{gsub(/%/,\"\",$4); print $4}')\""]
        stdout: StdioCollector {
            onStreamFinished: {
                for (var linea of text.trim().split("\n")) {
                    var p = linea.split("|")
                    if (p[0] === "WIFI") bar.wifiActivo = (p[1] || "").includes("connected")
                    else if (p[0] === "RED") bar._redCruda = p.slice(1).join("|").split(";").join("\n")
                    else if (p[0] === "CONEXION") bar.wifiParsear(bar._redCruda || "",
                        p.slice(1).join("|").split(";").join("\n"))
                    else if (p[0] === "BT") bar.btActivo = p[1] === "yes"
                    else if (p[0] === "BRILLO") bar.brilloPct = parseInt(p[1]) || -1
                }
            }
        }
    }
    Timer {
        interval: 8000; running: true; repeat: true; triggeredOnStart: true
        onTriggered: if (!estado.running) estado.running = true
    }

    component BotonBarra : Rectangle {
        id: btn
        property string etiqueta: ""
        property string textoEtiqueta: ""
        property string tooltip: ""
        property bool activo: true
        // Volumen/brillo conservan su clic derecho (rueda(0));
        // el resto de iconos abre el menu de personalizacion.
        property bool ruedaDerecha: false
        signal pulsado()
        signal rueda(int direccion)
        Layout.alignment: Qt.AlignCenter
        implicitWidth: Math.round(26 * Preferencias.escalaBarra)
            + (!bar.vertical && Preferencias.barraEtiquetas && textoEtiqueta !== ""
               ? textoNombre.implicitWidth + 8 : 0)
        height: Math.round(28 * Preferencias.escalaBarra); radius: 0
        color: "transparent"
        border.width: 0
        Row {
            anchors.centerIn: parent
            spacing: 5
            Text {
                text: btn.etiqueta
                color: ratonBtn.containsMouse ? bar.colorAcento
                       : btn.activo ? Theme.texto : Theme.textoSuave
                font { family: Theme.fuente
                       pixelSize: Math.round(15 * Preferencias.escalaBarra) }
            }
            Text {
                id: textoNombre
                visible: !bar.vertical && Preferencias.barraEtiquetas
                         && btn.textoEtiqueta !== ""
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
                if (mouse.button === Qt.RightButton) {
                    if (btn.ruedaDerecha) btn.rueda(0)
                    else bar.abrirMenuDesde(btn, mouse)
                } else btn.pulsado()
            }
            onWheel: wheel => btn.rueda(wheel.angleDelta.y > 0 ? 1 : -1)
        }
    }

    Rectangle {
        id: fondoBarra
        // arriba/abajo: franja completa; central: flotante centrada
        // arriba; izquierda/derecha: columna vertical lateral.
        width: bar.vertical ? Math.round(44 * Preferencias.escalaBarra)
               : bar.posicion === "central"
                 ? Math.min(parent.width - 12, 980) : parent.width - 12
        height: bar.vertical ? parent.height - 12
                : Math.round(30 * Preferencias.escalaBarra)
        x: bar.vertical
           ? (bar.posicion === "izquierda" ? 6 : parent.width - width - 6)
           : (parent.width - width) / 2
        y: bar.vertical ? 6
           : bar.posicion === "abajo" ? parent.height - height - 6 : 6
        radius: Theme.radio
        color: bar.colorFondo
        border.color: Qt.rgba(bar.colorAcento.r, bar.colorAcento.g,
                              bar.colorAcento.b,
                              bar.fondoTransparente ? 0
                              : 0.25 + 0.75 * Preferencias.barraOpacidad / 100)
        border.width: bar.fondoTransparente ? 0 : 1
        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.RightButton
            onClicked: mouse => bar.abrirMenuDesde(fondoBarra, mouse)
        }

        GridLayout {
            anchors.fill: parent
            anchors.leftMargin: bar.vertical ? 4 : 8
            anchors.rightMargin: bar.vertical ? 4 : 10
            anchors.topMargin: bar.vertical ? 8 : 0
            anchors.bottomMargin: bar.vertical ? 10 : 0
            columns: bar.vertical ? 1 : -1
            rows: bar.vertical ? -1 : 1
            columnSpacing: 2
            rowSpacing: 2

            // MENU PRINCIPAL: logo Selene en la esquina, como en las
            // distros. Clic abre/cierra el menu de aplicaciones.
            Rectangle {
                visible: Preferencias.barraLogo
                Layout.alignment: Qt.AlignCenter
                implicitWidth: filaMenu.implicitWidth + 4
                height: Math.round(30 * Preferencias.escalaBarra); radius: 0
                color: "transparent"
                border.width: 0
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
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    onClicked: mouse => {
                        if (mouse.button === Qt.RightButton)
                            bar.abrirMenuDesde(parent, mouse)
                        else bar.menuClicked()
                    }
                }
            }

            GridLayout {
                visible: Preferencias.barraEscritorios
                Layout.alignment: Qt.AlignCenter
                columns: bar.vertical ? 1 : -1
                rows: bar.vertical ? -1 : 1
                columnSpacing: 0
                rowSpacing: 0
                Repeater {
                    model: Hyprland.workspaces
                    Rectangle {
                        required property var modelData
                        width: 18; height: 24; radius: 0
                        color: "transparent"
                        border.width: 0
                        Text {
                            anchors.centerIn: parent
                            text: modelData.active ? "●" : "○"
                            color: modelData.active ? bar.colorAcento : Theme.textoSuave
                            font.family: Theme.fuente; font.pixelSize: 12
                        }
                        MouseArea {
                            anchors.fill: parent
                            acceptedButtons: Qt.LeftButton | Qt.RightButton
                            onClicked: mouse => {
                                if (mouse.button === Qt.RightButton)
                                    bar.abrirMenuDesde(parent, mouse)
                                else modelData.activate()
                            }
                        }
                    }
                }
            }

            Item { Layout.fillWidth: true; Layout.fillHeight: true }
            Item {
                visible: Preferencias.barraClima && !bar.vertical
                Layout.alignment: Qt.AlignCenter
                implicitWidth: climaBarra.implicitWidth
                implicitHeight: climaBarra.implicitHeight
                Clima { id: climaBarra }
            }
            Text {
                id: reloj
                visible: Preferencias.barraReloj
                Layout.alignment: Qt.AlignCenter
                color: Theme.texto
                font.family: Theme.fuente
                font.pixelSize: Math.round(13 * Preferencias.escalaBarra)
                font.bold: true
                Timer {
                    interval: 5000; running: true; repeat: true; triggeredOnStart: true
                    onTriggered: reloj.text = Qt.formatDateTime(new Date(),
                        bar.vertical ? (Preferencias.reloj24h ? "hh:mm" : "h:mm")
                        : Preferencias.reloj24h ? "ddd dd MMM  hh:mm"
                                              : "ddd dd MMM  h:mm AP")
                }
                MouseArea {
                    anchors.fill: parent
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    onClicked: mouse => {
                        if (mouse.button === Qt.RightButton)
                            bar.abrirMenuDesde(reloj, mouse)
                        else bar.calendarioClicked()
                    }
                }
            }
            Item { Layout.fillWidth: true; Layout.fillHeight: true }

            BotonBarra {
                visible: Preferencias.barraWifi
                textoEtiqueta: bar.wifiTexto
                etiqueta: bar.wifiIcono()
                tooltip: bar.wifiActivo ? "Wi-Fi: " + bar.wifiTexto + (bar.wifiSenal >= 0 ? " · " + bar.wifiSenal + "%" : "") : "Wi-Fi sin conexión"
                activo: bar.wifiActivo
                onPulsado: bar.controlesSeccion("wifi")
            }
            BotonBarra {
                visible: Preferencias.barraBluetooth
                textoEtiqueta: "BT"
                etiqueta: bar.btActivo ? "󰂯" : "󰂲"
                tooltip: bar.btActivo ? "Bluetooth activado" : "Bluetooth desactivado"
                activo: bar.btActivo
                onPulsado: bar.controlesSeccion("bluetooth")
            }
            BotonBarra {
                visible: Preferencias.barraVolumen
                textoEtiqueta: sink && sink.audio
                    ? Math.round(sink.audio.volume * 100) + "%" : ""
                ruedaDerecha: true
                readonly property var sink: Pipewire.defaultAudioSink
                etiqueta: sink && sink.audio && sink.audio.muted ? "󰖁" : "󰕾"
                tooltip: sink && sink.audio
                    ? (sink.audio.muted ? "Volumen silenciado" : "Volumen " + Math.round(sink.audio.volume * 100) + "%")
                    : "Volumen"
                onPulsado: bar.controlesSeccion("volumen")
                onRueda: direccion => Quickshell.execDetached(["bash", "-c",
                    direccion === 0
                        ? "wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"
                        : "wpctl set-volume -l 1.0 @DEFAULT_AUDIO_SINK@ 5%" + (direccion > 0 ? "+" : "-")])
            }
            BotonBarra {
                visible: Preferencias.barraBrillo && bar.brilloPct >= 0
                textoEtiqueta: bar.brilloPct + "%"
                etiqueta: "󰃠"
                ruedaDerecha: true
                tooltip: "Brillo " + bar.brilloPct + "%"
                onPulsado: bar.controlesSeccion("brillo")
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
                onPulsado: bar.controlesSeccion("bateria")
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
            BotonBarra {
                textoEtiqueta: "Procesos"
                etiqueta: "󰓅"
                tooltip: "Procesos en segundo plano"
                onPulsado: bar.procesosClicked()
            }
            BotonBarra {
                textoEtiqueta: "Notificaciones"
                etiqueta: "󰂚"
                tooltip: "Notificaciones"
                onPulsado: bar.notificacionesClicked()
            }
            Rectangle {
                visible: Preferencias.barraSesion
                Layout.alignment: Qt.AlignCenter
                width: 26; height: Math.round(28 * Preferencias.escalaBarra); radius: 0
                color: "transparent"
                border.width: 0
                Text {
                    anchors.centerIn: parent
                    text: "󰐥"
                    color: bar.colorAcento
                    font.family: Theme.fuente; font.pixelSize: 14
                }
                MouseArea {
                    id: ratonSesion
                    anchors.fill: parent
                    hoverEnabled: true
                    onEntered: bar.mostrarTooltip("Sesión", parent)
                    onExited: bar.ocultarTooltip()
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    onClicked: mouse => {
                        if (mouse.button === Qt.RightButton)
                            bar.abrirMenuDesde(parent, mouse)
                        else bar.sesionClicked()
                    }
                }
            }
        }
    }

    MouseArea {
        anchors.fill: parent
        visible: bar.menuAbierto
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: bar.menuAbierto = false
    }
    Rectangle {
        visible: bar.menuAbierto
        x: bar.menuX; y: bar.menuY
        width: 220; height: columnaMenu.height + 16
        radius: 12; color: Theme.panelSolido
        border.color: Theme.borde; border.width: 1
        focus: bar.menuAbierto
        Keys.onEscapePressed: bar.menuAbierto = false
        Column {
            id: columnaMenu
            anchors { left: parent.left; right: parent.right
                      top: parent.top; margins: 8 }
            spacing: 2
            Repeater {
                model: [
                    { texto: "Editar barra", seccion: "dock" },
                    { texto: "Posición", seccion: "dock" },
                    { texto: "Transparencia", seccion: "dock" },
                    { texto: "Colores / tema", seccion: "apariencia" },
                    { texto: "Iconos visibles", seccion: "dock" },
                    { texto: "Ajustes de Selene", seccion: "apariencia" }
                ]
                delegate: Rectangle {
                    required property var modelData
                    width: columnaMenu.width; height: 34; radius: 8
                    color: zonaMenu.containsMouse ? Theme.panel : "transparent"
                    Text {
                        anchors.left: parent.left; anchors.leftMargin: 12
                        anchors.verticalCenter: parent.verticalCenter
                        text: modelData.texto; color: Theme.texto
                        font { family: Theme.fuente; pixelSize: 14 }
                    }
                    MouseArea {
                        id: zonaMenu
                        anchors.fill: parent; hoverEnabled: true
                        onClicked: {
                            bar.menuAbierto = false
                            bar.ajustesSeccion(modelData.seccion)
                        }
                    }
                }
            }
        }
    }
    // Tooltip junto a la barra (debajo, encima o al lado segun la
    // posicion), centrado en el icono, sin salirse.
    Rectangle {
        visible: bar.tooltipTexto !== ""
        x: bar.vertical
           ? (bar.posicion === "izquierda" ? bar.anchoZona + 2
              : bar.width - bar.anchoZona - width - 2)
           : Math.max(6, Math.min(bar.width - width - 6, bar.tooltipX - width / 2))
        y: bar.vertical
           ? Math.max(6, Math.min(bar.height - height - 6, bar.tooltipY - height / 2))
           : bar.posicion === "abajo" ? bar.height - bar.altoZona - height - 2
           : bar.altoZona + 2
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
