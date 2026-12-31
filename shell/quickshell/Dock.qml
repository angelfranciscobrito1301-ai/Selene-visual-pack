import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io

// Dock lateral Selene v3.16: posicion izquierda/derecha y
// magnificacion personalizables en Ajustes > Personalizacion
// (Preferencias.qml, se aplica al instante). Siempre lateral,
// nunca inferior. Ligero: solo reacciona al mouse.
PanelWindow {
    id: dock
    readonly property bool aLaDerecha: Preferencias.dockPosicion === "derecha"
    anchors {
        left: !dock.aLaDerecha; right: dock.aLaDerecha
        top: true; bottom: true
    }
    margins { left: 10; right: 10 }
    implicitWidth: 264
    // Superficie ancha para que el tooltip no se recorte; la mascara
    // limita el clic a la pastilla del dock y, al pasar el mouse, a
    // la franja del tooltip. Sin mascara, el resto es transparente
    // pero bloquearia el clic derecho del escritorio.
    mask: Region {
        x: dock.aLaDerecha && dock.hover < 0 ? 264 - 76 : 0; y: 0
        width: dock.hover >= 0 ? 264 : 76
        height: dock.height
    }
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
    // Iconos reales del tema Selene aprobado por Angel
    // accion: senal interna; cmd: comando real. Instalar solo en live:
    // en el sistema instalado la entrada desaparece (no boton muerto).
    property var apps: {
        var lista = [
            { icono: "", logo: true, etiqueta: "Menú de aplicaciones", accion: "menu" },
            { icono: "firefox", etiqueta: "Firefox", cmd: "firefox" },
            { icono: "thunar", etiqueta: "Archivos", cmd: "thunar" },
            { icono: "kitty", etiqueta: "Terminal", cmd: "kitty" },
            { icono: "steam", etiqueta: "Steam", cmd: "steam" },
            { icono: "org.kde.discover", etiqueta: "Tienda Selene", accion: "tienda" },
            { icono: "selene-guia", etiqueta: "Guía de comandos", cmd: "xdg-open ~/.config/selene/guia-comandos.html" },
            { icono: "gparted", etiqueta: "Discos (formatear)", cmd: "pkexec gparted" },
            { icono: "systemsettings", etiqueta: "Ajustes", accion: "ajustes" }
        ]
        if (dock.esLive)
            lista.splice(1, 0, { icono: "selene-bienvenida", etiqueta: "Instalar Selene OS", cmd: "selene-instalador" })
        return lista
    }

    Rectangle {
        anchors.left: dock.aLaDerecha ? undefined : parent.left
        anchors.right: dock.aLaDerecha ? parent.right : undefined
        anchors.verticalCenter: parent.verticalCenter
        width: 62
        height: columna.implicitHeight + 24
        radius: 20
        color: Theme.panel
        border.color: Theme.borde
        border.width: 1
        Cristal {}

        Column {
            id: columna
            anchors.centerIn: parent
            spacing: 10

            Repeater {
                model: dock.apps
                Item {
                    required property var modelData
                    required property int index
                    width: 44; height: 44

                    readonly property real escala: !Preferencias.dockMagnificacion ? 1.0
                        : dock.hover === index ? 1.5
                        : Math.abs(dock.hover - index) === 1 ? 1.22 : 1.0

                    Rectangle {
                        anchors.centerIn: parent
                        width: 42; height: 42; radius: 13
                        scale: parent.escala
                        Behavior on scale { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
                        color: dock.hover === index ? Theme.acento2 : Theme.panelSolido
                        border.color: dock.hover === index ? Theme.acento1 : Theme.borde
                        border.width: 1
                        Image {
                            id: iconoDock
                            anchors.centerIn: parent
                            width: 34; height: 34
                            source: modelData.logo ? Qt.resolvedUrl("logo-selene-os.png")
                                : "file:///usr/share/icons/Selene/scalable/apps/" + modelData.icono + ".svg"
                            sourceClipRect: modelData.logo ? Qt.rect(90, 95, 330, 220) : Qt.rect(0, 0, 0, 0)
                            fillMode: Image.PreserveAspectFit
                            smooth: true
                        }
                        // Respaldo visible si el icono no carga: inicial
                        Text {
                            anchors.centerIn: parent
                            visible: iconoDock.status !== Image.Ready
                            text: modelData.etiqueta.charAt(0)
                            color: Theme.texto
                            font { family: Theme.fuente; pixelSize: 18; bold: true }
                        }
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
                            text: modelData.etiqueta
                            color: Theme.texto
                            font.family: Theme.fuente; font.pixelSize: 12
                        }
                    }
                    MouseArea {
                        anchors.fill: parent
                        hoverEnabled: true
                        onEntered: dock.hover = index
                        onExited: if (dock.hover === index) dock.hover = -1
                        onClicked: {
                            if (modelData.accion === "menu") dock.menuClicked()
                            else if (modelData.accion === "tienda") dock.tiendaClicked()
                            else if (modelData.accion === "ajustes") dock.ajustesClicked()
                            else proc.exec(["bash", "-c", modelData.cmd])
                        }
                    }
                }
            }
        }
    }
}
