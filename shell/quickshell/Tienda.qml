import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Io

// Tienda de aplicaciones de Selene: apps hechas por la comunidad.
// Fuentes, en orden de confianza: repositorios oficiales de Arch y el
// repositorio propio firmado de Selene. Nada se instala sin que el
// usuario vea nombre, fuente y tamano, y confirme con su contrasena.
// Sin publicidad, sin rastreo, sin cuentas.
PanelWindow {
    id: ventana
    property bool abierto: false
    property bool maximizado: false
    property var apps: []
    property string categoria: "Todas"
    function toggle() { abierto = !abierto; if (abierto) lector.running = true }
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"
    visible: abierto
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "selene-tienda"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    exclusiveZone: 0

    // Catalogo comunitario destacado: nombre, paquete, categoria, descripcion.
    // La lista viva la mantiene el repositorio Selene; esto es la vitrina.
    property var catalogo: [
        { n: "Firefox", p: "firefox", c: "Internet", d: "Navegador libre y rápido." },
        { n: "Steam", p: "steam", c: "Juegos", d: "Tu biblioteca de juegos con Proton." },
        { n: "Lutris", p: "lutris", c: "Juegos", d: "Juegos de todas las tiendas en un solo lugar." },
        { n: "LibreOffice", p: "libreoffice-fresh", c: "Oficina", d: "Documentos, hojas y presentaciones." },
        { n: "VLC", p: "vlc", c: "Multimedia", d: "Reproduce casi cualquier video o música." },
        { n: "OBS Studio", p: "obs-studio", c: "Multimedia", d: "Graba y transmite tu pantalla." },
        { n: "Audacity", p: "audacity", c: "Multimedia", d: "Edita audio como un profesional." },
        { n: "GIMP", p: "gimp", c: "Creación", d: "Edita imágenes, alternativa libre a Photoshop." },
        { n: "Inkscape", p: "inkscape", c: "Creación", d: "Dibujo vectorial libre." },
        { n: "Kdenlive", p: "kdenlive", c: "Creación", d: "Edita video sin pagar suscripción." },
        { n: "Thunderbird", p: "thunderbird", c: "Internet", d: "Tu correo en una sola aplicación." },
        { n: "MangoHud", p: "mangohud", c: "Juegos", d: "FPS y temperatura mientras juegas." },
        { n: "GameMode", p: "gamemode", c: "Juegos", d: "Prioriza tu juego para sacar más FPS." },
        { n: "Gamescope", p: "gamescope", c: "Juegos", d: "Sesión de juego a pantalla completa, estilo consola." },
        { n: "Wine", p: "wine", c: "Windows", d: "Programas y juegos de Windows en Selene." }
    ]
    property var instaladas: ({})
    Process {
        id: lector
        command: ["bash", "-c", "pacman -Qq 2>/dev/null"]
        stdout: StdioCollector {
            onStreamFinished: {
                var mapa = {}
                for (var linea of text.trim().split("\n")) mapa[linea] = true
                ventana.instaladas = mapa
            }
        }
    }

    MouseArea { anchors.fill: parent; onClicked: ventana.abierto = false }
    Rectangle {
        anchors.centerIn: parent
        width: ventana.maximizado ? parent.width - 36 : Math.min(860, parent.width - 36)
        height: ventana.maximizado ? parent.height - 36 : Math.min(600, parent.height - 36)
        radius: ventana.maximizado ? 0 : Theme.radio + 8
        color: Theme.panel
        border.color: Theme.borde; border.width: 1
        Cristal {}
        MouseArea { anchors.fill: parent }
        // Trio propio fijo: panel Selene, no cliente Hyprland.
        // Minimizar oculta conservando estado (categoria/busqueda,
        // perfil o datos del cortafuegos); se reabre desde su icono.
        BotonesPanel {
            anchors { top: parent.top; right: parent.right; margins: 16 }
            z: 2
            onCerrar: ventana.abierto = false
            onMinimizar: ventana.abierto = false
            onMaximizar: ventana.maximizado = !ventana.maximizado
        }
        Column {
            anchors.fill: parent; anchors.margins: 24; spacing: 14
            Row {
                spacing: 14
                Text {
                    text: "Tienda Selene"
                    color: Theme.texto
                    font { family: Theme.fuente; pixelSize: 26; bold: true }
                }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: "aplicaciones libres, hechas por la comunidad"
                    color: Theme.acentoSuave
                    font { family: Theme.fuente; pixelSize: 13 }
                }
            }
            Rectangle {
                width: parent.width; height: 42
                radius: Theme.radio
                color: Theme.panelSolido
                border.color: Theme.acento2; border.width: 1
                TextInput {
                    id: buscarTienda
                    anchors.fill: parent; anchors.margins: 12
                    color: Theme.texto
                    font { family: Theme.fuente; pixelSize: 15 }
                }
                Text {
                    anchors.fill: parent; anchors.margins: 12
                    visible: buscarTienda.text === ""
                    text: "Buscar en la tienda…"
                    color: Theme.textoSuave
                    font { family: Theme.fuente; pixelSize: 15 }
                }
            }
            Row {
                spacing: 8
                Repeater {
                    model: ["Todas", "Juegos", "Internet", "Oficina", "Multimedia", "Creación", "Windows"]
                    Rectangle {
                        required property var modelData
                        width: etiqueta.implicitWidth + 24; height: 34
                        radius: 17
                        color: ventana.categoria === modelData ? Theme.acento2 : Theme.panelSolido
                        Text {
                            id: etiqueta
                            anchors.centerIn: parent
                            text: modelData
                            color: Theme.texto
                            font { family: Theme.fuente; pixelSize: 13; bold: true }
                        }
                        MouseArea {
                            anchors.fill: parent
                            onClicked: ventana.categoria = modelData
                        }
                    }
                }
            }
            GridView {
                width: parent.width; height: parent.height - 206
                cellWidth: 268; cellHeight: 132
                clip: true
                model: ventana.catalogo.filter(a =>
                    (ventana.categoria === "Todas" || a.c === ventana.categoria) &&
                    a.n.toLowerCase().includes(buscarTienda.text.toLowerCase()))
                delegate: Rectangle {
                    required property var modelData
                    width: 256; height: 120
                    radius: Theme.radio
                    color: Theme.panelSolido
                    border.color: Theme.borde; border.width: 1
                    Column {
                        anchors.fill: parent; anchors.margins: 14; spacing: 5
                        Text {
                            text: modelData.n
                            color: Theme.texto
                            font { family: Theme.fuente; pixelSize: 16; bold: true }
                        }
                        Text {
                            width: parent.width
                            text: modelData.d
                            color: Theme.textoSuave
                            wrapMode: Text.Wrap
                            font { family: Theme.fuente; pixelSize: 12 }
                        }
                        Rectangle {
                            width: 118; height: 32; radius: 16
                            color: ventana.instaladas[modelData.p] ? Theme.borde : Theme.acento1
                            Text {
                                anchors.centerIn: parent
                                text: ventana.instaladas[modelData.p] ? "Abrir" : "Instalar"
                                color: Theme.texto
                                font { family: Theme.fuente; pixelSize: 13; bold: true }
                            }
                            MouseArea {
                                anchors.fill: parent
                                onClicked: {
                                    if (ventana.instaladas[modelData.p]) {
                                        var bin = { "libreoffice-fresh": "libreoffice",
                                                    "obs-studio": "obs" }[modelData.p] || modelData.p
                                        Quickshell.execDetached(["bash", "-c", bin])
                                        ventana.abierto = false
                                    } else {
                                        // Cerrar ANTES de abrir kitty/sudo: la
                                        // Tienda es Overlay y tapaba la
                                        // contrasena (fallo auditoria).
                                        ventana.abierto = false
                                        Quickshell.execDetached(["bash", "-c",
                                            "kitty -e sudo pacman -S --needed " + modelData.p])
                                    }
                                }
                            }
                        }
                    }
                }
            }
            Text {
                text: "Fuente: repositorios oficiales y repositorio Selene firmado. Nada se instala sin tu contraseña."
                color: Theme.textoSuave
                font { family: Theme.fuente; pixelSize: 11 }
            }
        }
    }
}
