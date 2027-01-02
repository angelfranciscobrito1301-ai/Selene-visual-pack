pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Preferencias visuales de Selene OS (v3.16, orden Angel 31 dic 2026:
// todo lo visual personalizable, la barra superior mas que todo).
// Fuente unica: ~/.config/selene/ajustes.json, que escribe Ajustes.qml.
// FileView con watchChanges: al guardar en Ajustes, barra y dock se
// actualizan al instante, sin cerrar sesion ni polling.
QtObject {
    id: prefs

    // ---- Barra superior: que iconos se ven ----
    property bool barraLogo: true
    property bool barraEscritorios: true
    property bool barraClima: true
    property bool barraReloj: true
    property bool barraWifi: true
    property bool barraBluetooth: true
    property bool barraVolumen: true
    property bool barraBrillo: true
    property bool barraBateria: true
    property bool barraActualizaciones: true
    property bool barraCortafuegos: true
    property bool barraAjustes: true
    property bool barraSesion: true
    // Nombres y numeros junto al icono (Angel pidio solo iconos en
    // v3.13; queda a su eleccion en Ajustes).
    property bool barraEtiquetas: false
    property string barraTamano: "normal" // compacta | normal | grande
    property bool reloj24h: true
    // Modo edicion de la barra (v3.21, orden Angel 31 dic 2026):
    // posicion, transparencia y colores, como el modo de edicion
    // de barra de las distros.
    property string barraPosicion: "arriba" // arriba | abajo | izquierda | derecha | central
    property int barraOpacidad: 100 // 0 = fondo transparente, 100 = opaco
    property string barraColor: "tema" // "tema", "transparente" o "#rrggbb"
    property string barraAcento: "tema" // "tema" o "#rrggbb"
    readonly property bool barraVertical: barraPosicion === "izquierda"
                                       || barraPosicion === "derecha"

    // ---- Dock lateral ----
    property string dockPosicion: "izquierda" // izquierda | derecha
    property bool dockMagnificacion: true
    property var dockFijadas: []     // extras fijadas por el usuario
    property var dockDesfijadas: []  // fijas de fabrica quitadas
    // Ocultado inteligente (v3.35, Angel: Firefox abierto cubria el
    // dock y no se ocultaba): si una ventana tapa el dock, se
    // esconde y reaparece al tocar el borde de la pantalla.
    property bool dockOcultadoInteligente: true

    // ---- Ventanas ----
    property string ventanasModo: "flotante" // flotante | mosaico

    readonly property real escalaBarra: barraTamano === "compacta" ? 0.85
                                      : barraTamano === "grande" ? 1.25 : 1.0

    function aplicar(texto) {
        var d
        try { d = JSON.parse(texto) } catch (e) { return }
        function bool_(clave, defecto) {
            return d[clave] === undefined ? defecto : d[clave] === true
        }
        barraLogo = bool_("barraLogo", true)
        barraEscritorios = bool_("barraEscritorios", true)
        barraClima = bool_("barraClima", true)
        barraReloj = bool_("barraReloj", true)
        barraWifi = bool_("barraWifi", true)
        barraBluetooth = bool_("barraBluetooth", true)
        barraVolumen = bool_("barraVolumen", true)
        barraBrillo = bool_("barraBrillo", true)
        barraBateria = bool_("barraBateria", true)
        barraActualizaciones = bool_("barraActualizaciones", true)
        barraCortafuegos = bool_("barraCortafuegos", true)
        barraAjustes = bool_("barraAjustes", true)
        barraSesion = bool_("barraSesion", true)
        barraEtiquetas = bool_("barraEtiquetas", false)
        reloj24h = bool_("reloj24h", true)
        dockMagnificacion = bool_("dockMagnificacion", true)
        dockOcultadoInteligente = bool_("dockOcultadoInteligente", true)
        if (d.barraTamano) barraTamano = d.barraTamano
        if (["arriba", "abajo", "izquierda", "derecha", "central"]
                .indexOf(d.barraPosicion) >= 0)
            barraPosicion = d.barraPosicion
        if (typeof d.barraOpacidad === "number")
            barraOpacidad = Math.max(0, Math.min(100, Math.round(d.barraOpacidad)))
        if (d.barraColor === "tema" || d.barraColor === "transparente"
                || /^#[0-9a-fA-F]{6}$/.test(d.barraColor || ""))
            barraColor = d.barraColor
        if (d.barraAcento === "tema" || /^#[0-9a-fA-F]{6}$/.test(d.barraAcento || ""))
            barraAcento = d.barraAcento
        if (Array.isArray(d.dockFijadas)) dockFijadas = d.dockFijadas
        if (Array.isArray(d.dockDesfijadas)) dockDesfijadas = d.dockDesfijadas
        if (d.dockPosicion) dockPosicion = d.dockPosicion
        if (d.ventanasModo) ventanasModo = d.ventanasModo
    }

    property FileView archivo: FileView {
        path: Quickshell.env("HOME") + "/.config/selene/ajustes.json"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: prefs.aplicar(text())
        // Sin archivo todavia: quedan los valores por defecto.
        onLoadFailed: {}
    }
}
