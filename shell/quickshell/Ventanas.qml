pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Ventanas abiertas de Selene, fuente unica (v3.29, rendimiento:
// Angel reporto RAM 30%, CPU 70%, temperatura 75-80 C en la Samsung).
// Antes el dock sondeaba `hyprctl clients` cada 600 ms y los botones
// de ventana lanzaban bash + 2 hyprctl cada 300 ms: unas 12
// ejecuciones por segundo solo para saber que ventanas hay. Ahora
// hay UN solo sondeo compartido (1 hyprctl cada 500 ms) y la lista
// solo se reasigna si cambio algo visible (direccion, clase, titulo,
// escritorio, foco, geometria): sin cambios no se recrean los
// delegados del dock ni se repinta nada.
QtObject {
    id: ventanas

    property var clientes: []
    // Geometria por ventana en cada sondeo (botones fijos por
    // ventana); no entra en la firma, arrastrar no recrea dock.
    property var geometrias: []
    // Ultimo escritorio activo conocido: si el foco pasa a un
    // panel propio, los botones no saltan a otro escritorio.
    property int escritorioActivo: -1
    property var activa: null
    property int minimizadas: 0
    property string firma: ""

    function refrescar() {
        if (!lector.running) lector.running = true
    }

    property Process lector: Process {
        command: ["hyprctl", "clients", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                var lista = []
                try { lista = JSON.parse(text) } catch (e) { lista = [] }
                var partes = []
                var geos = []
                var act = null
                var min = 0
                for (var i = 0; i < lista.length; i++) {
                    var c = lista[i]
                    c._clase = c.class || c.initialClass || ""
                    c._titulo = c.title || c.initialTitle || c._clase
                    c._minimizada = !!(c.workspace
                        && c.workspace.name === "special:minimizadas")
                    c._activa = c.focusHistoryID === 0
                    if (c._minimizada) min++
                    if (c._activa && !c._minimizada) act = c
                    geos.push({ address: c.address,
                        x: c.at ? c.at[0] : 0, y: c.at ? c.at[1] : 0,
                        w: c.size ? c.size[0] : 0, h: c.size ? c.size[1] : 0,
                        ws: c.workspace ? c.workspace.id : -1,
                        focus: c.focusHistoryID,
                        minimizada: c._minimizada,
                        mapped: c.mapped !== false, hidden: c.hidden === true,
                        fullscreen: c.fullscreen || 0 })
                    partes.push([c.address, c._clase, c._titulo,
                        c.workspace ? c.workspace.name : "",
                        c.focusHistoryID, c.fullscreen,
                        c.mapped, c.hidden].join("|"))
                }
                var nueva = partes.join(";")
                // La geometria no entra en la firma: arrastrar una
                // ventana no recrea los delegados del dock, pero los
                // botones siguen a la ventana activa en cada sondeo.
                ventanas.activa = act
                ventanas.geometrias = geos
                if (act && act.workspace) ventanas.escritorioActivo = act.workspace.id
                ventanas.minimizadas = min
                if (nueva !== ventanas.firma) {
                    ventanas.firma = nueva
                    ventanas.clientes = lista
                }
            }
        }
    }
    property Timer temporizador: Timer {
        interval: 500; running: true; repeat: true; triggeredOnStart: true
        onTriggered: ventanas.refrescar()
    }
}
