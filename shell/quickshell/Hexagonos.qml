import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Io

// Medidor predeterminado de Selene OS: Victor Conky "ArchLarge"
// (Vict0rBit), diseño exacto adaptado a Selene: mismo panal blanco,
// mismas posiciones, colores y fuentes (Zekton/Chinacat); el emblema
// Arch se reemplaza por el logo PNG de Selene (logo-selene-os.png,
// copia de assets/logo-selene-os.png) en el hexágono central.
// Visible al abrir el sistema (shell.qml lo instancia siempre) y en
// capa Bottom: nunca queda sobre el instalador ni sobre las ventanas.
// Todos los datos son reales; sin dato, se muestra "--", nunca inventado.
PanelWindow {
    WlrLayershell.layer: WlrLayer.Bottom
    id: ventana
    anchors { top: true; right: true }
    margins { top: 56; right: 0 }
    implicitWidth: 280
    implicitHeight: 540
    color: "transparent"
    exclusiveZone: 0

    FontLoader { id: zekton; source: Qt.resolvedUrl("fonts/zektonbo.ttf") }
    FontLoader { id: chinacat; source: Qt.resolvedUrl("fonts/chinacat.ttf") }

    property string usuario: "--"
    property string encendido: "--"
    property string fecha: ""
    property string hora: "--:--"
    property string cpu: "--"
    property string ram: "--"
    property string swap: "--"
    property string temp: "--"
    property string homeUsado: "--"
    property string rootUsado: "--"
    property string discoA: "--"
    property string discoB: "--"
    property string kernel: "--"
    property string maquina: "--"

    // v3.29 rendimiento: antes un bash con ~20 procesos (whoami,
    // date x2, df x2, uname x2, awk...) cada 2 s. Ahora lo estatico
    // (usuario, kernel, maquina) se lee UNA vez y lo dinamico cada
    // 5 s sobre /proc. v3.33: CPU se mide en el propio script con
    // dos lecturas de /proc/stat (como la version que si media);
    // el calculo contra lectura anterior en QML dejaba CPU en --.
    Process {
        id: lectorEstatico
        running: true
        command: ["bash", "-c",
            "echo \"USER|$(whoami)\"; echo \"KERNEL|$(uname -r)\"; " +
            "echo \"MACHINE|$(uname -m)\""]
        stdout: StdioCollector {
            onStreamFinished: {
                var l = text.trim().split("\n")
                for (var i = 0; i < l.length; i++) {
                    var q = l[i].split("|")
                    if (q[0] === "USER") ventana.usuario = q[1] || "--"
                    else if (q[0] === "KERNEL") ventana.kernel = q[1] || "--"
                    else if (q[0] === "MACHINE") ventana.maquina = q[1] || "--"
                }
            }
        }
    }
    function procesarMedidor(texto) {
        var l = texto.trim().split("\n")
        for (var i = 0; i < l.length; i++) {
            var q = l[i].split("|")
            if (q.length < 2 || q[1] === "") continue
            if (q[0] === "UP") ventana.encendido = q[1]
            else if (q[0] === "DATE") ventana.fecha = q[1]
            else if (q[0] === "TIME") ventana.hora = q[1]
            else if (q[0] === "CPU") ventana.cpu = q[1]
            else if (q[0] === "RAM") ventana.ram = q[1]
            else if (q[0] === "SWAP") ventana.swap = q[1]
            else if (q[0] === "TEMP") ventana.temp = q[1]
            else if (q[0] === "HOME") ventana.homeUsado = q[1]
            else if (q[0] === "ROOT") ventana.rootUsado = q[1]
            else if (q[0] === "DISK_sda") ventana.discoA = q[1]
            else if (q[0] === "DISK_sdb") ventana.discoB = q[1]
        }
    }
    property int lectorEdad: 0
    Process {
        id: lector
        // CPU/RAM/SWAP van PRIMERO y se parsean al llegar (ver
        // waitForEnd abajo): si df o temp se cuelgan en una
        // maquina, el medidor igual muestra datos reales.
        command: ["bash", "-c",
            "read _ u1 n1 s1 i1 w1 _ < /proc/stat; sleep 0.25; read _ u2 n2 s2 i2 w2 _ < /proc/stat; " +
            "awk -v du=$((u2+n2+s2-u1-n1-s1)) -v dt=$((u2+n2+s2+i2+w2-u1-n1-s1-i1-w1)) 'BEGIN{printf \"CPU|%d%%\n\", (dt>0?du*100/dt:0)}'; " +
            "awk '/MemTotal/{t=$2} /MemAvailable/{a=$2} /SwapTotal/{st=$2} /SwapFree/{sf=$2} END{printf \"RAM|%d%%\n\", (t>0?(t-a)*100/t:0); printf \"SWAP|%d%%\n\", (st>0?(st-sf)*100/st:0)}' /proc/meminfo; " +
            "awk '{d=int($1/86400); h=int(($1%86400)/3600); m=int(($1%3600)/60); if(d>0) printf \"UP|%dd %dh %dm\n\",d,h,m; else printf \"UP|%dh %dm\n\",h,m}' /proc/uptime; " +
            "date '+DATE|%B %d, %Y%nTIME|%H:%M'; " +
            "t=''; for f in /sys/class/hwmon/hwmon*/temp*_input /sys/class/thermal/thermal_zone*/temp; do [ -r \"$f\" ] && t=$(awk '{printf \"%.0f\", $1/1000}' \"$f\") && break; done; echo \"TEMP|${t:---}\"; " +
            "timeout 2 df -h /home / 2>/dev/null | awk 'NR==2{print \"HOME|\" $3} NR==3{print \"ROOT|\" $3}'; " +
            "awk '$3==\"sda\"||$3==\"sdb\"{printf \"DISK_%s|%.1fM\n\", $3, ($6+$10)*512/1048576}' /proc/diskstats"]
        stdout: StdioCollector {
            // Sin esperar al final: antes, si el bash se colgaba
            // en df/temp, CPU/RAM/Swap quedaban en "--" siempre.
            waitForEnd: false
            onDataChanged: ventana.procesarMedidor(text)
            onStreamFinished: ventana.procesarMedidor(text)
        }
    }
    // 5 s: medidor al dia sin gastar CPU (prioridad gamer)
    Timer { interval: 5000; running: true; repeat: true; triggeredOnStart: true
            onTriggered: {
                if (!lector.running) { ventana.lectorEdad = 0; lector.running = true }
                else if (++ventana.lectorEdad >= 2) { lector.running = false; ventana.lectorEdad = 0 }
            } }

    Image {
        x: 10; y: 0; width: 270; height: 504
        source: Qt.resolvedUrl("medidor-victor-selene.png")
        fillMode: Image.PreserveAspectFit
        smooth: true
    }

    // Logo de Selene como PNG en el hexágono central (recorte del
    // emblema, sin el texto del PNG original; "selene" va debajo).
    // Achicado y centrado (centro x=187) para quedar dentro de las
    // diagonales superiores del hexágono, sin tapar ninguna línea.
    Image {
        x: 163; y: 240; width: 48; height: 32
        source: Qt.resolvedUrl("logo-selene-os.png")
        sourceClipRect: Qt.rect(90, 95, 330, 220)
        fillMode: Image.PreserveAspectFit
        smooth: true
    }

    component Dato : Text {
        color: "#ffffff"
        font.family: zekton.name
        font.bold: true
    }

    // Posiciones ajustadas a las celdas del panal ArchLarge original:
    // tamaños Conky (pt) convertidos a px (x1.33) y textos centrados
    // en su hexágono; la fila inferior conserva los goto originales.
    Dato { x: 195; y: 40;  width: 80;  horizontalAlignment: Text.AlignHCenter
           text: ventana.usuario; color: "#00d9ff"; font.pixelSize: 17 }
    Dato { x: 75;  y: 44;  width: 110; horizontalAlignment: Text.AlignHCenter
           text: ventana.encendido; font.pixelSize: 16 }
    Dato { x: 75;  y: 64;  width: 110; horizontalAlignment: Text.AlignHCenter
           text: "Selene OS"; font.pixelSize: 16 }
    Text { x: 45;  y: 108; width: 170; horizontalAlignment: Text.AlignHCenter
           text: ventana.fecha; color: "#ffffff"
           font.family: chinacat.name; font.pixelSize: 16 }
    Dato { x: 230; y: 104; width: 48;  horizontalAlignment: Text.AlignHCenter
           text: ventana.temp; font.pixelSize: 15 }
    Dato { x: 230; y: 122; width: 48;  horizontalAlignment: Text.AlignHCenter
           text: "°C"; font.pixelSize: 15 }
    Dato { x: 45;  y: 130; width: 150; horizontalAlignment: Text.AlignHCenter
           text: ventana.hora; color: "#ff8400"; font.pixelSize: 40 }
    Dato { x: 195; y: 168; width: 80;  horizontalAlignment: Text.AlignHCenter
           text: "CPU"; font.pixelSize: 15 }
    Dato { x: 195; y: 188; width: 80;  horizontalAlignment: Text.AlignHCenter
           text: ventana.cpu; font.pixelSize: 15 }
    Dato { x: 55;  y: 248; width: 100; horizontalAlignment: Text.AlignHCenter
           text: "/home"; font.pixelSize: 13 }
    Dato { x: 55;  y: 268; width: 100; horizontalAlignment: Text.AlignHCenter
           text: ventana.homeUsado; font.pixelSize: 13 }
    Dato { x: 235; y: 262; width: 45;  horizontalAlignment: Text.AlignHCenter
           text: "RAM"; font.pixelSize: 15 }
    Dato { x: 235; y: 282; width: 45;  horizontalAlignment: Text.AlignHCenter
           text: ventana.ram; font.pixelSize: 15 }
    Dato { x: 22;  y: 320; text: "/dev/sda"; font.pixelSize: 13 }
    Dato { x: 102; y: 320; text: "/dev/sdb"; font.pixelSize: 13 }
    Dato { x: 28;  y: 340; text: ventana.discoA; font.pixelSize: 12 }
    Dato { x: 110; y: 340; text: ventana.discoB; font.pixelSize: 12 }
    Dato { x: 146; y: 284; width: 80;  horizontalAlignment: Text.AlignHCenter
           text: "selene"; font.pixelSize: 15 }
    // ROOT centrado en la mitad inferior del hexágono /dev/sdb
    // (centro x=142) y SWAP centrado en su celda a la derecha:
    // esa celda va de la línea x=188 a la x=270, centro x=229.
    // Ningún texto cruza las líneas del panal.
    Dato { x: 112; y: 352; width: 60;  horizontalAlignment: Text.AlignHCenter
           text: "ROOT"; font.pixelSize: 15 }
    Dato { x: 199; y: 352; width: 60;  horizontalAlignment: Text.AlignHCenter
           text: "SWAP"; font.pixelSize: 15 }
    Dato { x: 112; y: 370; width: 60;  horizontalAlignment: Text.AlignHCenter
           text: ventana.rootUsado; font.pixelSize: 12 }
    Dato { x: 199; y: 370; width: 60;  horizontalAlignment: Text.AlignHCenter
           text: ventana.swap; font.pixelSize: 12 }
    Dato { x: 50;  y: 475; text: "kernel"; font.pixelSize: 13 }
    Dato { x: 130; y: 475; text: ventana.kernel; font.pixelSize: 13 }
    Dato { x: 50;  y: 497; text: "machine"; font.pixelSize: 13 }
    Dato { x: 130; y: 497; text: ventana.maquina; font.pixelSize: 13 }
}
