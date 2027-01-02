import QtQuick
import Quickshell
import Quickshell.Io

// Shell Selene v3.5-visual: todas las pantallas instanciadas y alcanzables
// con raton (logo de la barra/dock, iconos de la barra, clic derecho
// en el escritorio) y por IPC (qs ipc call selene <funcion>).
ShellRoot {
    // v3.26: reaplicar el fondo al arrancar la shell. Si el autostart
    // de Hyprland fallo (packs sin +x) o la shell se reinicio tras una
    // actualizacion visual, el fondo vuelve solo, sin cerrar sesion.
    Component.onCompleted: Quickshell.execDetached(
        ["bash", "-c", "bash ~/.config/hypr/selene-fondo.sh aplicar"])
    // Primero: capa Bottom, bajo todo lo demas (nunca tapa instalador)
    Escritorio {
        onMenuClicked: lanzador.toggle()
        onAjustesClicked: ajustes.toggle()
    }
    Bar {
        onMenuClicked: lanzador.toggle()
        onCalendarioClicked: calendario.toggle()
        onControlesSeccion: function(sec) { controles.abrirSeccion(sec) }
        onActualizacionesClicked: actualizaciones.toggle()
        onCortafuegosClicked: cortafuegos.toggle()
        onDashboardClicked: dash.toggle()
        onSesionClicked: sesion.toggle()
        onNotificacionesClicked: notificaciones.toggle()
        onProcesosClicked: procesos.toggle()
        onAjustesSeccion: function(s) { ajustes.abrirSeccion(s) }
    }
    Dock {
        onMenuClicked: lanzador.toggle()
        onTiendaClicked: tienda.toggle()
        onAjustesClicked: ajustes.toggle()
        onAjustesDockClicked: ajustes.abrirSeccion("dock")
    }
    Hexagonos {}
    BotonesVentana {}
    Visualizador {}
    Reproductor {}
    Notificaciones { id: notificaciones }
    Procesos { id: procesos }
    SelectorTemas { id: selectorTemas }
    Lanzador {
        id: lanzador
        onTiendaClicked: tienda.toggle()
        onAjustesClicked: ajustes.toggle()
        onBienvenidaClicked: bienvenida.toggle()
        onSesionClicked: sesion.toggle()
    }
    Dashboard {
        id: dash
        onBienvenidaClicked: bienvenida.toggle()
        onWidgetsClicked: widgets.toggle()
        onControlesClicked: controles.toggle()
    }
    Calendario { id: calendario }
    Controles { id: controles }
    Widgets { id: widgets }
    Bienvenida { id: bienvenida }
    Tienda { id: tienda }
    Actualizaciones { id: actualizaciones }
    Cortafuegos { id: cortafuegos }
    Sesion { id: sesion }
    Ajustes {
        id: ajustes
        onActualizacionesClicked: actualizaciones.toggle()
        onCortafuegosClicked: cortafuegos.toggle()
        onDashboardClicked: dash.toggle()
    }
    IpcHandler {
        target: "selene"
        function lanzador(): void { lanzador.toggle() }
        function menu(): void { lanzador.toggle() }
        function dashboard(): void { dash.toggle() }
        function calendario(): void { calendario.toggle() }
        function controles(): void { controles.toggle() }
        function widgets(): void { widgets.toggle() }
        function bienvenida(): void { bienvenida.toggle() }
        function tienda(): void { tienda.toggle() }
        function actualizaciones(): void { actualizaciones.toggle() }
        function cortafuegos(): void { cortafuegos.toggle() }
        function sesion(): void { sesion.toggle() }
        function notificaciones(): void { notificaciones.toggle() }
        function aviso(): void { notificaciones.lanzarAviso() }
        function procesos(): void { procesos.toggle() }
        function ajustes(): void { ajustes.toggle() }
        function temas(): void { selectorTemas.toggle() }
    }
}
