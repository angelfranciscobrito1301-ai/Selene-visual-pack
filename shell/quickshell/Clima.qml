import QtQuick
import Quickshell.Io

// Clima real de wttr.in (sin clave), en espanol y con la ciudad
// que la fuente dice estar usando: si la ubicacion por IP sale
// mal, se ve en la barra y se corrige en
// ~/.config/selene/clima-ciudad.txt (vacio = ubicacion por IP).
// Sin dato valido se oculta y reintenta pronto: nunca muestra
// un dato inventado ni uno viejo como si fuera actual.
Text {
    id: clima
    property string textoClima: ""
    visible: textoClima !== ""
    text: textoClima
    color: Theme.textoSuave
    font { family: Theme.fuente; pixelSize: 13 }
    function aplicar(t) {
        var p = (t || "").trim().split("|")
        if (p.length !== 3) { textoClima = ""; return }
        var ciudad = p[0].split(",")[0].trim()
        var condicion = p[1].trim()
        var temp = p[2].trim()
        var valido = ciudad !== "" && condicion !== ""
            && condicion.toLowerCase().indexOf("unknown") < 0
            && /^[+-]?[0-9]+°C$/.test(temp)
        textoClima = valido ? condicion + " " + temp + " · " + ciudad : ""
    }
    Process {
        id: lector
        command: ["bash", "-c",
            "ciudad=$(tr -d '\\r\\n' < ~/.config/selene/clima-ciudad.txt 2>/dev/null); " +
            "loc=$(printf %s \"$ciudad\" | sed 's/ /+/g'); " +
            "curl -fsS --max-time 8 -H 'Cache-Control: no-cache' " +
            "\"https://wttr.in/${loc}?lang=es&format=%l|%C|%t&_=$(date +%s)\" 2>/dev/null"]
        stdout: StdioCollector {
            onStreamFinished: clima.aplicar(text)
        }
    }
    Timer {
        // Con dato: refresca cada 15 min. Sin dato: reintenta a
        // los 2 min en vez de quedarse fijo/oculto media hora.
        interval: clima.textoClima === "" ? 120000 : 900000
        running: true; repeat: true; triggeredOnStart: true
        onTriggered: if (!lector.running) lector.running = true
    }
}
