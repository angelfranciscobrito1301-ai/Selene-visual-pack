import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io

// Dock lateral Selene v3.28: aplicaciones fijas + UNA ENTRADA POR
// CADA VENTANA ABIERTA (Angel, 31 dic 2026: "no estan apareciendo
// las ventanas de las aplicaciones abiertas en el dock lateral,
// deberian aparecer y cerrarse al cerrarla"). Antes solo aparecian
// agrupadas por clase las apps NO fijas, y las fijas solo mostraban
// un punto de 6 px: abrir Firefox/Terminal/Steam no anadia nada
// visible. Ahora cada ventana abierta aparece en la seccion de
// abajo con su icono y su titulo al pasar el mouse, la minimizada
// se ve atenuada con anillo, clic la restaura/enfoca, clic derecho
// la cierra, y al cerrarse la ventana su entrada desaparece sola
// (la lista se deriva de hyprctl clients sondeo compartido Ventanas.qml).
// Posicion izquierda/derecha y magnificacion personalizables en
// Ajustes > Personalizacion (Preferencias.qml, al instante).
// Siempre lateral, nunca inferior.
// v3.23 (Angel): al pasar el mouse NO se pone borde ni fondo de
// color sobre el icono; el icono solo se agranda un poquito (1.15)
// sin cubrir a los vecinos.
// v3.43 (Angel quiere probarlo): SOLO ocultado inteligente, sobre
// la base confirmada (barra y dock volvieron, minimizadas visibles). Version
// conservadora a proposito tras la shell caida de v3.35/v3.36:
// sin Behavior sobre anchors, sin HoverHandler, sin quitar el
// margen de superficie y sin tocar BotonesVentana. Si una ventana
// del escritorio activo tapa la pastilla, esta se desvanece y la
// mascara se reduce a una franja de 14 px en el borde (el clic
// llega a la ventana, p. ej. Firefox); tocar la franja revela el
// dock y apartar el mouse lo esconde a los 450 ms. Escritorio
// vacio: visible como siempre. Interruptor en Ajustes > Barra y
// dock (Preferencias.dockOcultadoInteligente, activo por defecto).
PanelWindow {
    id: dock
    readonly property bool aLaDerecha: Preferencias.dockPosicion === "derecha"
    anchors {
        left: !dock.aLaDerecha; right: dock.aLaDerecha
        top: true; bottom: true
    }
    margins { left: 10; right: 10 }
    implicitWidth: menuAbierto ? 340 : 264
    property bool menuAbierto: false
    property var menuDatos: ({})
    property real menuY: 0
    signal ajustesDockClicked()
    function abrirMenu(datos, y) {
        menuDatos = datos
        menuY = Math.max(6, Math.min(y, dock.height - 210))
        menuAbierto = true
    }
    function guardarFijadas(fijadas, desfijadas) {
        Quickshell.execDetached(["python3", "-c",
            "import json,os,sys; p=os.path.expanduser('~/.config/selene/ajustes.json');"
            + " d={};"
            + " \ntry: d=json.load(open(p))"
            + " \nexcept Exception: pass"
            + " \nd['dockFijadas']=json.loads(sys.argv[1]); d['dockDesfijadas']=json.loads(sys.argv[2])"
            + " \nos.makedirs(os.path.dirname(p),exist_ok=True); json.dump(d,open(p,'w'))",
            JSON.stringify(fijadas), JSON.stringify(desfijadas)])
    }
    function alternarFijada(datos) {
        var fij = (Preferencias.dockFijadas || []).slice()
        var des = (Preferencias.dockDesfijadas || []).slice()
        var id = datos.clase || datos.accion || datos.etiqueta
        if (datos.fijada) {
            fij = fij.filter(function(e) { return (e.clase || e.accion) !== id })
            if (datos.esBase && des.indexOf(id) < 0) des.push(id)
        } else {
            des = des.filter(function(e) { return e !== id })
            if (!datos.esBase) fij.push({ clase: datos.clase || "",
                etiqueta: datos.etiqueta || datos.clase,
                icono: datos.icono || "", cmd: datos.cmd || "",
                accion: datos.accion || "" })
        }
        dock.guardarFijadas(fij, des)
    }
    function abrirDatos(datos) {
        if (datos.address) { dock.restaurar(datos.address, datos.minimizada); return }
        if (datos.accion === "menu") dock.menuClicked()
        else if (datos.accion === "tienda") dock.tiendaClicked()
        else if (datos.accion === "ajustes") dock.ajustesClicked()
        else if (datos.cmd) proc.exec(["bash", "-c", datos.cmd])
        else {
            try {
                var e = DesktopEntries.heuristicLookup(datos.clase)
                if (e) { e.execute(); return }
            } catch (err) {}
            if (datos.clase) proc.exec(["bash", "-c", datos.clase.toLowerCase()])
        }
    }
    // Superficie ancha para que el tooltip no se recorte; la mascara
    // limita el clic a la pastilla del dock y, al pasar el mouse, a
    // la franja del tooltip. Sin mascara, el resto es transparente
    // pero bloquearia el clic derecho del escritorio.
    mask: Region {
        // Con el menu abierto la mascara cubre toda la superficie
        // (340): si no, al salir el hover del icono la mascara
        // volvia a 76 y el menu quedaba sin clics (y a la derecha
        // la pastilla quedaba fuera de la mascara).
        x: dock.oculto ? (dock.aLaDerecha ? dock.width - 14 : 0)
            : dock.menuAbierto ? 0
            : dock.aLaDerecha && dock.hover < 0 && dock.hoverVentana < 0 ? dock.width - 76 : 0; y: 0
        width: dock.oculto ? 14
            : dock.menuAbierto || dock.hover >= 0 || dock.hoverVentana >= 0 ? dock.width : 76
        height: dock.height
    }

    // ---- Ocultado inteligente (v3.43, solo esto) ----
    property bool revelado: false
    readonly property bool cubierto: {
        if (!Preferencias.dockOcultadoInteligente) return false
        var act = Ventanas.activa
        if (!act || !act.workspace) return false
        var geos = Ventanas.geometrias
        if (!geos) return false
        var anchoPantalla = dock.screen ? dock.screen.width : 1366
        var x1 = dock.aLaDerecha ? anchoPantalla - 86 : 0
        var x2 = dock.aLaDerecha ? anchoPantalla : 86
        var alto = Math.max(pastilla.height, 1)
        var y1 = (dock.height - alto) / 2
        var y2 = y1 + alto
        for (var i = 0; i < geos.length; i++) {
            var g = geos[i]
            if (g.minimizada || !g.mapped || g.hidden) continue
            if (g.ws !== act.workspace.id) continue
            if (g.x < x2 && g.x + g.w > x1 && g.y < y2 && g.y + g.h > y1)
                return true
        }
        return false
    }
    readonly property bool oculto: dock.cubierto && !dock.revelado
        && dock.hover < 0 && dock.hoverVentana < 0 && !dock.menuAbierto
    Timer {
        id: temporizadorOcultar
        interval: 450
        onTriggered: dock.revelado = false
    }
    function revelar() { temporizadorOcultar.stop(); dock.revelado = true }
    function esconderPronto() { temporizadorOcultar.restart() }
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
    property int hoverVentana: -1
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

    // Icono real de una ventana por su clase: primero el .desktop
    // que coincida (DesktopEntries), despues el tema de iconos del
    // sistema (Quickshell.iconPath) y por ultimo el tema Selene.
    // Con cache por clase: se resuelve una vez por aplicacion.
    property var cacheIconos: ({})
    function iconoDe(clase) {
        if (!clase) return ""
        if (dock.cacheIconos[clase] !== undefined) return dock.cacheIconos[clase]
        var nombre = clase.toLowerCase()
        try {
            var entrada = DesktopEntries.heuristicLookup(clase)
            if (entrada && entrada.icon) nombre = entrada.icon
        } catch (e) {}
        var fuente = ""
        if (nombre.charAt(0) === "/") fuente = "file://" + nombre
        else {
            try { fuente = Quickshell.iconPath(nombre, true) } catch (e2) {}
            if (!fuente)
                fuente = "file:///usr/share/icons/Selene/scalable/apps/" + nombre + ".svg"
        }
        dock.cacheIconos[clase] = fuente
        return fuente
    }

    // Ventanas abiertas: fuente unica compartida Ventanas.qml
    // (v3.29 rendimiento: un solo sondeo para dock y botones, y la
    // lista solo cambia si cambio algo visible). Minimizada = en
    // special:minimizadas. Al cerrarse una ventana deja de venir en
    // la lista y su entrada del dock desaparece sola.
    property var clientes: Ventanas.clientes
    function refrescar() { Ventanas.refrescar() }
    function infoVentana(clase) {
        var r = { abierta: false, minimizada: false, address: "", titulo: "", cuenta: 0 }
        if (!clase) return r
        for (var i = 0; i < dock.clientes.length; i++) {
            var c = dock.clientes[i]
            var cc = (c._clase || "").toLowerCase(), cf = clase.toLowerCase()
            // Clase real puede ser org.mozilla.firefox y la fija
            // "firefox": coincidencia por sufijo, no solo exacta.
            if (cc !== cf && !cc.endsWith("." + cf) && !cf.endsWith("." + cc)) continue
            r.cuenta++
            if (!r.abierta || (r.minimizada && !c._minimizada)) {
                r.address = c.address; r.titulo = c._titulo || ""; r.minimizada = !!c._minimizada
            }
            r.abierta = true
        }
        return r
    }
    // Fijas con su indicador de abierta/minimizada.
    property var entradas: {
        var lista = []
        var des = Preferencias.dockDesfijadas || []
        var todas = dock.apps.slice()
        var extras = Preferencias.dockFijadas || []
        for (var k = 0; k < extras.length; k++)
            todas.push({ icono: extras[k].icono || "", clase: extras[k].clase || "",
                         etiqueta: extras[k].etiqueta || extras[k].clase,
                         cmd: extras[k].cmd || "", accion: extras[k].accion || "",
                         extra: true })
        for (var i = 0; i < todas.length; i++) {
            var a = todas[i]
            var idA = a.clase || a.accion || a.etiqueta
            if (!a.extra && des.indexOf(idA) >= 0) continue
            var e = { icono: a.icono, logo: !!a.logo, etiqueta: a.etiqueta,
                      accion: a.accion || "", cmd: a.cmd || "", clase: a.clase || "",
                      fijada: true, esBase: !a.extra }
            var info = dock.infoVentana(e.clase)
            e.abierta = info.abierta; e.minimizada = info.minimizada
            e.address = info.address; e.titulo = info.titulo; e.cuenta = info.cuenta
            lista.push(e)
        }
        return lista
    }
    // Una entrada por ventana abierta, tambien de las apps fijas:
    // aparece al abrirse y desaparece al cerrarse.
    property var ventanas: {
        var lista = []
        for (var i = 0; i < dock.clientes.length; i++) {
            var c = dock.clientes[i]
            if (!c.address || (!c._clase && !c._titulo)) continue
            lista.push({ address: c.address, clase: c._clase,
                         etiqueta: c._titulo || c._clase, icono: dock.iconoDe(c._clase),
                         minimizada: !!c._minimizada, activa: !!c._activa })
        }
        return lista
    }
    function restaurar(address, minimizada) {
        // CORRECCION v3.19: en v3.18 este script llevaba una comilla
        // simple escapada dentro de una cadena JS de comilla simple,
        // error de sintaxis QML que impedia cargar shell.qml entero
        // (sin barra, sin dock, sin medidor en la Samsung de Angel).
        // Ahora las cadenas JS son de comilla doble y las simples
        // del sed van libres dentro. Verificado con qmllint v39h.
        Quickshell.execDetached(["bash", "-c",
            "addr=\"$1\"; if [ \"$2\" = 1 ]; then " +
            "ws=$(hyprctl activeworkspace -j | sed -n 's/.*\"id\": *\\([-0-9]*\\).*/\\1/p' | head -1); " +
            "[ -n \"$ws\" ] && hyprctl dispatch \"hl.dsp.window.move({ workspace = $ws, window = \\\"address:$addr\\\" })\"; fi; " +
            "hyprctl dispatch \"hl.dsp.focus({ window = \\\"address:$addr\\\" })\"",
            "selene-dock", address, minimizada ? "1" : "0"])
        dock.refrescar()
    }
    function cerrar(address) {
        Quickshell.execDetached(["hyprctl", "dispatch",
            "hl.dsp.window.close({ window = \"address:" + address + "\" })"])
        dock.refrescar()
    }

    // Franja del borde: tocarla con el mouse revela el dock oculto.
    // Va antes de la pastilla para que los iconos reciban su hover
    // cuando el dock esta visible.
    MouseArea {
        anchors.left: dock.aLaDerecha ? undefined : parent.left
        anchors.right: dock.aLaDerecha ? parent.right : undefined
        anchors.top: parent.top; anchors.bottom: parent.bottom
        width: 14
        hoverEnabled: true
        onEntered: dock.revelar()
        onExited: dock.esconderPronto()
    }

    Rectangle {
        id: pastilla
        anchors.left: dock.aLaDerecha ? undefined : parent.left
        anchors.right: dock.aLaDerecha ? parent.right : undefined
        anchors.verticalCenter: parent.verticalCenter
        opacity: dock.oculto ? 0 : 1
        Behavior on opacity { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
        width: 62
        // Acotada a la pantalla: si hay muchas ventanas, la columna
        // se escala para que abiertas/minimizadas nunca queden
        // fuera del dock ni de la pantalla.
        height: Math.min(columna.implicitHeight + 24, dock.height - 16)
        radius: 20
        color: Theme.panel
        border.color: Theme.borde
        border.width: 1
        Cristal {}

        Column {
            id: columna
            anchors.centerIn: parent
            spacing: 10
            scale: Math.min(1, (dock.height - 40)
                            / Math.max(columna.implicitHeight, 1))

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
                                : modelData.icono && modelData.icono.indexOf("/") >= 0
                                  ? modelData.icono
                                : "file:///usr/share/icons/Selene/scalable/apps/" + modelData.icono + ".svg"
                            sourceClipRect: modelData.logo ? Qt.rect(90, 95, 330, 220) : Qt.rect(0, 0, 0, 0)
                            fillMode: Image.PreserveAspectFit
                            smooth: true
                            opacity: modelData.minimizada ? 0.65 : 1.0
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
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        onEntered: { dock.hover = index; dock.revelar() }
                        onExited: { if (dock.hover === index) dock.hover = -1; dock.esconderPronto() }
                        onClicked: function(mouse) {
                            if (mouse.button === Qt.RightButton) {
                                var p = entrada.mapToItem(null, 0, 0) // null, no dock: dock es PanelWindow (bug v3.48)
                                dock.abrirMenu(modelData, p.y)
                            } else if (modelData.abierta && modelData.address)
                                dock.restaurar(modelData.address, modelData.minimizada)
                            else if (modelData.accion === "menu") dock.menuClicked()
                            else if (modelData.accion === "tienda") dock.tiendaClicked()
                            else if (modelData.accion === "ajustes") dock.ajustesClicked()
                            else if (modelData.cmd) proc.exec(["bash", "-c", modelData.cmd])
                            else dock.abrirDatos(modelData)
                        }
                    }
                }
            }

            // Separador entre fijas y ventanas abiertas
            Rectangle {
                visible: dock.ventanas.length > 0
                anchors.horizontalCenter: parent.horizontalCenter
                width: 30; height: 1
                color: Theme.borde
            }

            // Ventanas abiertas: una por ventana, aparecen al
            // abrirse y desaparecen al cerrarse. Clic restaura o
            // enfoca, clic derecho cierra la ventana.
            Repeater {
                model: dock.ventanas
                Item {
                    id: ventana
                    required property var modelData
                    required property int index
                    width: 44; height: 40

                    readonly property real escala: Preferencias.dockMagnificacion
                        && dock.hoverVentana === index ? 1.15 : 1.0

                    Rectangle {
                        anchors.centerIn: parent
                        width: 38; height: 38; radius: 12
                        color: Theme.panelSolido
                        border.width: 0
                        Image {
                            id: iconoVentana
                            anchors.centerIn: parent
                            width: 30; height: 30
                            scale: ventana.escala
                            Behavior on scale { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
                            source: modelData.icono
                            fillMode: Image.PreserveAspectFit
                            smooth: true
                            opacity: modelData.minimizada ? 0.65 : 1.0
                        }
                        Text {
                            anchors.centerIn: parent
                            scale: ventana.escala
                            Behavior on scale { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
                            visible: iconoVentana.status !== Image.Ready
                            text: modelData.etiqueta.charAt(0).toUpperCase()
                            color: Theme.texto
                            font { family: Theme.fuente; pixelSize: 16; bold: true }
                        }
                    }
                    // Indicador: activa (punto grande) / abierta
                    // (punto) / minimizada (anillo)
                    Rectangle {
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.bottom: parent.bottom; anchors.bottomMargin: -2
                        width: modelData.activa ? 8 : 6; height: modelData.activa ? 8 : 6
                        radius: width / 2
                        color: modelData.minimizada ? "transparent" : Theme.acento1
                        border.color: Theme.acento1; border.width: 1
                    }
                    Rectangle {
                        visible: dock.hoverVentana === index
                        anchors.left: dock.aLaDerecha ? undefined : parent.right
                        anchors.leftMargin: 14
                        anchors.right: dock.aLaDerecha ? parent.left : undefined
                        anchors.rightMargin: 14
                        anchors.verticalCenter: parent.verticalCenter
                        width: Math.min(etiquetaVentana.implicitWidth, 180) + 18; height: 28; radius: 9
                        color: Theme.panelSolido; border.color: Theme.borde
                        Text {
                            id: etiquetaVentana
                            anchors.centerIn: parent
                            width: Math.min(implicitWidth, 180)
                            elide: Text.ElideRight
                            text: modelData.etiqueta + (modelData.minimizada ? " (minimizada)" : "")
                            color: Theme.texto
                            font.family: Theme.fuente; font.pixelSize: 12
                        }
                    }
                    MouseArea {
                        anchors.fill: parent
                        hoverEnabled: true
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        onEntered: { dock.hoverVentana = index; dock.revelar() }
                        onExited: { if (dock.hoverVentana === index) dock.hoverVentana = -1; dock.esconderPronto() }
                        onClicked: function(mouse) {
                            if (mouse.button === Qt.RightButton) {
                                var p = ventana.mapToItem(null, 0, 0)
                                var fij = (Preferencias.dockFijadas || []).some(
                                    function(e) { return e.clase === modelData.clase })
                                dock.abrirMenu({ etiqueta: modelData.etiqueta,
                                    clase: modelData.clase, icono: modelData.icono,
                                    address: modelData.address,
                                    minimizada: modelData.minimizada,
                                    fijada: fij, esBase: false }, p.y)
                            } else
                                dock.restaurar(modelData.address, modelData.minimizada)
                        }
                    }
                }
            }
        }
    }

    MouseArea {
        anchors.fill: parent
        visible: dock.menuAbierto
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: dock.menuAbierto = false
    }
    Rectangle {
        visible: dock.menuAbierto
        x: dock.aLaDerecha ? dock.width - 76 - 230 : 76
        y: dock.menuY
        width: 230; height: columnaMenuDock.height + 16
        radius: 12; color: Theme.panelSolido
        border.color: Theme.borde; border.width: 1
        focus: dock.menuAbierto
        Keys.onEscapePressed: dock.menuAbierto = false
        Column {
            id: columnaMenuDock
            anchors { left: parent.left; right: parent.right
                      top: parent.top; margins: 8 }
            spacing: 2
            Text {
                text: dock.menuDatos.etiqueta || ""
                color: Theme.textoSuave; leftPadding: 12; height: 22
                font { family: Theme.fuente; pixelSize: 12 }
                elide: Text.ElideRight; width: parent.width
            }
            Repeater {
                model: [
                    { id: "abrir", texto: "Abrir", visible: true },
                    { id: "fijar", visible: true,
                      texto: dock.menuDatos.fijada ? "Desfijar del dock" : "Fijar al dock" },
                    { id: "cerrar", texto: "Cerrar ventana",
                      visible: !!dock.menuDatos.address },
                    { id: "ajustes", texto: "Ajustes del dock", visible: true }
                ]
                delegate: Rectangle {
                    required property var modelData
                    visible: modelData.visible
                    width: columnaMenuDock.width
                    height: visible ? 34 : 0
                    radius: 8
                    color: zonaMenuDock.containsMouse ? Theme.panel : "transparent"
                    Text {
                        anchors.left: parent.left; anchors.leftMargin: 12
                        anchors.verticalCenter: parent.verticalCenter
                        text: modelData.texto; color: Theme.texto
                        font { family: Theme.fuente; pixelSize: 14 }
                    }
                    MouseArea {
                        id: zonaMenuDock
                        anchors.fill: parent; hoverEnabled: true
                        onClicked: {
                            var d = dock.menuDatos
                            dock.menuAbierto = false
                            if (modelData.id === "abrir") dock.abrirDatos(d)
                            else if (modelData.id === "fijar") dock.alternarFijada(d)
                            else if (modelData.id === "cerrar") dock.cerrar(d.address)
                            else if (modelData.id === "ajustes") dock.ajustesDockClicked()
                        }
                    }
                }
            }
        }
    }
}
