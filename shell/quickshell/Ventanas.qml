pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Hyprland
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
//
// 1 ene 2027 (video de Angel): la barra de titulo tardaba segundos
// en irse al cerrar, igual al abrir/maximizar. El sondeo solo no
// basta y refrescar() descartaba la peticion si el lector ya
// corria. Ahora los eventos de Hyprland (rawEvent, socket2)
// disparan el refresco al instante, agrupado a 30 ms; si el
// lector esta ocupado queda pendiente y se repite al terminar.
// Cerrar quita la ventana de la lista al instante (optimista) y
// un sondeo en vuelo con la lista vieja no la resucita. El sondeo
// de 500 ms queda de red de seguridad (el arrastre no emite
// evento de posicion en Hyprland). Sin mas CPU: en reposo no
// hay eventos y el sondeo es el mismo de antes.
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
    // Refresco pedido mientras el lector corria: no se pierde.
    property bool pendiente: false
    // Direcciones cerradas hace nada (clave sin 0x): un sondeo en
    // vuelo con la lista vieja no resucita su barra de titulo.
    property var cerradasRecientes: ({})

    function refrescar() {
        if (lector.running) { pendiente = true; return }
        lector.running = true
    }
    // Agrupa rafagas de eventos (abrir dispara varios) en un solo
    // hyprctl casi inmediato.
    function refrescarPronto() { agrupador.restart() }
    function claveDireccion(dir) {
        return String(dir || "").toLowerCase().replace(/^0x/, "")
    }
    function olvidarCerrada(dir) {
        var clave = claveDireccion(dir)
        if (!clave) return
        var ahora = Date.now()
        var mapa = {}
        for (var k in cerradasRecientes)
            if (ahora - cerradasRecientes[k] < 3000) mapa[k] = cerradasRecientes[k]
        mapa[clave] = ahora
        cerradasRecientes = mapa
        clientes = clientes.filter(function (c) {
            return claveDireccion(c.address) !== clave })
        geometrias = geometrias.filter(function (g) {
            return claveDireccion(g.address) !== clave })
        if (activa && claveDireccion(activa.address) === clave) activa = null
        minimizadas = clientes.filter(function (c) {
            return c._minimizada }).length
    }

    property Timer agrupador: Timer {
        interval: 30; repeat: false
        onTriggered: ventanas.refrescar()
    }
    // Geometria final tras la animacion de abrir/maximizar.
    property Timer diferido: Timer {
        interval: 280; repeat: false
        onTriggered: ventanas.refrescar()
    }
    property Connections eventos: Connections {
        target: Hyprland
        function onRawEvent(event) {
            var nombre = event.name
            if (nombre === "closewindow")
                ventanas.olvidarCerrada(event.data)
            var relevantes = ["openwindow", "closewindow", "movewindow",
                "movewindowv2", "fullscreen", "changefloatingmode",
                "activewindow", "activewindowv2", "workspace",
                "workspacev2", "focusedmon", "windowtitle",
                "windowtitlev2", "pin", "minimize", "activespecial"]
            if (relevantes.indexOf(nombre) < 0) return
            ventanas.refrescarPronto()
            if (nombre === "openwindow" || nombre === "fullscreen"
                    || nombre === "changefloatingmode")
                ventanas.diferido.restart()
        }
    }

    property Process lector: Process {
        command: ["hyprctl", "clients", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                var lista = []
                try { lista = JSON.parse(text) } catch (e) { lista = [] }
                var ahora = Date.now()
                lista = lista.filter(function (c) {
                    var t = ventanas.cerradasRecientes[
                        ventanas.claveDireccion(c.address)]
                    return !(t && ahora - t < 3000)
                })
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
                if (ventanas.pendiente) {
                    ventanas.pendiente = false
                    ventanas.refrescarPronto()
                }
            }
        }
    }
    property Timer temporizador: Timer {
        interval: 500; running: true; repeat: true; triggeredOnStart: true
        onTriggered: ventanas.refrescar()
    }
}
