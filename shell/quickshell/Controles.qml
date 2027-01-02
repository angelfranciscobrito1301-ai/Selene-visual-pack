import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Io

// Centro de controles Selene v3.3: volumen, brillo, bateria y
// ahorro de energia, Wi-Fi y Bluetooth, todo con accion real.
// Se abre desde los iconos de la barra. Paquetes que la ISO debe
// incluir: pipewire wireplumber (wpctl), brightnessctl, upower,
// bluez (bluetoothctl), networkmanager (nmcli) y
// power-profiles-daemon (powerprofilesctl, opcional).
PanelWindow {
    id: ventana
    property bool abierto: false
    // 1 ene 2027 (Angel): cada icono de la barra abre su propia
    // pantalla. Antes wifi, bluetooth, volumen, brillo y bateria
    // abrian el mismo Controles mezclado. "todo" = panel completo
    // (Dashboard/IPC); el resto muestra solo su seccion.
    property string seccion: "todo"
    readonly property string titulo: seccion === "wifi" ? "Wi-Fi"
        : seccion === "bluetooth" ? "Bluetooth"
        : seccion === "volumen" ? "Volumen"
        : seccion === "brillo" ? "Brillo"
        : seccion === "bateria" ? "Batería" : "Controles"
    function mostrar(sec) { return seccion === "todo" || seccion === sec }
    function abrirSeccion(sec) {
        if (abierto && seccion === sec) { abierto = false; return }
        seccion = sec; abierto = true; refrescar()
    }
    function toggle() {
        if (abierto && seccion === "todo") { abierto = false; return }
        seccion = "todo"; abierto = true; refrescar()
    }
    function cerrar() { abierto = false }
    function refrescar() { if (!lector.running) lector.running = true }

    property int volumen: -1
    property bool silencio: false
    property int brillo: -1
    property string bateria: ""
    property string perfilEnergia: ""
    property bool wifiEncendido: false
    property var redes: []
    property string redSeleccionada: ""
    property string estadoWifi: ""
    property bool conectandoWifi: false
    property bool desconectandoWifi: false
    // 1 ene 2027 (Angel): conectado a una red, el panel seguia
    // mostrando campo de contrasena y boton Conectar. El estado
    // manda: si la seleccionada es la activa, se muestra
    // conectado + Desconectar, sin pedir clave de nuevo.
    readonly property bool redSeleccionadaActiva: {
        for (var r of redes)
            if (r.ssid === redSeleccionada) return r.activa
        return false
    }
    // Cambio optimista al conectar/desconectar: la UI cambia al
    // instante, sin esperar al siguiente refresco del lector.
    function marcarRedActiva(ssid, activa) {
        var nuevas = []
        for (var r of redes)
            nuevas.push({ activa: r.ssid === ssid ? activa : (activa ? false : r.activa),
                          ssid: r.ssid, senal: r.senal })
        redes = nuevas
    }
    property bool btEncendido: false
    property var dispositivosBt: []
    property string estadoBt: ""
    property bool buscandoBt: false
    property string btEnCurso: ""   // MAC conectando/desconectando, "" si libre

    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"
    visible: abierto
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "selene-controles"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    exclusiveZone: 0

    // v3.15: perfiles Wi-Fi guardados con autoconnect y sin powersave
    // (el powersave por defecto de NM corta la Intel de la Samsung).
    // Solo perfiles propios, sin pedir clave de administrador.
    Process {
        id: fijadorWifi
        command: ["bash", "-c",
            "for u in $(nmcli -t -f UUID,TYPE connection show 2>/dev/null | awk -F: '$2==\"802-11-wireless\"{print $1}'); do " +
            "nmcli connection modify uuid \"$u\" connection.autoconnect yes 802-11-wireless.powersave disable >/dev/null 2>&1; done; " +
            "d=$(nmcli -t -f DEVICE,TYPE device 2>/dev/null | awk -F: '$2==\"wifi\"{print $1; exit}'); " +
            "[ -n \"$d\" ] && nmcli device reapply \"$d\" >/dev/null 2>&1; true"]
    }
    Component.onCompleted: fijadorWifi.running = true

    Timer {
        interval: 3000; running: ventana.abierto; repeat: true
        onTriggered: ventana.refrescar()
    }

    Process {
        id: lector
        command: ["bash", "-c",
            "v=$(wpctl get-volume @DEFAULT_AUDIO_SINK@ 2>/dev/null); " +
            "echo \"VOL|$(echo \"$v\" | awk '{printf \"%d\", $2*100}')|$(echo \"$v\" | grep -c MUTED)\"; " +
            "echo \"BRILLO|$(brightnessctl -m 2>/dev/null | awk -F, '{gsub(/%/,\"\",$4); print $4}')\"; " +
            "b=$(upower -e 2>/dev/null | grep -i BAT | head -1); " +
            "if [ -n \"$b\" ]; then echo \"BAT|$(upower -i \"$b\" 2>/dev/null | awk -F: '/percentage/{gsub(/ /,\"\",$2); p=$2} /state/{gsub(/ /,\"\",$2); s=$2} /time to/{t=$2} END{print p\" \"s t}')\"; fi; " +
            "echo \"PERFIL|$(powerprofilesctl get 2>/dev/null)\"; " +
            "echo \"WIFI|$(nmcli radio wifi 2>/dev/null)\"; " +
            "nmcli -t --escape no -f IN-USE,SSID,SIGNAL dev wifi list 2>/dev/null | head -8 | while IFS= read -r linea; do u=${linea%%:*}; resto=${linea#*:}; g=${resto##*:}; s=${resto%:*}; [ -n \"$s\" ] && echo \"RED|$u|$s|$g\"; done; " +
            "echo \"BT|$(bluetoothctl show 2>/dev/null | awk '/Powered:/{print $2}')\"; " +
            "bluetoothctl devices 2>/dev/null | head -10 | while read -r _ mac nombre; do " +
            "info=$(bluetoothctl info \"$mac\" 2>/dev/null); " +
            "emp=$(echo \"$info\" | awk '/Paired:/{print $2}'); " +
            "con=$(echo \"$info\" | awk '/Connected:/{print $2}'); " +
            "echo \"BTDEV|$mac|$nombre|${emp:-no}|${con:-no}\"; done"]
        stdout: StdioCollector {
            onStreamFinished: {
                var redesNuevas = []
                var btNuevos = []
                for (var linea of text.trim().split("\n")) {
                    var p = linea.split("|")
                    if (p[0] === "VOL") {
                        ventana.volumen = parseInt(p[1]) || 0
                        ventana.silencio = p[2] === "1"
                    } else if (p[0] === "BRILLO") { var b = parseInt(p[1]); ventana.brillo = isNaN(b) ? -1 : b }
                    else if (p[0] === "BAT") ventana.bateria = (p[1] || "").trim()
                    else if (p[0] === "PERFIL") ventana.perfilEnergia = (p[1] || "").trim()
                    else if (p[0] === "WIFI") ventana.wifiEncendido = (p[1] || "").includes("enabled")
                    else if (p[0] === "RED") redesNuevas.push({ activa: p[1] === "*", ssid: p[2], senal: p[3] })
                    else if (p[0] === "BT") ventana.btEncendido = p[1] === "yes"
                    else if (p[0] === "BTDEV") btNuevos.push({ mac: p[1], nombre: p[2] || p[1],
                        emparejado: p[3] === "yes", conectado: p[4] === "yes" })
                }
                ventana.redes = redesNuevas
                ventana.dispositivosBt = btNuevos
            }
        }
    }

    function ejecutarYRefrescar(comando) {
        Quickshell.execDetached(["bash", "-c", comando])
        refrescoRapido.restart()
    }
    Timer { id: refrescoRapido; interval: 700; onTriggered: ventana.refrescar() }

    // Conexion Wi-Fi SOLO desde este panel (31 dic 2026, foto de Angel):
    // antes, si nmcli fallaba sin clave, se abria "kitty -e nmtui", el
    // cuadro blanco de terminal. Ahora la clave se escribe aqui mismo.
    Process {
        id: conectorWifi
        stdout: StdioCollector {
            onStreamFinished: {
                ventana.conectandoWifi = false
                if (text.includes("OK")) {
                    ventana.estadoWifi = "Conectado a " + ventana.redSeleccionada
                    claveWifi.text = ""
                    ventana.marcarRedActiva(ventana.redSeleccionada, true)
                } else {
                    ventana.estadoWifi = "No se pudo conectar. Revisa la contraseña."
                }
                ventana.refrescar()
            }
        }
    }
    function conectarWifi(clave) {
        if (redSeleccionada === "" || conectorWifi.running) return
        conectandoWifi = true
        estadoWifi = "Conectando a " + redSeleccionada + "…"
        conectorWifi.command = ["bash", "-c",
            "ssid=\"$1\"; clave=\"$2\"; perfil=\"\"; " +
            "buscar() { for u in $(nmcli -t -f UUID,TYPE connection show 2>/dev/null | awk -F: '$2==\"802-11-wireless\"{print $1}'); do " +
            "[ \"$(nmcli -g 802-11-wireless.ssid connection show uuid \"$u\" 2>/dev/null)\" = \"$ssid\" ] && perfil=\"$u\" && break; done; }; " +
            "fijar() { nmcli connection modify uuid \"$1\" connection.autoconnect yes 802-11-wireless.powersave disable connection.permissions \"\" >/dev/null 2>&1; " +
            "nmcli connection modify uuid \"$1\" 802-11-wireless-security.psk-flags 0 >/dev/null 2>&1 || true; }; " +
            "buscar; " +
            "if [ -n \"$perfil\" ]; then " +
            "fijar \"$perfil\"; " +
            "if [ -n \"$clave\" ]; then nmcli connection modify uuid \"$perfil\" 802-11-wireless-security.key-mgmt wpa-psk 802-11-wireless-security.psk \"$clave\" >/dev/null 2>&1 || { echo ERROR; exit 0; }; fi; " +
            "nmcli connection up uuid \"$perfil\" >/dev/null 2>&1 && echo OK || echo ERROR; " +
            "else " +
            "if [ -n \"$clave\" ]; then nmcli dev wifi connect \"$ssid\" password \"$clave\"; else nmcli dev wifi connect \"$ssid\"; fi >/dev/null 2>&1 || { echo ERROR; exit 0; }; " +
            "buscar; [ -n \"$perfil\" ] && fijar \"$perfil\"; echo OK; fi",
            "selene-wifi", redSeleccionada, clave]
        conectorWifi.running = true
    }

    Process {
        id: desconectorWifi
        stdout: StdioCollector {
            onStreamFinished: {
                ventana.desconectandoWifi = false
                if (text.includes("OK")) {
                    ventana.estadoWifi = "Desconectado de " + ventana.redSeleccionada
                    ventana.marcarRedActiva(ventana.redSeleccionada, false)
                } else {
                    ventana.estadoWifi = "No se pudo desconectar. Toca Desconectar de nuevo."
                }
                ventana.refrescar()
            }
        }
    }
    function desconectarWifi() {
        if (redSeleccionada === "" || desconectorWifi.running) return
        desconectandoWifi = true
        estadoWifi = "Desconectando de " + redSeleccionada + "…"
        desconectorWifi.command = ["bash", "-c",
            "ssid=\"$1\"; perfil=\"\"; " +
            "for u in $(nmcli -t -f UUID,TYPE connection show 2>/dev/null | awk -F: '$2==\"802-11-wireless\"{print $1}'); do " +
            "[ \"$(nmcli -g 802-11-wireless.ssid connection show uuid \"$u\" 2>/dev/null)\" = \"$ssid\" ] && perfil=\"$u\" && break; done; " +
            "if [ -n \"$perfil\" ]; then " +
            "nmcli connection modify uuid \"$perfil\" connection.autoconnect no >/dev/null 2>&1; " +
            "nmcli connection down uuid \"$perfil\" >/dev/null 2>&1 && echo OK || echo ERROR; " +
            "else " +
            "d=$(nmcli -t -f DEVICE,TYPE device 2>/dev/null | awk -F: '$2==\"wifi\"{print $1; exit}'); " +
            "[ -n \"$d\" ] && nmcli device disconnect \"$d\" >/dev/null 2>&1 && echo OK || echo ERROR; fi",
            "selene-wifi-off", redSeleccionada]
        desconectorWifi.running = true
    }

    // Bluetooth SOLO desde este panel (31 dic 2026, Angel: "para
    // conectar dice que tienes que conectarlo a traves de terminal").
    // Antes solo se listaban conocidos y conectar fallaba en silencio
    // si no estaba emparejado. Ahora: Buscar escanea, tocar un
    // dispositivo lo empareja (agente NoInputNoOutput: acepta el
    // emparejamiento simple de audifonos/bocinas sin PIN), lo marca
    // de confianza y lo conecta. Tocar uno conectado lo desconecta.
    // Ninguna terminal se abre; el resultado se ve en estadoBt.
    Process {
        id: buscadorBt
        command: ["bash", "-c",
            "bluetoothctl power on >/dev/null 2>&1; " +
            "bluetoothctl --timeout 15 scan on >/dev/null 2>&1; echo FIN"]
        stdout: StdioCollector {
            onStreamFinished: {
                ventana.buscandoBt = false
                if (ventana.estadoBt.startsWith("Buscando"))
                    ventana.estadoBt = ventana.dispositivosBt.length === 0
                        ? "No se encontro ningun dispositivo. Ponlo en modo emparejamiento y busca de nuevo."
                        : "Toca un dispositivo para emparejarlo y conectarlo."
                ventana.refrescar()
            }
        }
    }
    function buscarBt() {
        if (buscadorBt.running) return
        buscandoBt = true
        estadoBt = "Buscando dispositivos… pon el tuyo en modo emparejamiento."
        buscadorBt.running = true
        refrescoRapido.restart()
    }
    Process {
        id: conectorBt
        property string nombre: ""
        property bool desconectando: false
        stdout: StdioCollector {
            onStreamFinished: {
                var ok = text.includes("OK")
                ventana.estadoBt = ok
                    ? (conectorBt.desconectando
                        ? "Desconectado de " + conectorBt.nombre
                        : "Conectado a " + conectorBt.nombre)
                    : "No se pudo conectar con " + conectorBt.nombre
                      + ". Acerca el dispositivo, ponlo en modo emparejamiento y toca de nuevo."
                ventana.btEnCurso = ""
                ventana.refrescar()
            }
        }
    }
    function tocarBt(disp) {
        if (conectorBt.running) return
        btEnCurso = disp.mac
        conectorBt.nombre = disp.nombre
        conectorBt.desconectando = disp.conectado
        estadoBt = disp.conectado
            ? "Desconectando " + disp.nombre + "…"
            : "Emparejando y conectando " + disp.nombre + "…"
        conectorBt.command = ["bash", "-c",
            "mac=\"$1\"; accion=\"$2\"; " +
            "bluetoothctl power on >/dev/null 2>&1; " +
            "if [ \"$accion\" = desconectar ]; then " +
            "bluetoothctl disconnect \"$mac\" >/dev/null 2>&1; " +
            "bluetoothctl info \"$mac\" 2>/dev/null | grep -q 'Connected: yes' && echo ERROR || echo OK; exit 0; fi; " +
            "if ! bluetoothctl info \"$mac\" 2>/dev/null | grep -q 'Paired: yes'; then " +
            "timeout 35 bluetoothctl --agent NoInputNoOutput pair \"$mac\" >/dev/null 2>&1; fi; " +
            "bluetoothctl trust \"$mac\" >/dev/null 2>&1; " +
            "timeout 20 bluetoothctl connect \"$mac\" >/dev/null 2>&1; " +
            "if ! bluetoothctl info \"$mac\" 2>/dev/null | grep -q 'Connected: yes'; then " +
            "sleep 2; timeout 20 bluetoothctl connect \"$mac\" >/dev/null 2>&1; fi; " +
            "bluetoothctl info \"$mac\" 2>/dev/null | grep -q 'Connected: yes' && echo OK || echo ERROR",
            "selene-bt", disp.mac, disp.conectado ? "desconectar" : "conectar"]
        conectorBt.running = true
    }

    component Deslizador : Item {
        id: desl
        property int valor: 0          // 0-100
        property bool disponible: true
        signal fijado(int pct)
        Layout.fillWidth: true; height: 30
        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width; height: 10; radius: 5
            color: Theme.panelSolido
            border.color: Theme.borde; border.width: 1
            Rectangle {
                width: parent.width * Math.max(0, Math.min(100, desl.valor)) / 100
                height: parent.height; radius: 5
                color: desl.disponible ? Theme.acento1 : Theme.borde
            }
        }
        MouseArea {
            anchors.fill: parent
            enabled: desl.disponible
            function aplicar(x) {
                var pct = Math.round(Math.max(0, Math.min(1, x / width)) * 100)
                desl.valor = pct
                desl.fijado(pct)
            }
            onPressed: mouse => aplicar(mouse.x)
            onPositionChanged: mouse => { if (pressed) aplicar(mouse.x) }
        }
    }

    component Interruptor : Rectangle {
        id: inter
        property bool encendido: false
        signal alternado()
        width: 52; height: 28; radius: 14
        color: encendido ? Theme.acento2 : Theme.panelSolido
        border.color: Theme.borde; border.width: 1
        Rectangle {
            width: 22; height: 22; radius: 11
            anchors.verticalCenter: parent.verticalCenter
            x: inter.encendido ? parent.width - 25 : 3
            color: Theme.texto
            Behavior on x { NumberAnimation { duration: 140 } }
        }
        MouseArea { anchors.fill: parent; onClicked: inter.alternado() }
    }

    MouseArea { anchors.fill: parent; onClicked: ventana.cerrar() }
    Rectangle {
        anchors { top: parent.top; right: parent.right }
        anchors.topMargin: 50; anchors.rightMargin: 12
        width: 380
        height: columna.implicitHeight + 36
        radius: Theme.radio + 8
        color: Theme.panel
        border.color: Theme.borde; border.width: 1
        Cristal {}
        MouseArea { anchors.fill: parent }
        Item {
            anchors.fill: parent
            focus: ventana.abierto
            Keys.onEscapePressed: ventana.cerrar()
        }

        ColumnLayout {
            id: columna
            anchors { left: parent.left; right: parent.right; top: parent.top }
            anchors.margins: 18
            spacing: 10

            RowLayout {
                Layout.fillWidth: true
                Text {
                    text: ventana.titulo
                    color: Theme.texto
                    font { family: Theme.fuente; pixelSize: 18; bold: true }
                }
                Item { Layout.fillWidth: true }
                CerrarBoton { onCerrar: ventana.cerrar() }
            }

            // Volumen (PipeWire/wpctl)
            RowLayout {
                Layout.fillWidth: true; spacing: 10
                visible: ventana.mostrar("volumen")
                Text {
                    text: ventana.silencio ? "󰖁" : "󰕾"
                    color: Theme.acentoSuave
                    font { family: Theme.fuente; pixelSize: 18 }
                    MouseArea {
                        anchors.fill: parent
                        onClicked: ventana.ejecutarYRefrescar("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle")
                    }
                }
                Deslizador {
                    valor: ventana.volumen
                    disponible: ventana.volumen >= 0
                    onFijado: pct => Quickshell.execDetached(
                        ["wpctl", "set-volume", "@DEFAULT_AUDIO_SINK@", pct + "%"])
                }
                Text {
                    text: ventana.volumen >= 0 ? ventana.volumen + "%" : "--"
                    color: Theme.texto
                    font { family: Theme.fuente; pixelSize: 12 }
                }
            }

            // Brillo (brightnessctl); se oculta si no hay control de brillo
            RowLayout {
                Layout.fillWidth: true; spacing: 10
                visible: ventana.mostrar("brillo") && ventana.brillo >= 0
                Text {
                    text: "󰃠"
                    color: Theme.acentoSuave
                    font { family: Theme.fuente; pixelSize: 18 }
                }
                Deslizador {
                    valor: ventana.brillo
                    onFijado: pct => Quickshell.execDetached(
                        ["brightnessctl", "set", Math.max(1, pct) + "%"])
                }
                Text {
                    text: ventana.brillo + "%"
                    color: Theme.texto
                    font { family: Theme.fuente; pixelSize: 12 }
                }
            }

            // Bateria y ahorro de energia
            RowLayout {
                Layout.fillWidth: true
                visible: ventana.mostrar("bateria") && ventana.bateria !== ""
                Text {
                    text: "󰁹 Batería: " + ventana.bateria
                    color: Theme.texto
                    font { family: Theme.fuente; pixelSize: 13 }
                }
                Item { Layout.fillWidth: true }
            }
            RowLayout {
                Layout.fillWidth: true; spacing: 8
                visible: ventana.mostrar("bateria") && ventana.perfilEnergia !== ""
                Text {
                    text: "Energía:"
                    color: Theme.textoSuave
                    font { family: Theme.fuente; pixelSize: 12 }
                }
                Repeater {
                    model: [
                        { id: "power-saver", etiqueta: "Ahorro" },
                        { id: "balanced", etiqueta: "Equilibrado" },
                        { id: "performance", etiqueta: "Rendimiento" }
                    ]
                    Rectangle {
                        required property var modelData
                        Layout.fillWidth: true; height: 32; radius: 10
                        color: ventana.perfilEnergia === modelData.id
                               ? Theme.acento2 : Theme.panelSolido
                        border.color: Theme.borde; border.width: 1
                        Text {
                            anchors.centerIn: parent
                            text: modelData.etiqueta
                            color: Theme.texto
                            font { family: Theme.fuente; pixelSize: 11; bold: true }
                        }
                        MouseArea {
                            anchors.fill: parent
                            onClicked: ventana.ejecutarYRefrescar(
                                "powerprofilesctl set " + modelData.id)
                        }
                    }
                }
            }

            // Wi-Fi (NetworkManager/nmcli)
            RowLayout {
                Layout.fillWidth: true
                visible: ventana.mostrar("wifi")
                Text {
                    text: "󰖩 Wi-Fi"
                    color: Theme.texto
                    font { family: Theme.fuente; pixelSize: 14; bold: true }
                }
                Item { Layout.fillWidth: true }
                Interruptor {
                    encendido: ventana.wifiEncendido
                    onAlternado: ventana.ejecutarYRefrescar(
                        "nmcli radio wifi " + (ventana.wifiEncendido ? "off" : "on"))
                }
            }
            Repeater {
                model: ventana.mostrar("wifi") && ventana.wifiEncendido ? ventana.redes : []
                Rectangle {
                    required property var modelData
                    Layout.fillWidth: true; height: 34; radius: 10
                    color: ratonRed.containsMouse ? Theme.borde : "transparent"
                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 10; anchors.rightMargin: 10
                        Text {
                            text: (modelData.activa ? "● " : "○ ") + modelData.ssid
                            color: modelData.activa ? Theme.acentoSuave : Theme.texto
                            font { family: Theme.fuente; pixelSize: 12 }
                            elide: Text.ElideRight
                            Layout.fillWidth: true
                        }
                        Text {
                            text: modelData.activa
                                ? "Conectado · " + modelData.senal + "%"
                                : modelData.senal + "%"
                            color: Theme.textoSuave
                            font { family: Theme.fuente; pixelSize: 11 }
                        }
                    }
                    MouseArea {
                        id: ratonRed
                        anchors.fill: parent; hoverEnabled: true
                        // Tocar una red la selecciona y muestra abajo
                        // el campo de contraseña + botón Conectar.
                        onClicked: {
                            ventana.redSeleccionada =
                                ventana.redSeleccionada === modelData.ssid
                                ? "" : modelData.ssid
                            ventana.estadoWifi = ""
                        }
                    }
                }
            }
            ColumnLayout {
                Layout.fillWidth: true; spacing: 8
                visible: ventana.mostrar("wifi") && ventana.wifiEncendido && ventana.redSeleccionada !== ""
                      && !ventana.redSeleccionadaActiva
                Text {
                    text: "Contraseña de " + ventana.redSeleccionada
                    color: Theme.texto
                    font { family: Theme.fuente; pixelSize: 12; bold: true }
                    elide: Text.ElideRight; Layout.fillWidth: true
                }
                RowLayout {
                    Layout.fillWidth: true; spacing: 8
                    Rectangle {
                        Layout.fillWidth: true; height: 38; radius: 10
                        color: Theme.panelSolido
                        border.color: Theme.borde; border.width: 1
                        TextInput {
                            id: claveWifi
                            anchors.fill: parent
                            anchors.leftMargin: 10; anchors.rightMargin: 10
                            verticalAlignment: TextInput.AlignVCenter
                            echoMode: TextInput.Password
                            color: Theme.texto
                            font { family: Theme.fuente; pixelSize: 13 }
                            clip: true
                            onAccepted: ventana.conectarWifi(text)
                        }
                        Text {
                            visible: claveWifi.text === ""
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.left: parent.left; anchors.leftMargin: 10
                            text: "Escribe la contraseña"
                            color: Theme.textoSuave
                            font { family: Theme.fuente; pixelSize: 12 }
                        }
                    }
                    Rectangle {
                        width: 104; height: 38; radius: 10
                        color: ventana.conectandoWifi ? Theme.borde : Theme.acento2
                        Text {
                            anchors.centerIn: parent
                            text: ventana.conectandoWifi ? "Conectando…" : "Conectar"
                            color: Theme.texto
                            font { family: Theme.fuente; pixelSize: 12; bold: true }
                        }
                        MouseArea {
                            anchors.fill: parent
                            enabled: !ventana.conectandoWifi
                            onClicked: ventana.conectarWifi(claveWifi.text)
                        }
                    }
                }
                Text {
                    visible: ventana.estadoWifi !== ""
                    text: ventana.estadoWifi
                    color: Theme.textoSuave
                    wrapMode: Text.Wrap; Layout.fillWidth: true
                    font { family: Theme.fuente; pixelSize: 11 }
                }
            }
            ColumnLayout {
                Layout.fillWidth: true; spacing: 8
                visible: ventana.mostrar("wifi") && ventana.wifiEncendido && ventana.redSeleccionada !== ""
                      && ventana.redSeleccionadaActiva
                RowLayout {
                    Layout.fillWidth: true; spacing: 8
                    Text {
                        text: "● Conectado a " + ventana.redSeleccionada
                        color: Theme.acentoSuave
                        font { family: Theme.fuente; pixelSize: 12; bold: true }
                        elide: Text.ElideRight; Layout.fillWidth: true
                    }
                    Rectangle {
                        width: 104; height: 38; radius: 10
                        color: ventana.desconectandoWifi ? Theme.borde : Theme.panelSolido
                        border.color: Theme.borde; border.width: 1
                        Text {
                            anchors.centerIn: parent
                            text: ventana.desconectandoWifi ? "Desconectando…" : "Desconectar"
                            color: Theme.texto
                            font { family: Theme.fuente; pixelSize: 12; bold: true }
                        }
                        MouseArea {
                            anchors.fill: parent
                            enabled: !ventana.desconectandoWifi
                            onClicked: ventana.desconectarWifi()
                        }
                    }
                }
                Text {
                    visible: ventana.estadoWifi !== ""
                          && ventana.estadoWifi.indexOf("Conectado a") !== 0
                    text: ventana.estadoWifi
                    color: Theme.textoSuave
                    wrapMode: Text.Wrap; Layout.fillWidth: true
                    font { family: Theme.fuente; pixelSize: 11 }
                }
            }
            Text {
                visible: ventana.mostrar("wifi") && ventana.wifiEncendido && ventana.redes.length === 0
                text: "Buscando redes…"
                color: Theme.textoSuave
                font { family: Theme.fuente; pixelSize: 12 }
            }

            // Bluetooth (bluez/bluetoothctl)
            RowLayout {
                Layout.fillWidth: true
                visible: ventana.mostrar("bluetooth")
                Text {
                    text: "󰂯 Bluetooth"
                    color: Theme.texto
                    font { family: Theme.fuente; pixelSize: 14; bold: true }
                }
                Item { Layout.fillWidth: true }
                Interruptor {
                    encendido: ventana.btEncendido
                    onAlternado: ventana.ejecutarYRefrescar(
                        "bluetoothctl power " + (ventana.btEncendido ? "off" : "on"))
                }
            }
            Rectangle {
                visible: ventana.mostrar("bluetooth") && ventana.btEncendido
                Layout.fillWidth: true; height: 36; radius: 10
                color: ventana.buscandoBt ? Theme.borde : Theme.acento2
                Text {
                    anchors.centerIn: parent
                    text: ventana.buscandoBt ? "Buscando…" : "Buscar dispositivos"
                    color: Theme.texto
                    font { family: Theme.fuente; pixelSize: 12; bold: true }
                }
                MouseArea {
                    anchors.fill: parent
                    enabled: !ventana.buscandoBt
                    onClicked: ventana.buscarBt()
                }
            }
            Repeater {
                model: ventana.mostrar("bluetooth") && ventana.btEncendido ? ventana.dispositivosBt : []
                Rectangle {
                    required property var modelData
                    Layout.fillWidth: true; height: 38; radius: 10
                    color: ratonBt.containsMouse ? Theme.borde : "transparent"
                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 10; anchors.rightMargin: 10
                        spacing: 8
                        Text {
                            text: (modelData.conectado ? "● " : "○ ") + modelData.nombre
                            color: modelData.conectado ? Theme.acentoSuave : Theme.texto
                            font { family: Theme.fuente; pixelSize: 12 }
                            elide: Text.ElideRight
                            Layout.fillWidth: true
                        }
                        Text {
                            text: ventana.btEnCurso === modelData.mac ? "…"
                                : modelData.conectado ? "Conectado · tocar desconecta"
                                : modelData.emparejado ? "Emparejado · tocar conecta"
                                : "Tocar empareja y conecta"
                            color: Theme.textoSuave
                            font { family: Theme.fuente; pixelSize: 10 }
                        }
                    }
                    MouseArea {
                        id: ratonBt
                        anchors.fill: parent; hoverEnabled: true
                        enabled: ventana.btEnCurso === ""
                        onClicked: ventana.tocarBt(modelData)
                    }
                }
            }
            Text {
                visible: ventana.mostrar("bluetooth") && ventana.btEncendido && ventana.estadoBt !== ""
                text: ventana.estadoBt
                color: Theme.textoSuave
                wrapMode: Text.Wrap
                Layout.fillWidth: true
                font { family: Theme.fuente; pixelSize: 11 }
            }
            Text {
                visible: ventana.mostrar("bluetooth") && ventana.btEncendido && ventana.dispositivosBt.length === 0
                      && ventana.estadoBt === ""
                text: "Sin dispositivos todavia. Toca Buscar dispositivos y pon el tuyo en modo emparejamiento."
                color: Theme.textoSuave
                wrapMode: Text.Wrap
                Layout.fillWidth: true
                font { family: Theme.fuente; pixelSize: 11 }
            }
        }
    }
}
