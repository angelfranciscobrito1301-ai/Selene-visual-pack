import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

// Selector de temas Selene v3.32: pantalla propia (SUPER+T), NO
// Ajustes. Como la referencia de Angel: vista grande del tema y
// abajo las miniaturas que se deslizan a izquierda y derecha
// (arrastrar, rueda, flechas del teclado o botones ‹ ›).
// Tocar una miniatura aplica colores y fondo al instante.
PanelWindow {
    id: ventana
    property bool abierto: false
    property string temaActual: ""
    property int indice: 0

    readonly property string idioma: {
        var loc = Qt.locale().name.toLowerCase()
        if (loc.startsWith("pt")) return "pt"
        if (loc.startsWith("en")) return "en"
        return "es"
    }
    readonly property var textos: ({
        es: { titulo: "Selector de temas", aplicado: "Aplicado",
              ayuda: "Desliza las miniaturas a izquierda y derecha. Toca una para aplicar colores y fondo al instante. Esc cierra." },
        pt: { titulo: "Seletor de temas", aplicado: "Aplicado",
              ayuda: "Deslize as miniaturas para esquerda e direita. Toque em uma para aplicar cores e fundo na hora. Esc fecha." },
        en: { titulo: "Theme picker", aplicado: "Applied",
              ayuda: "Slide the thumbnails left and right. Tap one to apply colors and wallpaper instantly. Esc closes." }
    })[idioma]

    readonly property var temas: [
        { id: "selene", etiqueta: "Selene", imagen: "selene.png", fondo: "#12081f", superficie: "#1d0f33", acento1: "#ff5fa2", acento2: "#9b5cff", texto: "#f5eefc", desc: { es: "Rosa a morado sobre oscuro. El tema original de Selene.", pt: "Rosa a roxo sobre escuro. O tema original do Selene.", en: "Pink to purple on dark. The original Selene theme." } },
        { id: "lavanda", etiqueta: "Lavanda", imagen: "lavanda.svg", fondo: "#1e1e2e", superficie: "#313244", acento1: "#cba6f7", acento2: "#89b4fa", texto: "#cdd6f4", desc: { es: "Lavanda y azul suave, tranquilo para trabajar.", pt: "Lavanda e azul suave, tranquilo para trabalhar.", en: "Soft lavender and blue, calm for work." } },
        { id: "ciberpunk", etiqueta: "Ciberpunk", imagen: "ciberpunk.svg", fondo: "#0d0221", superficie: "#1a0533", acento1: "#ff2a6d", acento2: "#05d9e8", texto: "#fef9c3", desc: { es: "Neon rosa y cian sobre noche profunda. Puro gamer.", pt: "Neon rosa e ciano sobre noite profunda. Puro gamer.", en: "Pink and cyan neon over deep night. Pure gamer." } },
        { id: "oceano", etiqueta: "Oceano", imagen: "oceano.svg", fondo: "#04121f", superficie: "#0a2438", acento1: "#38bdf8", acento2: "#2563eb", texto: "#e0f2fe", desc: { es: "Azules de oceano, fresco y limpio.", pt: "Azuis de oceano, fresco e limpo.", en: "Ocean blues, fresh and clean." } },
        { id: "bosque", etiqueta: "Bosque", imagen: "bosque.svg", fondo: "#0a1a12", superficie: "#14301f", acento1: "#a3e635", acento2: "#16a34a", texto: "#f0fdf4", desc: { es: "Verde bosque suave, sin neon.", pt: "Verde floresta suave, sem neon.", en: "Soft forest green, no neon." } },
        { id: "atardecer", etiqueta: "Atardecer", imagen: "atardecer.svg", fondo: "#1f0a14", superficie: "#381426", acento1: "#fb923c", acento2: "#e11d48", texto: "#fff7ed", desc: { es: "Naranja y rosa de atardecer sobre oscuro.", pt: "Laranja e rosa do por do sol sobre escuro.", en: "Sunset orange and pink on dark." } },
        { id: "verde", etiqueta: "Verde", imagen: "verde.png", fondo: "#06140d", superficie: "#0c2417", acento1: "#39ff8e", acento2: "#00b37a", texto: "#eafff2", desc: { es: "Verde neon a esmeralda. Estilo gamer.", pt: "Verde neon a esmeralda. Estilo gamer.", en: "Neon green to emerald. Gamer style." } },
        { id: "gris", etiqueta: "Gris", imagen: "gris.png", fondo: "#101114", superficie: "#1c1e22", acento1: "#e8ebf0", acento2: "#8a93a3", texto: "#f2f3f5", desc: { es: "Grises elegantes, sobrio y sin colores fuertes.", pt: "Cinzas elegantes, sobrio e sem cores fortes.", en: "Elegant grays, sober, no strong colors." } }
    ]
    readonly property var temaVista: temas[Math.max(0, Math.min(indice, temas.length - 1))]

    function indiceDe(id) {
        for (var i = 0; i < temas.length; i++)
            if (temas[i].id === id) return i
        return 0
    }
    function toggle() {
        abierto = !abierto
        if (abierto) {
            if (!lector.running) lector.running = true
            teclado.forceActiveFocus()
        }
    }
    function mover(delta) {
        indice = Math.max(0, Math.min(temas.length - 1, indice + delta))
        centrar()
    }
    function centrar() {
        var destino = indice * 218 - tira.width / 2 + 104
        tira.contentX = Math.max(0, Math.min(
            Math.max(0, tira.contentWidth - tira.width), destino))
    }
    function aplicar(id) {
        temaActual = id
        indice = indiceDe(id)
        // cambiar-tema.sh aplica colores/fondo; ajustes.json solo
        // actualiza la clave fondo sin pisar las demas preferencias.
        Quickshell.execDetached(["bash", "-c",
            "bash ~/.config/selene/theme/cambiar-tema.sh \"$1\"; " +
            "python3 - \"$1\" <<'PY' 2>/dev/null\n" +
            "import json, os, sys\n" +
            "p = os.path.expanduser('~/.config/selene/ajustes.json')\n" +
            "try:\n    d = json.load(open(p))\n" +
            "except Exception:\n    d = {}\n" +
            "d['fondo'] = sys.argv[1]\n" +
            "json.dump(d, open(p, 'w'))\nPY",
            "selene-temas", id])
    }

    Process {
        id: lector
        command: ["bash", "-c",
            "bash ~/.config/selene/theme/cambiar-tema.sh actual 2>/dev/null"]
        stdout: StdioCollector {
            onStreamFinished: {
                var id = text.trim()
                if (id !== "") {
                    ventana.temaActual = id
                    ventana.indice = ventana.indiceDe(id)
                    ventana.centrar()
                }
            }
        }
    }

    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"
    visible: abierto
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "selene-selector-temas"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    exclusiveZone: 0

    Rectangle {
        anchors.fill: parent
        color: "#b3000000"
        MouseArea { anchors.fill: parent; onClicked: ventana.abierto = false }
    }

    Item {
        id: teclado
        anchors.fill: parent
        focus: true
        Keys.onPressed: function(event) {
            if (event.key === Qt.Key_Escape) ventana.abierto = false
            else if (event.key === Qt.Key_Left) ventana.mover(-1)
            else if (event.key === Qt.Key_Right) ventana.mover(1)
            else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter)
                ventana.aplicar(ventana.temaVista.id)
            else return
            event.accepted = true
        }
    }

    Rectangle {
        id: panel
        anchors.centerIn: parent
        width: Math.min(parent.width - 36, 980)
        height: Math.min(parent.height - 36, 640)
        radius: 18
        color: Theme.panel
        border.color: Theme.borde
        border.width: 1
        Cristal {}
        MouseArea { anchors.fill: parent }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 18
            spacing: 12

            RowLayout {
                Layout.fillWidth: true
                Text {
                    text: ventana.textos.titulo
                    color: Theme.texto
                    font { family: Theme.fuente; pixelSize: 22; bold: true }
                }
                Item { Layout.fillWidth: true }
                Text {
                    text: "✕"
                    color: Theme.textoSuave
                    font { family: Theme.fuente; pixelSize: 18 }
                    MouseArea {
                        anchors.fill: parent
                        anchors.margins: -8
                        onClicked: ventana.abierto = false
                    }
                }
            }

            // Vista grande del tema elegido, como la referencia
            Rectangle {
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.minimumHeight: 220
                radius: 16; clip: true
                color: ventana.temaVista.fondo
                border.width: 2
                border.color: ventana.temaActual === ventana.temaVista.id
                              ? ventana.temaVista.acento1 : Theme.borde
                Image {
                    anchors.fill: parent
                    source: "file://" + Quickshell.env("HOME")
                            + "/.config/selene/wallpapers/"
                            + ventana.temaVista.imagen
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                }
                Rectangle {
                    anchors.fill: parent
                    gradient: Gradient {
                        GradientStop { position: 0.45; color: "#00000000" }
                        GradientStop { position: 1.0; color: "#b3000000" }
                    }
                }
                Rectangle {
                    anchors { top: parent.top; left: parent.left
                              right: parent.right; margins: 12 }
                    height: 30; radius: 15; opacity: 0.92
                    color: ventana.temaVista.superficie
                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 14; anchors.rightMargin: 14
                        spacing: 8
                        Rectangle { width: 12; height: 12; radius: 6
                                    color: ventana.temaVista.acento1 }
                        Rectangle { width: 12; height: 12; radius: 6
                                    color: ventana.temaVista.acento2 }
                        Text {
                            text: "Selene OS"
                            color: ventana.temaVista.texto
                            font { family: Theme.fuente; pixelSize: 12; bold: true }
                        }
                        Item { Layout.fillWidth: true }
                        Text {
                            text: ventana.temaVista.etiqueta
                            color: ventana.temaVista.texto
                            font { family: Theme.fuente; pixelSize: 12 }
                        }
                    }
                }
                Rectangle {
                    anchors { left: parent.left; leftMargin: 12
                              verticalCenter: parent.verticalCenter }
                    width: 34; height: 170; radius: 17; opacity: 0.92
                    color: ventana.temaVista.superficie
                    ColumnLayout {
                        anchors.centerIn: parent; spacing: 12
                        Rectangle { width: 16; height: 16; radius: 8
                                    color: ventana.temaVista.acento1 }
                        Rectangle { width: 16; height: 16; radius: 8
                                    color: ventana.temaVista.acento2 }
                        Rectangle { width: 16; height: 16; radius: 8
                                    color: ventana.temaVista.texto }
                        Rectangle { width: 16; height: 16; radius: 8
                                    color: ventana.temaVista.acento1 }
                    }
                }
                ColumnLayout {
                    anchors { left: parent.left; right: parent.right
                              bottom: parent.bottom; margins: 18 }
                    anchors.leftMargin: 58
                    spacing: 4
                    RowLayout {
                        spacing: 10
                        Text {
                            text: ventana.temaVista.etiqueta
                            color: ventana.temaVista.texto
                            font { family: Theme.fuente; pixelSize: 28; bold: true }
                        }
                        Rectangle {
                            visible: ventana.temaActual === ventana.temaVista.id
                            width: textoAplicado.implicitWidth + 20
                            height: 24; radius: 12
                            color: ventana.temaVista.acento2
                            Text {
                                id: textoAplicado
                                anchors.centerIn: parent
                                text: ventana.textos.aplicado
                                color: ventana.temaVista.texto
                                font { family: Theme.fuente; pixelSize: 11; bold: true }
                            }
                        }
                    }
                    Text {
                        Layout.fillWidth: true
                        wrapMode: Text.Wrap
                        text: ventana.temaVista.desc[ventana.idioma]
                        color: ventana.temaVista.texto
                        font { family: Theme.fuente; pixelSize: 13 }
                    }
                }
                MouseArea {
                    anchors.fill: parent
                    onClicked: ventana.aplicar(ventana.temaVista.id)
                }
            }

            // Miniaturas abajo: se deslizan izquierda/derecha
            RowLayout {
                Layout.fillWidth: true
                spacing: 6
                Text {
                    text: "‹"
                    color: Theme.texto
                    font { family: Theme.fuente; pixelSize: 30; bold: true }
                    MouseArea {
                        anchors.fill: parent
                        anchors.margins: -6
                        onClicked: ventana.mover(-1)
                    }
                }
                Flickable {
                    id: tira
                    Layout.fillWidth: true
                    Layout.preferredHeight: 140
                    contentWidth: fila.implicitWidth
                    contentHeight: height
                    flickableDirection: Flickable.HorizontalFlick
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds
                    Behavior on contentX {
                        NumberAnimation { duration: 220; easing.type: Easing.OutCubic }
                    }
                    Row {
                        id: fila
                        spacing: 10
                        Repeater {
                            model: ventana.temas
                            Column {
                                required property var modelData
                                required property int index
                                width: 208; spacing: 4
                                Rectangle {
                                    width: 208; height: 112
                                    radius: 12; clip: true
                                    color: modelData.fondo
                                    border.width: ventana.indice === index ? 3 : 1
                                    border.color: ventana.indice === index
                                                  ? modelData.acento1 : Theme.borde
                                    Image {
                                        anchors.fill: parent
                                        source: "file://" + Quickshell.env("HOME")
                                                + "/.config/selene/wallpapers/"
                                                + modelData.imagen
                                        fillMode: Image.PreserveAspectCrop
                                        asynchronous: true
                                    }
                                    Rectangle {
                                        anchors { left: parent.left; right: parent.right
                                                  bottom: parent.bottom }
                                        height: 5
                                        color: modelData.acento1
                                    }
                                    MouseArea {
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        onEntered: ventana.indice = index
                                        onClicked: ventana.aplicar(modelData.id)
                                    }
                                }
                                Text {
                                    width: 208
                                    horizontalAlignment: Text.AlignHCenter
                                    elide: Text.ElideRight
                                    text: (ventana.temaActual === modelData.id ? "● " : "")
                                          + modelData.etiqueta
                                    color: Theme.texto
                                    font { family: Theme.fuente; pixelSize: 12
                                           bold: ventana.indice === index }
                                }
                            }
                        }
                    }
                }
                Text {
                    text: "›"
                    color: Theme.texto
                    font { family: Theme.fuente; pixelSize: 30; bold: true }
                    MouseArea {
                        anchors.fill: parent
                        anchors.margins: -6
                        onClicked: ventana.mover(1)
                    }
                }
            }

            Text {
                Layout.fillWidth: true
                wrapMode: Text.Wrap
                text: ventana.textos.ayuda
                color: Theme.textoSuave
                font { family: Theme.fuente; pixelSize: 11 }
            }
        }
    }
}
