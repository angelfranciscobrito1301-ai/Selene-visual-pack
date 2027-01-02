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
    function toggle() { abierto = !abierto }
    property bool refrescoPendiente: false
    property bool instaladasCargadas: false
    property int instaladasCuenta: 0
    // Sube en cada carga: los delegados dependen de ella via
    // estaInstalada(), asi los botones se reevaluan aunque el
    // mapa de instaladas sea el mismo objeto de antes.
    property int instaladasRevision: 0
    property int intentosInstaladas: 0
    function estaInstalada(paquete) {
        return ventana.instaladasRevision >= 0
            && !!ventana.instaladas[paquete]
    }
    function refrescarInstaladas() {
        if (lector.running) refrescoPendiente = true
        else lector.running = true
    }
    onAbiertoChanged: if (abierto) {
        intentosInstaladas = 0
        refrescarInstaladas()
    }
    // Reintento acotado mientras este abierta: si no cargo, o
    // cargo 0 (sospechoso: la ISO ya trae varias del catalogo),
    // reintenta hasta 5 veces y para. Nada de bucle infinito.
    Timer {
        interval: 1200; repeat: true
        running: ventana.abierto && ventana.intentosInstaladas < 5
            && (!ventana.instaladasCargadas
                || ventana.instaladasCuenta === 0)
        onTriggered: {
            ventana.intentosInstaladas++
            ventana.refrescarInstaladas()
        }
    }
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"
    visible: abierto
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "selene-tienda"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    exclusiveZone: 0

    // Catalogo ampliado: solo paquetes oficiales Arch Extra/Multilib.
    // ONLYOFFICE y Brave quedan fuera: en Arch son AUR, no oficiales,
    // y pacman no podria instalarlos (boton muerto).
    property var catalogo: [
        { n: "Firefox", p: "firefox", c: "Internet", d: "Navegador libre y rápido.", i: "firefox", b: "firefox", f: "Extra" },
        { n: "Chromium", p: "chromium", c: "Internet", d: "Navegador abierto base de Chrome.", i: "chromium", b: "chromium", f: "Extra" },
        { n: "Thunderbird", p: "thunderbird", c: "Internet", d: "Tu correo en una sola aplicación.", i: "thunderbird", b: "thunderbird", f: "Extra" },
        { n: "Discord", p: "discord", c: "Comunicación", d: "Voz, video y comunidades para jugar.", i: "discord", b: "discord", f: "Extra" },
        { n: "Telegram", p: "telegram-desktop", c: "Comunicación", d: "Mensajería rápida con canales y grupos.", i: "telegram", b: "telegram-desktop", f: "Extra" },
        { n: "Signal", p: "signal-desktop", c: "Comunicación", d: "Mensajería privada y cifrada.", i: "signal-desktop", b: "signal-desktop", f: "Extra" },
        { n: "Element", p: "element-desktop", c: "Comunicación", d: "Chat Matrix libre y federado.", i: "element", b: "element-desktop", f: "Extra" },
        { n: "qBittorrent", p: "qbittorrent", c: "Internet", d: "Descargas torrent sin publicidad.", i: "qbittorrent", b: "qbittorrent", f: "Extra" },
        { n: "LibreOffice", p: "libreoffice-fresh", c: "Oficina", d: "Documentos, hojas y presentaciones.", i: "libreoffice-writer", b: "libreoffice", f: "Extra" },
        { n: "Okular", p: "okular", c: "Oficina", d: "Lee y anota documentos PDF.", i: "okular", b: "okular", f: "Extra" },
        { n: "Evince", p: "evince", c: "Oficina", d: "Lector ligero de PDF y documentos.", i: "evince", b: "evince", f: "Extra" },
        { n: "Calibre", p: "calibre", c: "Oficina", d: "Organiza y convierte tus libros electrónicos.", i: "calibre", b: "calibre", f: "Extra" },
        { n: "Krita", p: "krita", c: "Creación", d: "Pintura digital e ilustración profesional.", i: "krita", b: "krita", f: "Extra" },
        { n: "GIMP", p: "gimp", c: "Creación", d: "Edita imágenes, alternativa libre a Photoshop.", i: "gimp", b: "gimp", f: "Extra" },
        { n: "Inkscape", p: "inkscape", c: "Creación", d: "Dibujo vectorial libre.", i: "inkscape", b: "inkscape", f: "Extra" },
        { n: "Blender", p: "blender", c: "Creación", d: "Modelado, animación y render 3D.", i: "blender", b: "blender", f: "Extra" },
        { n: "Kdenlive", p: "kdenlive", c: "Creación", d: "Edita video sin pagar suscripción.", i: "kdenlive", b: "kdenlive", f: "Extra" },
        { n: "Shotcut", p: "shotcut", c: "Creación", d: "Editor de video sencillo y potente.", i: "shotcut", b: "shotcut", f: "Extra" },
        { n: "darktable", p: "darktable", c: "Creación", d: "Revela y edita fotos RAW.", i: "darktable", b: "darktable", f: "Extra" },
        { n: "OBS Studio", p: "obs-studio", c: "Multimedia", d: "Graba y transmite tu pantalla.", i: "obs", b: "obs", f: "Extra" },
        { n: "Audacity", p: "audacity", c: "Multimedia", d: "Edita audio como un profesional.", i: "audacity", b: "audacity", f: "Extra" },
        { n: "VLC", p: "vlc", c: "Multimedia", d: "Reproduce casi cualquier video o música.", i: "vlc", b: "vlc", f: "Extra" },
        { n: "mpv", p: "mpv", c: "Multimedia", d: "Reproductor ligero y muy rápido.", i: "mpv", b: "mpv --player-operation-mode=pseudo-gui", f: "Extra" },
        { n: "HandBrake", p: "handbrake", c: "Multimedia", d: "Convierte videos a formatos más livianos.", i: "fr.handbrake.ghb", b: "ghb", f: "Extra" },
        { n: "Strawberry", p: "strawberry", c: "Multimedia", d: "Reproductor y biblioteca de música.", i: "strawberry", b: "strawberry", f: "Extra" },
        { n: "Steam", p: "steam", c: "Juegos", d: "Tu biblioteca de juegos con Proton.", i: "steam", b: "steam", f: "Multilib" },
        { n: "Lutris", p: "lutris", c: "Juegos", d: "Juegos de todas las tiendas en un solo lugar.", i: "lutris", b: "lutris", f: "Extra" },
        { n: "RetroArch", p: "retroarch", c: "Juegos", d: "Consolas retro en una sola app. Sin juegos incluidos.", i: "retroarch", b: "retroarch", f: "Extra" },
        { n: "Dolphin", p: "dolphin-emu", c: "Juegos", d: "Emulador de GameCube y Wii. Sin juegos incluidos.", i: "dolphin-emu", b: "dolphin-emu", f: "Extra" },
        { n: "PCSX2", p: "pcsx2", c: "Juegos", d: "Emulador de PlayStation 2. Sin juegos ni BIOS.", i: "pcsx2", b: "pcsx2", f: "Extra" },
        { n: "PPSSPP", p: "ppsspp", c: "Juegos", d: "Emulador de PSP. Sin juegos incluidos.", i: "ppsspp", b: "PPSSPPSDL", f: "Extra" },
        { n: "mGBA", p: "mgba-qt", c: "Juegos", d: "Emulador de Game Boy y Game Boy Advance.", i: "mgba", b: "mgba-qt", f: "Extra" },
        { n: "ScummVM", p: "scummvm", c: "Juegos", d: "Aventuras gráficas clásicas. Sin juegos incluidos.", i: "scummvm", b: "scummvm", f: "Extra" },
        { n: "DOSBox Staging", p: "dosbox-staging", c: "Juegos", d: "Juegos clásicos de DOS en PC moderna.", i: "dosbox", b: "dosbox", f: "Extra" },
        { n: "SuperTuxKart", p: "supertuxkart", c: "Juegos", d: "Carreras arcade libres y divertidas.", i: "supertuxkart", b: "supertuxkart", f: "Extra" },
        { n: "0 A.D.", p: "0ad", c: "Juegos", d: "Estrategia histórica en tiempo real.", i: "0ad", b: "0ad", f: "Extra" },
        { n: "Battle for Wesnoth", p: "wesnoth", c: "Juegos", d: "Estrategia por turnos y fantasía.", i: "wesnoth", b: "wesnoth", f: "Extra" },
        { n: "MangoHud", p: "mangohud", c: "Juegos", d: "FPS y temperatura mientras juegas.", i: "io.github.flightlessmango.mangohud", b: "", f: "Extra" },
        { n: "GameMode", p: "gamemode", c: "Juegos", d: "Prioriza tu juego para sacar más FPS.", i: "gamemode", b: "", f: "Extra" },
        { n: "Gamescope", p: "gamescope", c: "Juegos", d: "Sesión de juego a pantalla completa, estilo consola.", i: "gamescope", b: "", f: "Extra" },
        { n: "Wine", p: "wine", c: "Windows", d: "Programas y juegos de Windows en Selene.", i: "wine", b: "winecfg", f: "Extra" },
        { n: "Bottles", p: "bottles", c: "Windows", d: "Apps de Windows en botellas separadas y ordenadas.", i: "com.usebottles.bottles", b: "bottles", f: "Extra" },
        { n: "Winetricks", p: "winetricks", c: "Windows", d: "Componentes que piden algunos programas Windows.", i: "winetricks", b: "winetricks", f: "Extra" },
        { n: "Protontricks", p: "protontricks", c: "Windows", d: "Ajustes para juegos de Steam con Proton.", i: "com.github.Matoking.protontricks", b: "protontricks --gui", f: "Extra" },
        { n: "KeePassXC", p: "keepassxc", c: "Utilidades", d: "Tus contraseñas guardadas y cifradas.", i: "keepassxc", b: "keepassxc", f: "Extra" },
        { n: "Flameshot", p: "flameshot", c: "Utilidades", d: "Capturas de pantalla con anotaciones.", i: "flameshot", b: "flameshot gui", f: "Extra" },
        { n: "BleachBit", p: "bleachbit", c: "Utilidades", d: "Limpia archivos temporales y libera espacio.", i: "bleachbit", b: "bleachbit", f: "Extra" },
        { n: "GParted", p: "gparted", c: "Utilidades", d: "Particiones y discos con cuidado.", i: "gparted", b: "pkexec gparted", f: "Extra" },
        { n: "Ark", p: "ark", c: "Utilidades", d: "Abre y crea archivos ZIP, RAR y más.", i: "ark", b: "ark", f: "Extra" },
        { n: "Filelight", p: "filelight", c: "Utilidades", d: "Mira qué carpetas ocupan más disco.", i: "filelight", b: "filelight", f: "Extra" },
        { n: "Baobab", p: "baobab", c: "Utilidades", d: "Analiza el uso del disco por carpetas.", i: "baobab", b: "baobab", f: "Extra" },
        { n: "Nextcloud", p: "nextcloud-client", c: "Utilidades", d: "Sincroniza tus archivos con tu nube.", i: "nextcloud", b: "nextcloud", f: "Extra" },
        { n: "VeraCrypt", p: "veracrypt", c: "Utilidades", d: "Discos y carpetas cifradas con contraseña.", i: "veracrypt", b: "veracrypt", f: "Extra" },
        { n: "VS Code (Code OSS)", p: "code", c: "Desarrollo", d: "Editor de código libre, base de VS Code.", i: "code", b: "code", f: "Extra" },
        { n: "Godot", p: "godot", c: "Desarrollo", d: "Crea juegos 2D y 3D sin pagar licencia.", i: "godot", b: "godot", f: "Extra" },
        { n: "Kate", p: "kate", c: "Desarrollo", d: "Editor de texto avanzado de KDE.", i: "kate", b: "kate", f: "Extra" },
        { n: "Neovim", p: "neovim", c: "Desarrollo", d: "Editor rápido para terminal.", i: "nvim", b: "kitty -e nvim", f: "Extra" }
    ]
    property var instaladas: ({})
    // Via archivo (la de Preferencias.qml, que si funciona):
    // dos lectores por stdout de Process no entregaron el mapa
    // en runtime (29 StdioCollector, 31 SplitParser), asi que el
    // Process ya no parsea nada. Bash comprueba el directorio
    // local de pacman (/var/lib/pacman/local/<paquete>-<version>,
    // sin lock ni base de datos) y escribe el resultado atomico
    // a ~/.cache/selene/tienda-instaladas.txt; el FileView de
    // abajo lo lee. El patron -[0-9] evita falsos como
    // steam-devices para steam.
    Process {
        id: lector
        command: ["bash", "-c",
            "mkdir -p ~/.cache/selene; "
            + "tmp=~/.cache/selene/.tienda-instaladas.tmp; : > \"$tmp\"; "
            + "for p in " + ventana.catalogo.map(a => a.p).join(" ")
            + "; do for d in /var/lib/pacman/local/$p-[0-9]*; do "
            + "[ -d \"$d\" ] && echo \"$p\" >> \"$tmp\" && break; "
            + "done; done; "
            + "mv \"$tmp\" ~/.cache/selene/tienda-instaladas.txt"]
        onExited: {
            archivoInstaladas.reload()
            if (ventana.refrescoPendiente) {
                ventana.refrescoPendiente = false
                lector.running = true
            }
        }
    }
    FileView {
        id: archivoInstaladas
        path: Quickshell.env("HOME")
            + "/.cache/selene/tienda-instaladas.txt"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            var mapa = {}
            for (var linea of text().split("\n")) {
                var paquete = linea.trim()
                if (paquete !== "") mapa[paquete] = true
            }
            ventana.instaladas = mapa
            ventana.instaladasCuenta = Object.keys(mapa).length
            ventana.instaladasCargadas = true
            ventana.instaladasRevision++
        }
        // Sin archivo todavia (primera apertura): el lector lo
        // crea al abrir y el reload de onExited lo recoge.
        onLoadFailed: {}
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
            Flickable {
                width: parent.width; height: 36
                contentWidth: filaCategorias.width; clip: true
                Row {
                id: filaCategorias
                spacing: 8
                Repeater {
                    model: ["Todas", "Juegos", "Internet", "Comunicación", "Oficina", "Multimedia", "Creación", "Windows", "Utilidades", "Desarrollo"]
                    Rectangle {
                        required property var modelData
                        width: etiqueta.implicitWidth + 24; height: 34
                        radius: 17
                        color: ventana.categoria === modelData ? Theme.acento2 : Theme.panelSolido
                        Text {
                            id: etiqueta
                            anchors.centerIn: parent
                            text: modelData
                            color: ventana.categoria === modelData
                                ? Theme.fondo : Theme.texto
                            font { family: Theme.fuente; pixelSize: 13; bold: true }
                        }
                        MouseArea {
                            anchors.fill: parent
                            onClicked: ventana.categoria = modelData
                        }
                    }
                }
                }
            }
            GridView {
                width: parent.width; height: parent.height - 206
                cellWidth: 268; cellHeight: 150
                clip: true
                model: ventana.catalogo.filter(a =>
                    (ventana.categoria === "Todas" || a.c === ventana.categoria) &&
                    (a.n + " " + a.d + " " + a.p).toLowerCase().includes(buscarTienda.text.toLowerCase()))
                delegate: Rectangle {
                    required property var modelData
                    width: 256; height: 138
                    radius: Theme.radio
                    color: Theme.panelSolido
                    border.color: Theme.borde; border.width: 1
                    Row {
                        anchors.fill: parent; anchors.margins: 14; spacing: 12
                        Item {
                            width: 58; height: 58
                            // 1) icono del paquete/tema instalado (oficial)
                            Image {
                                id: iconoApp
                                anchors.fill: parent
                                source: { try { return Quickshell.iconPath(modelData.i, true) } catch (e) { return "" } }
                                fillMode: Image.PreserveAspectFit
                                visible: status === Image.Ready
                            }
                            // 2) imagen del catalogo (tienda-iconos/<paquete>.svg)
                            Image {
                                id: iconoCatalogo
                                anchors.fill: parent
                                source: iconoApp.status === Image.Ready ? ""
                                    : Qt.resolvedUrl("tienda-iconos/" + modelData.p + ".svg")
                                fillMode: Image.PreserveAspectFit
                                visible: status === Image.Ready
                            }
                            // 3) respaldo con inicial (GameMode/Gamescope)
                            Rectangle {
                                anchors.fill: parent; radius: 14
                                visible: iconoApp.status !== Image.Ready
                                    && iconoCatalogo.status !== Image.Ready
                                color: Theme.acento2
                                Text {
                                    anchors.centerIn: parent
                                    text: modelData.n.charAt(0)
                                    color: Theme.fondo
                                    font { family: Theme.fuente; pixelSize: 24; bold: true }
                                }
                            }
                        }
                        Column {
                            width: parent.width - 70; spacing: 4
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
                                maximumLineCount: 2; elide: Text.ElideRight
                                font { family: Theme.fuente; pixelSize: 12 }
                            }
                            Row {
                                spacing: 8
                                Rectangle {
                                    width: ventana.estaInstalada(modelData.p) ? 70 : 118
                                    height: 32; radius: 16
                                    color: ventana.estaInstalada(modelData.p) ? Theme.borde : Theme.acento1
                                    Text {
                                        anchors.centerIn: parent
                                        text: !ventana.estaInstalada(modelData.p) ? "Instalar"
                                            : (modelData.b ? "Abrir" : "Instalada ✓")
                                        // Instalar va sobre acento claro:
                                        // texto oscuro o no se lee.
                                        color: ventana.estaInstalada(modelData.p)
                                            ? Theme.texto : Theme.fondo
                                        font { family: Theme.fuente; pixelSize: 13; bold: true }
                                    }
                                    MouseArea {
                                        anchors.fill: parent
                                        enabled: !ventana.estaInstalada(modelData.p) || !!modelData.b
                                        onClicked: {
                                            if (ventana.estaInstalada(modelData.p)) {
                                                Quickshell.execDetached(["bash", "-c", modelData.b])
                                                ventana.abierto = false
                                            } else {
                                                ventana.abierto = false
                                                Quickshell.execDetached(["bash", "-c",
                                                    "kitty -e sudo pacman -S --needed " + modelData.p])
                                            }
                                        }
                                    }
                                }
                                Rectangle {
                                    visible: !!ventana.estaInstalada(modelData.p)
                                    width: 80; height: 32; radius: 16
                                    color: Theme.panelSolido
                                    border.color: Theme.borde; border.width: 1
                                    Text {
                                        anchors.centerIn: parent
                                        text: "Desinstalar"
                                        color: Theme.texto
                                        font { family: Theme.fuente; pixelSize: 12; bold: true }
                                    }
                                    MouseArea {
                                        anchors.fill: parent
                                        onClicked: {
                                            // Terminal visible: contrasena y
                                            // confirmacion (con dependencias)
                                            // las da el usuario, nunca en silencio.
                                            ventana.abierto = false
                                            Quickshell.execDetached(["bash", "-c",
                                                "kitty -e sudo pacman -Rns " + modelData.p])
                                        }
                                    }
                                }
                            }
                            Text {
                                width: parent.width
                                text: (ventana.estaInstalada(modelData.p) ? "Instalada ✓ · " : "")
                                    + modelData.f + " · " + modelData.p
                                color: Theme.textoSuave
                                elide: Text.ElideRight
                                font { family: Theme.fuente; pixelSize: 10 }
                            }
                        }
                    }
                }
            }
            Text {
                text: "Fuente: repositorios oficiales de Arch (Extra/Multilib). Sin AUR. Nada se instala sin tu contraseña."
                    + (ventana.instaladasCargadas
                        ? "  ·  " + ventana.instaladasCuenta
                            + " del catálogo ya instaladas"
                        : "  ·  Comprobando instaladas…")
                color: Theme.textoSuave
                font { family: Theme.fuente; pixelSize: 11 }
            }
        }
    }
}
