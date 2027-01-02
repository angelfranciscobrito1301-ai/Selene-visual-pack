import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Io

// Pantalla de Ajustes grafica de Selene OS (tipo CachyOS): todo con
// botones y deslizadores, nada de terminal para el usuario.
// Creada 2026-12-27 por orden de Angel; llega por actualizacion
// firmada (paquete selene-ajustes), NO forma parte del pack v3.3 en
// compilacion. Integracion documentada en AJUSTES.md: shell.qml la
// instancia y conecta sus senales; barra/dock/menu/clic derecho
// abren Ajustes en vez del Dashboard.
//
// Cada control ejecuta el comando real que ya usa el resto del pack
// (cambiar-tema.sh, modo-juego.sh, nmcli, bluetoothctl, wpctl,
// brightnessctl, powerprofilesctl, upower, hyprctl). Sin botones
// muertos: lo que no existe en el equipo se oculta (brillo, bateria,
// perfil de energia) o se marca no disponible.
// Preferencias propias persistentes en ~/.config/selene/ajustes.json
// (dockMagnificacion, dockPosicion, fondo, teclado, idioma). La
// posicion/magnificacion del dock y el idioma del resto del shell se
// aplican con el parche de Dock.qml/shell que viaja en la misma
// actualizacion (ver AJUSTES.md); aqui el ajuste ya se guarda y el
// idioma cambia esta pantalla al instante.
//
// Capa Overlay como Tienda/Actualizaciones/Cortafuegos: es una
// ventana de ajustes que el usuario abre a proposito; se cierra con
// X, Esc o clic fuera. No se abre sola, asi que nunca tapa el
// instalador al entrar al live.
PanelWindow {
    id: ventana
    property bool abierto: false
    property bool maximizado: false
    property string seccion: "apariencia"

    signal actualizacionesClicked()
    signal cortafuegosClicked()
    signal dashboardClicked()

    function toggle() { abierto = !abierto; if (abierto) refrescar() }
    // SUPER+T (v3.26): abre directo el selector de temas (Apariencia);
    // si ya esta abierto ahi, lo cierra.
    function toggleTemas() {
        if (abierto && seccion === "apariencia") { abierto = false; return }
        seccion = "apariencia"; abierto = true; refrescar()
    }
    function cerrar() { abierto = false }
    function abrirSeccion(s) { seccion = s; abierto = true; refrescar() }
    function refrescar() { if (!lector.running) lector.running = true }

    // ---- Idioma ES/PT/EN (preferencia guardada o locale) ----
    property string idiomaPref: ""
    readonly property string idioma: {
        if (idiomaPref !== "") return idiomaPref
        var loc = Qt.locale().name.toLowerCase()
        if (loc.startsWith("pt")) return "pt"
        if (loc.startsWith("en")) return "en"
        return "es"
    }
    readonly property var textos: ({
        es: { titulo: "Ajustes", apariencia: "Apariencia", dock: "Barra y dock",
              red: "Red", sonido: "Sonido", pantalla: "Pantalla",
              energia: "Energía", teclado: "Teclado e idioma",
              juego: "Modo Juego", sistema: "Sistema", acerca: "Acerca de",
              fondos: "Fondos de pantalla", mouse: "Mouse y puntero",
              iconos: "Temas de iconos",
              notaFondos: "Toca un fondo para aplicarlo al instante. El animado usa video si el equipo lo soporta; si no, queda el estatico.",
              sensibilidad: "Sensibilidad del mouse",
              aceleracion: "Aceleracion del mouse",
              sinAceleracion: "Sin aceleracion (juegos)",
              conAceleracion: "Con aceleracion (oficina)",
              scrollNatural: "Desplazamiento natural del mouse",
              zurdo: "Mouse para zurdos (botones invertidos)",
              punteroTema: "Tema del puntero",
              punteroTamano: "Tamano del puntero",
              notaPuntero: "El puntero cambia al instante en el escritorio; algunas aplicaciones lo adoptan al volver a entrar.",
              temaIconos: "Tema de iconos",
              notaIconos: "Se aplica a las aplicaciones GTK; las que ya estan abiertas lo adoptan al reabrirlas. Los temas nuevos que instales aparecen aqui solos.",
              tema: "Tema", selectorTemas: "Selector de temas", aplicado: "Aplicado", notaTemas: "Pasa el mouse para verlo en grande y toca una miniatura para aplicar colores y fondo al instante, sin cerrar sesion.", fondo: "Fondo de pantalla", rotarFondo: "Rotar fondo", fondoAnimado: "Fondo animado (video)",
              cristal: "Cristal (desenfoque de paneles)",
              dockPosicion: "Posición del dock (siempre lateral)",
              izquierda: "Izquierda", derecha: "Derecha",
              magnificacion: "Magnificación al pasar el mouse",
              dockOcultado: "Ocultado inteligente (se esconde si una ventana lo tapa)",
              notaDock: "Barra y dock se aplican al instante. Ventanas, cristal y esquinas al recargar; las ventanas ya abiertas conservan su modo.",
              barraSuperior: "Barra: iconos visibles",
              modoEdicionBarra: "Modo edición de la barra",
              barraPosicion: "Posición de la barra",
              arriba: "Arriba", abajo: "Abajo", central: "Central flotante",
              barraTransparencia: "Transparencia de la barra",
              barraColorFondo: "Color de fondo de la barra",
              barraColorAcento: "Color de acento de la barra",
              colorTema: "Tema", colorTransparente: "Transparente", colorRosa: "Rosa", colorVioleta: "Violeta",
              colorAzul: "Azul", colorVerde: "Verde", colorNegro: "Negro",
              colorBlanco: "Blanco", colorDorado: "Dorado",
              notaBarra: "Se aplica al instante. Izquierda/derecha: barra vertical lateral. Central: flotante centrada arriba. Transparencia al 100%: fondo invisible, quedan los iconos.",
              barraEtiquetas: "Nombres y números junto al icono",
              barraTamano: "Tamaño de la barra",
              compacta: "Compacta", normal: "Normal", grande: "Grande",
              reloj24: "Reloj de 24 horas",
              ventanas: "Ventanas",
              flotantes: "Flotantes (arrastrables)", mosaico: "Mosaico (fijas)",
              notaVentanas: "Flotantes: arrastra desde la barra o el borde de la ventana, o con ALT + arrastrar desde cualquier punto. ALT + botón derecho redimensiona.",
              redondez: "Esquinas redondeadas",
              iconoLogo: "Logo / menú", iconoEscritorios: "Escritorios",
              iconoClima: "Clima", iconoReloj: "Reloj",
              iconoSesion: "Sesión",
              wifi: "Wi-Fi", buscando: "Buscando redes…", claveWifi: "Contraseña de ", escribeClave: "Escribe la contraseña", conectar: "Conectar", conectando: "Conectando…", conectadoA: "Conectado a ", errorWifi: "No se pudo conectar. Revisa la contraseña.",
              bluetooth: "Bluetooth",
              sinBt: "Sin dispositivos todavia. Toca Buscar dispositivos y pon el tuyo en modo emparejamiento.",
              buscarBt: "Buscar dispositivos", buscandoBt: "Buscando dispositivos… pon el tuyo en modo emparejamiento.",
              btToca: "Toca un dispositivo para emparejarlo y conectarlo.",
              btNoEncontrado: "No se encontro ningun dispositivo. Ponlo en modo emparejamiento y busca de nuevo.",
              btConectado: "Conectado · tocar desconecta", btEmparejado: "Emparejado · tocar conecta",
              btNuevo: "Tocar empareja y conecta", btDesconectadoDe: "Desconectado de ",
              btEmparejando: "Emparejando y conectando ", btDesconectando: "Desconectando ",
              btError: "No se pudo conectar. Acerca el dispositivo, ponlo en modo emparejamiento y toca de nuevo.",
              volumen: "Volumen", salida: "Salida de sonido",
              driversAudio: "Drivers de audio", probarSonido: "Probar sonido",
              repararAudio: "Reparar audio (reiniciar PipeWire)",
              instalarDrivers: "Instalar drivers faltantes",
              instalandoDrivers: "Instalando drivers… acepta la contraseña si la pide.",
              driversOk: "Drivers instalados. Reinicia la PC para que el firmware nuevo cargue.",
              driversError: "No se pudieron instalar. Revisa la conexión a internet y toca de nuevo.",
              notaAudio: "PipeWire, WirePlumber y ALSA vienen en Selene. Si no se escucha, prueba el sonido, elige la salida correcta y repara el audio.",
              audioActivo: "activo", audioInactivo: "no activo", falta: "falta",
              brillo: "Brillo", escala: "Escala de pantalla",
              resolucionAuto: "Resolución automática (recomendada)",
              bateria: "Batería", perfil: "Perfil de energía",
              ahorro: "Ahorro", equilibrado: "Equilibrado",
              rendimiento: "Rendimiento",
              distribucion: "Distribución del teclado",
              distribucionActual: "Activa ahora: ",
              notaTeclado: "Alt+Shift también cambia entre español, portugués e inglés.",
              idiomaInterfaz: "Idioma de la interfaz",
              notaIdioma: "Cambia esta pantalla al instante; el resto del sistema lo adopta al volver a entrar.",
              modoJuego: "Modo Juego",
              modoJuegoDesc: "Apaga desenfoque, sombras y animaciones: ningún efecto te quita FPS. También con SUPER+G.",
              actualizaciones: "Actualizaciones",
              actualizacionesDesc: "Revisar e instalar actualizaciones del sistema.",
              cortafuegos: "Cortafuegos",
              cortafuegosDesc: "Estado del cortafuegos y puertos abiertos.",
              dashboard: "Panel Selene",
              dashboardDesc: "Fecha, tema, widgets y sesión.",
              kernel: "Kernel", ram: "Memoria RAM", procesador: "Procesador",
              ramLibre: "disponible", noDisponible: "No disponible en este equipo" },
        pt: { titulo: "Ajustes", apariencia: "Aparência", dock: "Barra e dock",
              red: "Rede", sonido: "Som", pantalla: "Tela",
              energia: "Energia", teclado: "Teclado e idioma",
              juego: "Modo Jogo", sistema: "Sistema", acerca: "Sobre",
              fondos: "Papeis de parede", mouse: "Mouse e ponteiro",
              iconos: "Temas de icones",
              notaFondos: "Toque em um fundo para aplicar na hora. O animado usa video se o equipamento suportar; se nao, fica o estatico.",
              sensibilidad: "Sensibilidade do mouse",
              aceleracion: "Aceleracao do mouse",
              sinAceleracion: "Sem aceleracao (jogos)",
              conAceleracion: "Com aceleracao (escritorio)",
              scrollNatural: "Rolagem natural do mouse",
              zurdo: "Mouse para canhotos (botoes invertidos)",
              punteroTema: "Tema do ponteiro",
              punteroTamano: "Tamanho do ponteiro",
              notaPuntero: "O ponteiro muda na hora na area de trabalho; alguns aplicativos adotam ao entrar de novo.",
              temaIconos: "Tema de icones",
              notaIconos: "Aplica aos aplicativos GTK; os ja abertos adotam ao reabrir. Temas novos instalados aparecem aqui sozinhos.",
              tema: "Tema", selectorTemas: "Seletor de temas", aplicado: "Aplicado", notaTemas: "Passe o mouse para ver grande e toque em uma miniatura para aplicar cores e fundo na hora, sem fechar sessao.", fondo: "Papel de parede", rotarFondo: "Trocar fundo", fondoAnimado: "Fundo animado (video)",
              cristal: "Cristal (desfoque dos painéis)",
              dockPosicion: "Posição do dock (sempre lateral)",
              izquierda: "Esquerda", derecha: "Direita",
              magnificacion: "Ampliação ao passar o mouse",
              dockOcultado: "Ocultação inteligente (esconde se uma janela o cobre)",
              notaDock: "Barra e dock aplicam na hora. Janelas, cristal e cantos ao recarregar; janelas já abertas mantêm o modo.",
              barraSuperior: "Barra: ícones visíveis",
              modoEdicionBarra: "Modo de edição da barra",
              barraPosicion: "Posição da barra",
              arriba: "Acima", abajo: "Abaixo", central: "Central flutuante",
              barraTransparencia: "Transparência da barra",
              barraColorFondo: "Cor de fundo da barra",
              barraColorAcento: "Cor de destaque da barra",
              colorTema: "Tema", colorTransparente: "Transparente", colorRosa: "Rosa", colorVioleta: "Violeta",
              colorAzul: "Azul", colorVerde: "Verde", colorNegro: "Preto",
              colorBlanco: "Branco", colorDorado: "Dourado",
              notaBarra: "Aplica na hora. Esquerda/direita: barra vertical lateral. Central: flutuante centralizada acima. Transparência em 100%: fundo invisível, ficam os ícones.",
              barraEtiquetas: "Nomes e números junto ao ícone",
              barraTamano: "Tamanho da barra",
              compacta: "Compacta", normal: "Normal", grande: "Grande",
              reloj24: "Relógio de 24 horas",
              ventanas: "Janelas",
              flotantes: "Flutuantes (arrastáveis)", mosaico: "Mosaico (fixas)",
              notaVentanas: "Flutuantes: arraste pela barra ou borda da janela, ou com ALT + arrastar de qualquer ponto. ALT + botão direito redimensiona.",
              redondez: "Cantos arredondados",
              iconoLogo: "Logo / menu", iconoEscritorios: "Áreas de trabalho",
              iconoClima: "Clima", iconoReloj: "Relógio",
              iconoSesion: "Sessão",
              wifi: "Wi-Fi", buscando: "Procurando redes…", claveWifi: "Senha de ", escribeClave: "Escreva a senha", conectar: "Conectar", conectando: "Conectando…", conectadoA: "Conectado a ", errorWifi: "Não foi possível conectar. Confira a senha.",
              bluetooth: "Bluetooth",
              sinBt: "Sem dispositivos ainda. Toque em Buscar dispositivos e ponha o seu em modo de pareamento.",
              buscarBt: "Buscar dispositivos", buscandoBt: "Buscando dispositivos… ponha o seu em modo de pareamento.",
              btToca: "Toque em um dispositivo para parear e conectar.",
              btNoEncontrado: "Nenhum dispositivo encontrado. Ponha em modo de pareamento e busque de novo.",
              btConectado: "Conectado · tocar desconecta", btEmparejado: "Pareado · tocar conecta",
              btNuevo: "Tocar pareia e conecta", btDesconectadoDe: "Desconectado de ",
              btEmparejando: "Pareando e conectando ", btDesconectando: "Desconectando ",
              btError: "Nao foi possivel conectar. Aproxime o dispositivo, ponha em modo de pareamento e toque de novo.",
              volumen: "Volume", salida: "Saída de som",
              driversAudio: "Drivers de áudio", probarSonido: "Testar som",
              repararAudio: "Reparar áudio (reiniciar PipeWire)",
              instalarDrivers: "Instalar drivers faltantes",
              instalandoDrivers: "Instalando drivers… aceite a senha se pedir.",
              driversOk: "Drivers instalados. Reinicie o PC para o firmware novo carregar.",
              driversError: "Não foi possível instalar. Confira a internet e toque de novo.",
              notaAudio: "PipeWire, WirePlumber e ALSA vêm no Selene. Se não ouvir, teste o som, escolha a saída certa e repare o áudio.",
              audioActivo: "ativo", audioInactivo: "não ativo", falta: "falta",
              brillo: "Brilho", escala: "Escala da tela",
              resolucionAuto: "Resolução automática (recomendada)",
              bateria: "Bateria", perfil: "Perfil de energia",
              ahorro: "Economia", equilibrado: "Equilibrado",
              rendimiento: "Desempenho",
              distribucion: "Layout do teclado",
              distribucionActual: "Ativo agora: ",
              notaTeclado: "Alt+Shift também alterna entre espanhol, português e inglês.",
              idiomaInterfaz: "Idioma da interface",
              notaIdioma: "Muda esta tela na hora; o resto do sistema adota ao entrar de novo.",
              modoJuego: "Modo Jogo",
              modoJuegoDesc: "Desliga desfoque, sombras e animações: nenhum efeito tira seus FPS. Também com SUPER+G.",
              actualizaciones: "Atualizações",
              actualizacionesDesc: "Verificar e instalar atualizações do sistema.",
              cortafuegos: "Firewall",
              cortafuegosDesc: "Estado do firewall e portas abertas.",
              dashboard: "Painel Selene",
              dashboardDesc: "Data, tema, widgets e sessão.",
              kernel: "Kernel", ram: "Memória RAM", procesador: "Processador",
              ramLibre: "disponível", noDisponible: "Não disponível neste equipamento" },
        en: { titulo: "Settings", apariencia: "Appearance", dock: "Bar and dock",
              red: "Network", sonido: "Sound", pantalla: "Display",
              energia: "Power", teclado: "Keyboard and language",
              juego: "Game Mode", sistema: "System", acerca: "About",
              fondos: "Wallpapers", mouse: "Mouse and pointer",
              iconos: "Icon themes",
              notaFondos: "Tap a wallpaper to apply it instantly. The animated one uses video if the device supports it; otherwise the static one stays.",
              sensibilidad: "Mouse sensitivity",
              aceleracion: "Mouse acceleration",
              sinAceleracion: "No acceleration (games)",
              conAceleracion: "With acceleration (office)",
              scrollNatural: "Natural mouse scrolling",
              zurdo: "Left-handed mouse (swapped buttons)",
              punteroTema: "Pointer theme",
              punteroTamano: "Pointer size",
              notaPuntero: "The pointer changes instantly on the desktop; some apps adopt it at next login.",
              temaIconos: "Icon theme",
              notaIconos: "Applies to GTK apps; already open ones adopt it when reopened. New themes you install appear here automatically.",
              tema: "Theme", selectorTemas: "Theme selector", aplicado: "Applied", notaTemas: "Hover to preview it large and tap a thumbnail to apply colors and wallpaper instantly, without logging out.", fondo: "Wallpaper", rotarFondo: "Rotate wallpaper", fondoAnimado: "Animated wallpaper (video)",
              cristal: "Crystal (panel blur)",
              dockPosicion: "Dock position (always on the side)",
              izquierda: "Left", derecha: "Right",
              magnificacion: "Magnify on hover",
              dockOcultado: "Smart hide (hides when a window covers it)",
              notaDock: "Bar and dock apply instantly. Windows, crystal and corners on reload; already open windows keep their mode.",
              barraSuperior: "Bar: visible icons",
              modoEdicionBarra: "Bar edit mode",
              barraPosicion: "Bar position",
              arriba: "Top", abajo: "Bottom", central: "Floating center",
              barraTransparencia: "Bar transparency",
              barraColorFondo: "Bar background color",
              barraColorAcento: "Bar accent color",
              colorTema: "Theme", colorTransparente: "Transparent", colorRosa: "Pink", colorVioleta: "Violet",
              colorAzul: "Blue", colorVerde: "Green", colorNegro: "Black",
              colorBlanco: "White", colorDorado: "Gold",
              notaBarra: "Applies instantly. Left/right: vertical side bar. Center: floating centered at the top. Transparency at 100%: invisible background, icons remain.",
              barraEtiquetas: "Names and numbers next to the icon",
              barraTamano: "Bar size",
              compacta: "Compact", normal: "Normal", grande: "Large",
              reloj24: "24-hour clock",
              ventanas: "Windows",
              flotantes: "Floating (draggable)", mosaico: "Tiling (fixed)",
              notaVentanas: "Floating: drag from the window bar or edge, or ALT + drag from anywhere. ALT + right button resizes.",
              redondez: "Rounded corners",
              iconoLogo: "Logo / menu", iconoEscritorios: "Workspaces",
              iconoClima: "Weather", iconoReloj: "Clock",
              iconoSesion: "Session",
              wifi: "Wi-Fi", buscando: "Searching for networks…", claveWifi: "Password for ", escribeClave: "Type the password", conectar: "Connect", conectando: "Connecting…", conectadoA: "Connected to ", errorWifi: "Could not connect. Check the password.",
              bluetooth: "Bluetooth",
              sinBt: "No devices yet. Tap Search devices and put yours in pairing mode.",
              buscarBt: "Search devices", buscandoBt: "Searching for devices… put yours in pairing mode.",
              btToca: "Tap a device to pair and connect it.",
              btNoEncontrado: "No device found. Put it in pairing mode and search again.",
              btConectado: "Connected · tap disconnects", btEmparejado: "Paired · tap connects",
              btNuevo: "Tap pairs and connects", btDesconectadoDe: "Disconnected from ",
              btEmparejando: "Pairing and connecting ", btDesconectando: "Disconnecting ",
              btError: "Could not connect. Bring the device closer, put it in pairing mode and tap again.",
              volumen: "Volume", salida: "Sound output",
              driversAudio: "Audio drivers", probarSonido: "Test sound",
              repararAudio: "Repair audio (restart PipeWire)",
              instalarDrivers: "Install missing drivers",
              instalandoDrivers: "Installing drivers… accept the password prompt if asked.",
              driversOk: "Drivers installed. Restart the PC so the new firmware loads.",
              driversError: "Could not install. Check your internet connection and tap again.",
              notaAudio: "PipeWire, WirePlumber and ALSA ship with Selene. If you hear nothing, test the sound, pick the right output and repair audio.",
              audioActivo: "active", audioInactivo: "not active", falta: "missing",
              brillo: "Brightness", escala: "Display scale",
              resolucionAuto: "Automatic resolution (recommended)",
              bateria: "Battery", perfil: "Power profile",
              ahorro: "Power saver", equilibrado: "Balanced",
              rendimiento: "Performance",
              distribucion: "Keyboard layout",
              distribucionActual: "Active now: ",
              notaTeclado: "Alt+Shift also switches between Spanish, Portuguese and English.",
              idiomaInterfaz: "Interface language",
              notaIdioma: "Changes this screen instantly; the rest of the system adopts it at next login.",
              modoJuego: "Game Mode",
              modoJuegoDesc: "Turns off blur, shadows and animations: no effect costs you FPS. Also with SUPER+G.",
              actualizaciones: "Updates",
              actualizacionesDesc: "Check for and install system updates.",
              cortafuegos: "Firewall",
              cortafuegosDesc: "Firewall status and open ports.",
              dashboard: "Selene panel",
              dashboardDesc: "Date, theme, widgets and session.",
              kernel: "Kernel", ram: "RAM", procesador: "Processor",
              ramLibre: "available", noDisponible: "Not available on this device" }
    })[idioma]

    // ---- Estado real leido del sistema ----
    property string temaActual: ""
    // Selector de temas (v3.24, imagen de Angel 31 dic 2026):
    // vista grande arriba, miniaturas abajo, aplicar al instante.
    property string temaVista: ""
    readonly property var temasSelene: [
        { id: "selene", etiqueta: "Selene", imagen: "selene.png", fondo: "#12081f", superficie: "#1d0f33", acento1: "#ff5fa2", acento2: "#9b5cff", texto: "#f5eefc", desc: { es: "Rosa a morado sobre oscuro. El tema original de Selene.", pt: "Rosa a roxo sobre escuro. O tema original do Selene.", en: "Pink to purple on dark. The original Selene theme." } },
        { id: "lavanda", etiqueta: "Lavanda", imagen: "lavanda.svg", fondo: "#1e1e2e", superficie: "#313244", acento1: "#cba6f7", acento2: "#89b4fa", texto: "#cdd6f4", desc: { es: "Lavanda y azul suave, tranquilo para trabajar.", pt: "Lavanda e azul suave, tranquilo para trabalhar.", en: "Soft lavender and blue, calm for work." } },
        { id: "ciberpunk", etiqueta: "Ciberpunk", imagen: "ciberpunk.svg", fondo: "#0d0221", superficie: "#1a0533", acento1: "#ff2a6d", acento2: "#05d9e8", texto: "#fef9c3", desc: { es: "Neon rosa y cian sobre noche profunda. Puro gamer.", pt: "Neon rosa e ciano sobre noite profunda. Puro gamer.", en: "Pink and cyan neon over deep night. Pure gamer." } },
        { id: "oceano", etiqueta: "Oceano", imagen: "oceano.svg", fondo: "#04121f", superficie: "#0a2438", acento1: "#38bdf8", acento2: "#2563eb", texto: "#e0f2fe", desc: { es: "Azules de oceano, fresco y limpio.", pt: "Azuis de oceano, fresco e limpo.", en: "Ocean blues, fresh and clean." } },
        { id: "bosque", etiqueta: "Bosque", imagen: "bosque.svg", fondo: "#0a1a12", superficie: "#14301f", acento1: "#a3e635", acento2: "#16a34a", texto: "#f0fdf4", desc: { es: "Verde bosque suave, sin neon.", pt: "Verde floresta suave, sem neon.", en: "Soft forest green, no neon." } },
        { id: "atardecer", etiqueta: "Atardecer", imagen: "atardecer.svg", fondo: "#1f0a14", superficie: "#381426", acento1: "#fb923c", acento2: "#e11d48", texto: "#fff7ed", desc: { es: "Naranja y rosa de atardecer sobre oscuro.", pt: "Laranja e rosa do por do sol sobre escuro.", en: "Sunset orange and pink on dark." } },
        { id: "verde", etiqueta: "Verde", imagen: "verde.png", fondo: "#06140d", superficie: "#0c2417", acento1: "#39ff8e", acento2: "#00b37a", texto: "#eafff2", desc: { es: "Verde neon a esmeralda. Estilo gamer.", pt: "Verde neon a esmeralda. Estilo gamer.", en: "Neon green to emerald. Gamer style." } },
        { id: "gris", etiqueta: "Gris", imagen: "gris.png", fondo: "#101114", superficie: "#1c1e22", acento1: "#e8ebf0", acento2: "#8a93a3", texto: "#f2f3f5", desc: { es: "Grises elegantes, sobrio y sin colores fuertes.", pt: "Cinzas elegantes, sobrio e sem cores fortes.", en: "Elegant grays, sober, no strong colors." } },
    ]
    readonly property var temaVistaData: temaPorId(
        temaVista !== "" ? temaVista
        : (temaActual !== "" ? temaActual : "selene"))
    function temaPorId(id) {
        for (var i = 0; i < temasSelene.length; i++)
            if (temasSelene[i].id === id) return temasSelene[i]
        return temasSelene[0]
    }
    function aplicarTema(id) {
        temaVista = id
        temaActual = id
        fondoElegido = id
        guardar()
        ejecutarYRefrescar("bash ~/.config/selene/theme/cambiar-tema.sh " + id)
    }
    property bool cristalActivo: true
    property int volumen: -1
    property bool silencio: false
    property var salidas: []
    property string estadoAudio: ""
    property string audioInfo: ""
    property bool instalandoDrivers: false
    property int brillo: -1
    property string monitorInfo: ""
    property string bateria: ""
    property string perfilEnergia: ""
    property bool wifiEncendido: false
    property var redes: []
    property string redSeleccionada: ""
    property string estadoWifi: ""
    property bool conectandoWifi: false
    property bool btEncendido: false
    property var dispositivosBt: []
    property string estadoBt: ""
    property bool buscandoBt: false
    property string btEnCurso: ""   // MAC en curso, "" si libre
    property bool modoJuego: false
    property string tecladoActivo: ""
    property string kernel: ""
    property string ramTotal: ""
    property string ramDisponible: ""
    property string procesador: ""

    // ---- Preferencias persistentes (~/.config/selene/ajustes.json) ----
    property bool dockMagnificacion: true
    property bool dockOcultadoInteligente: true
    property var dockFijadas: []
    property var dockDesfijadas: []
    property string dockPosicion: "izquierda"
    property string fondoElegido: ""
    property string tecladoElegido: ""
    // Personalizacion v3.16 (barra, ventanas, cristal, esquinas)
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
    property bool barraEtiquetas: false
    property string barraTamano: "normal"
    // Modo edicion de la barra (v3.21)
    property string barraPosicion: "arriba"
    property int barraOpacidad: 100
    property string barraColor: "tema"
    property string barraAcento: "tema"
    property bool reloj24h: true
    property string ventanasModo: "flotante"
    property int redondez: 14
    // Mouse, puntero e iconos (v3.22)
    property real sensibilidad: 0
    property string aceleracion: "adaptive"
    property bool scrollNatural: false
    property bool zurdo: false
    property string cursorTema: "Adwaita"
    property int cursorTamano: 24
    property string iconosTema: "Selene"
    property var temasCursor: []
    property var temasIconos: []

    function guardar() {
        var datos = {
            dockMagnificacion: dockMagnificacion,
            dockOcultadoInteligente: dockOcultadoInteligente,
            dockFijadas: dockFijadas,
            dockDesfijadas: dockDesfijadas,
            dockPosicion: dockPosicion,
            fondo: fondoElegido,
            teclado: tecladoElegido,
            idioma: idiomaPref,
            barraLogo: barraLogo,
            barraEscritorios: barraEscritorios,
            barraClima: barraClima,
            barraReloj: barraReloj,
            barraWifi: barraWifi,
            barraBluetooth: barraBluetooth,
            barraVolumen: barraVolumen,
            barraBrillo: barraBrillo,
            barraBateria: barraBateria,
            barraActualizaciones: barraActualizaciones,
            barraCortafuegos: barraCortafuegos,
            barraAjustes: barraAjustes,
            barraSesion: barraSesion,
            barraEtiquetas: barraEtiquetas,
            barraTamano: barraTamano,
            barraPosicion: barraPosicion,
            barraOpacidad: barraOpacidad,
            barraColor: barraColor,
            barraAcento: barraAcento,
            reloj24h: reloj24h,
            ventanasModo: ventanasModo,
            cristal: cristalActivo,
            redondez: redondez,
            sensibilidad: sensibilidad,
            aceleracion: aceleracion,
            scrollNatural: scrollNatural,
            zurdo: zurdo,
            cursorTema: cursorTema,
            cursorTamano: cursorTamano,
            iconosTema: iconosTema
        }
        Quickshell.execDetached(["bash", "-c",
            "mkdir -p \"$HOME/.config/selene\" && printf '%s' \"$1\" > \"$HOME/.config/selene/ajustes.json\"",
            "selene-ajustes", JSON.stringify(datos)])
    }

    function aplicarMouse() {
        guardar()
        ejecutarYRefrescar("hyprctl eval 'hl.config({ input = { sensitivity = "
            + sensibilidad.toFixed(2)
            + ", accel_profile = \"" + aceleracion + "\""
            + ", natural_scroll = " + (scrollNatural ? "true" : "false")
            + ", left_handed = " + (zurdo ? "true" : "false") + " } })'")
    }
    function aplicarCursor() {
        guardar()
        ejecutarYRefrescar("hyprctl setcursor " + cursorTema + " " + cursorTamano)
    }
    function aplicarIconos() {
        guardar()
        ejecutarYRefrescar(
            "for v in gtk-3.0 gtk-4.0; do mkdir -p \"$HOME/.config/$v\"; "
            + "printf '[Settings]\\ngtk-icon-theme-name=" + iconosTema
            + "\\n' > \"$HOME/.config/$v/settings.ini\"; done; "
            + "gsettings set org.gnome.desktop.interface icon-theme "
            + iconosTema + " 2>/dev/null; true")
    }
    function tituloSeccionActual() {
        var t = textos
        var mapa = { apariencia: t.apariencia, fondos: t.fondos,
            dock: t.dock, iconos: t.iconos, mouse: t.mouse,
            pantalla: t.pantalla, red: t.red, sonido: t.sonido,
            energia: t.energia, teclado: t.teclado, juego: t.juego,
            sistema: t.sistema, acerca: t.acerca }
        return mapa[seccion] || t.titulo
    }

    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"
    visible: abierto
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "selene-ajustes"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    exclusiveZone: 0

    Timer {
        interval: 3000; running: ventana.abierto; repeat: true
        onTriggered: ventana.refrescar()
    }

    Process {
        id: lector
        command: ["bash", "-c",
            "echo \"TEMA|$(bash ~/.config/selene/theme/cambiar-tema.sh actual 2>/dev/null)\"; " +
            "echo \"BLUR|$(hyprctl getoption decoration:blur:enabled 2>/dev/null | awk '/int:/{print $2}')\"; " +
            "v=$(wpctl get-volume @DEFAULT_AUDIO_SINK@ 2>/dev/null); " +
            "echo \"VOL|$(echo \"$v\" | awk '{printf \"%d\", $2*100}')|$(echo \"$v\" | grep -c MUTED)\"; " +
            "wpctl status 2>/dev/null | sed -n '/Sinks:/,/Sources:/p' | grep -E '[0-9]+\\.' | head -4 | while read -r linea; do " +
            "id=$(echo \"$linea\" | sed -E 's/[^0-9]*([0-9]+)\\..*/\\1/'); act=0; " +
            "echo \"$linea\" | grep -q '\\*' && act=1; " +
            "nombre=$(echo \"$linea\" | sed -E 's/.*[0-9]+\\. //; s/ *\\[vol:.*//'); " +
            "echo \"SINK|$id|$act|$nombre\"; done; " +
            "echo \"AUDIO|$(systemctl --user is-active pipewire 2>/dev/null)|$(systemctl --user is-active wireplumber 2>/dev/null)|$(systemctl --user is-active pipewire-pulse 2>/dev/null)|$(command -v alsamixer >/dev/null && echo 1 || echo 0)|$([ -d /usr/lib/firmware/intel/sof ] && echo 1 || echo 0)|$([ -f /usr/lib/alsa-lib/libasound_module_pcm_pipewire.so ] && echo 1 || echo 0)\"; " +
            "echo \"BRILLO|$(brightnessctl -m 2>/dev/null | awk -F, '{gsub(/%/,\"\",$4); print $4}')\"; " +
            "echo \"MONITOR|$(hyprctl monitors 2>/dev/null | grep -m1 -E '^[[:space:]]*[0-9]+x[0-9]+@' | sed 's/^ *//')\"; " +
            "b=$(upower -e 2>/dev/null | grep -i BAT | head -1); " +
            "if [ -n \"$b\" ]; then echo \"BAT|$(upower -i \"$b\" 2>/dev/null | awk -F: '/percentage/{gsub(/ /,\"\",$2); p=$2} /state/{gsub(/ /,\"\",$2); s=$2} END{print p\" \"s}')\"; fi; " +
            "echo \"PERFIL|$(powerprofilesctl get 2>/dev/null)\"; " +
            "echo \"WIFI|$(nmcli radio wifi 2>/dev/null)\"; " +
            "nmcli -t -f IN-USE,SSID,SIGNAL dev wifi list 2>/dev/null | head -6 | while IFS=: read -r u s g; do [ -n \"$s\" ] && echo \"RED|$u|$s|$g\"; done; " +
            "echo \"BT|$(bluetoothctl show 2>/dev/null | awk '/Powered:/{print $2}')\"; " +
            "bluetoothctl devices 2>/dev/null | head -10 | while read -r _ mac nombre; do " +
            "info=$(bluetoothctl info \"$mac\" 2>/dev/null); " +
            "emp=$(echo \"$info\" | awk '/Paired:/{print $2}'); " +
            "con=$(echo \"$info\" | awk '/Connected:/{print $2}'); " +
            "echo \"BTDEV|$mac|$nombre|${emp:-no}|${con:-no}\"; done; " +
            "echo \"JUEGO|$([ -f \"${XDG_RUNTIME_DIR:-/tmp}/selene-modo-juego\" ] && echo 1 || echo 0)\"; " +
            "echo \"TECLADO|$(hyprctl devices 2>/dev/null | grep -m1 'active keymap' | cut -d: -f2- | sed 's/^ //')\"; " +
            "echo \"KERNEL|$(uname -r)\"; " +
            "echo \"RAM|$(free -m 2>/dev/null | awk '/^Mem:/{print $2\" \"$7}')\"; " +
            "echo \"CPU|$(grep -m1 'model name' /proc/cpuinfo 2>/dev/null | cut -d: -f2- | sed 's/^ //')\"; " +
            "for d in /usr/share/icons/* $HOME/.local/share/icons/* $HOME/.icons/*; do " +
            "[ -d \"$d/cursors\" ] && echo \"CURSOR|$(basename \"$d\")\"; " +
            "n=$(basename \"$d\"); " +
            "[ -f \"$d/index.theme\" ] && [ \"$n\" != default ] && echo \"ICONO|$n\"; done; " +
            "echo \"JSON|$(cat ~/.config/selene/ajustes.json 2>/dev/null)\""]
        stdout: StdioCollector {
            onStreamFinished: {
                var redesNuevas = []
                var btNuevos = []
                var salidasNuevas = []
                var cursorNuevos = []
                var iconoNuevos = []
                for (var linea of text.trim().split("\n")) {
                    var p = linea.split("|")
                    if (p[0] === "TEMA") ventana.temaActual = (p[1] || "").trim()
                    else if (p[0] === "BLUR") ventana.cristalActivo = p[1] !== "0"
                    else if (p[0] === "VOL") {
                        ventana.volumen = parseInt(p[1]) || 0
                        ventana.silencio = p[2] === "1"
                    }
                    else if (p[0] === "SINK") salidasNuevas.push({ id: p[1], activa: p[2] === "1", nombre: p[3] || p[1] })
                    else if (p[0] === "AUDIO") {
                        var t = ventana.textos
                        ventana.audioInfo =
                            "PipeWire: " + (p[1] === "active" ? t.audioActivo : t.audioInactivo)
                            + " · WirePlumber: " + (p[2] === "active" ? t.audioActivo : t.audioInactivo)
                            + " · Pulse: " + (p[3] === "active" ? t.audioActivo : t.audioInactivo)
                            + "\nALSA utils: " + (p[4] === "1" ? "OK" : t.falta)
                            + " · SOF firmware: " + (p[5] === "1" ? "OK" : t.falta)
                            + " · PipeWire-ALSA: " + (p[6] === "1" ? "OK" : t.falta)
                    }
                    else if (p[0] === "BRILLO") ventana.brillo = parseInt(p[1]) || -1
                    else if (p[0] === "MONITOR") ventana.monitorInfo = (p[1] || "").trim()
                    else if (p[0] === "BAT") ventana.bateria = (p[1] || "").trim()
                    else if (p[0] === "PERFIL") ventana.perfilEnergia = (p[1] || "").trim()
                    else if (p[0] === "WIFI") ventana.wifiEncendido = (p[1] || "").includes("enabled")
                    else if (p[0] === "RED") redesNuevas.push({ activa: p[1] === "*", ssid: p[2], senal: p[3] })
                    else if (p[0] === "BT") ventana.btEncendido = p[1] === "yes"
                    else if (p[0] === "BTDEV") btNuevos.push({ mac: p[1], nombre: p[2] || p[1],
                        emparejado: p[3] === "yes", conectado: p[4] === "yes" })
                    else if (p[0] === "JUEGO") ventana.modoJuego = p[1] === "1"
                    else if (p[0] === "TECLADO") ventana.tecladoActivo = (p[1] || "").trim()
                    else if (p[0] === "KERNEL") ventana.kernel = (p[1] || "").trim()
                    else if (p[0] === "RAM") {
                        var ram = (p[1] || "").trim().split(" ")
                        ventana.ramTotal = ram[0] || ""
                        ventana.ramDisponible = ram[1] || ""
                    }
                    else if (p[0] === "CPU") ventana.procesador = (p[1] || "").trim()
                    else if (p[0] === "CURSOR" && p[1] && !cursorNuevos.includes(p[1]))
                        cursorNuevos.push(p[1])
                    else if (p[0] === "ICONO" && p[1] && !iconoNuevos.includes(p[1]))
                        iconoNuevos.push(p[1])
                    else if (p[0] === "JSON" && p[1]) {
                        try {
                            var datos = JSON.parse(p.slice(1).join("|"))
                            if (datos.dockMagnificacion !== undefined)
                                ventana.dockMagnificacion = datos.dockMagnificacion === true
                            if (datos.dockOcultadoInteligente !== undefined)
                                ventana.dockOcultadoInteligente = datos.dockOcultadoInteligente === true
                            if (Array.isArray(datos.dockFijadas)) ventana.dockFijadas = datos.dockFijadas
                            if (Array.isArray(datos.dockDesfijadas)) ventana.dockDesfijadas = datos.dockDesfijadas
                            if (datos.dockPosicion) ventana.dockPosicion = datos.dockPosicion
                            if (datos.fondo) ventana.fondoElegido = datos.fondo
                            if (datos.teclado) ventana.tecladoElegido = datos.teclado
                            if (datos.idioma) ventana.idiomaPref = datos.idioma
                            var clavesBool = ["barraLogo", "barraEscritorios",
                                "barraClima", "barraReloj", "barraWifi",
                                "barraBluetooth", "barraVolumen", "barraBrillo",
                                "barraBateria", "barraActualizaciones",
                                "barraCortafuegos", "barraAjustes", "barraSesion",
                                "barraEtiquetas", "reloj24h"]
                            for (var clave of clavesBool)
                                if (datos[clave] !== undefined)
                                    ventana[clave] = datos[clave] === true
                            if (datos.barraTamano) ventana.barraTamano = datos.barraTamano
                            if (datos.barraPosicion) ventana.barraPosicion = datos.barraPosicion
                            if (datos.barraOpacidad !== undefined)
                                ventana.barraOpacidad = datos.barraOpacidad
                            if (datos.barraColor) ventana.barraColor = datos.barraColor
                            if (datos.barraAcento) ventana.barraAcento = datos.barraAcento
                            if (datos.ventanasModo) ventana.ventanasModo = datos.ventanasModo
                            if (datos.redondez !== undefined)
                                ventana.redondez = datos.redondez
                            if (datos.sensibilidad !== undefined)
                                ventana.sensibilidad = datos.sensibilidad
                            if (datos.aceleracion) ventana.aceleracion = datos.aceleracion
                            if (datos.scrollNatural !== undefined)
                                ventana.scrollNatural = datos.scrollNatural === true
                            if (datos.zurdo !== undefined)
                                ventana.zurdo = datos.zurdo === true
                            if (datos.cursorTema) ventana.cursorTema = datos.cursorTema
                            if (datos.cursorTamano !== undefined)
                                ventana.cursorTamano = datos.cursorTamano
                            if (datos.iconosTema) ventana.iconosTema = datos.iconosTema
                        } catch (e) { /* json invalido: se usan los valores por defecto */ }
                    }
                }
                ventana.redes = redesNuevas
                ventana.dispositivosBt = btNuevos
                ventana.salidas = salidasNuevas
                if (cursorNuevos.length > 0) ventana.temasCursor = cursorNuevos
                if (iconoNuevos.length > 0) ventana.temasIconos = iconoNuevos
            }
        }
    }

    function ejecutarYRefrescar(comando) {
        Quickshell.execDetached(["bash", "-c", comando])
        refrescoRapido.restart()
    }
    Timer { id: refrescoRapido; interval: 700; onTriggered: ventana.refrescar() }

    // Wi-Fi solo desde esta pantalla: sin nmtui ni terminal (31 dic 2026).
    Process {
        id: conectorWifi
        stdout: StdioCollector {
            onStreamFinished: {
                ventana.conectandoWifi = false
                ventana.estadoWifi = text.includes("OK")
                    ? ventana.textos.conectadoA + ventana.redSeleccionada
                    : ventana.textos.errorWifi
                ventana.refrescar()
            }
        }
    }
    function conectarWifi(clave) {
        if (redSeleccionada === "" || conectorWifi.running) return
        conectandoWifi = true
        estadoWifi = textos.conectando
        conectorWifi.command = ["bash", "-c",
            "ssid=\"$1\"; clave=\"$2\"; perfil=\"\"; " +
            "buscar() { for u in $(nmcli -t -f UUID,TYPE connection show 2>/dev/null | awk -F: '$2==\"802-11-wireless\"{print $1}'); do " +
            "[ \"$(nmcli -g 802-11-wireless.ssid connection show uuid \"$u\" 2>/dev/null)\" = \"$ssid\" ] && perfil=\"$u\" && break; done; }; " +
            "fijar() { nmcli connection modify uuid \"$1\" connection.autoconnect yes 802-11-wireless.powersave disable connection.permissions \"\" >/dev/null 2>&1; " +
            "nmcli connection modify uuid \"$1\" 802-11-wireless-security.psk-flags 0 >/dev/null 2>&1 || true; }; " +
            "buscar; " +
            "if [ -n \"$perfil\" ]; then " +
            "fijar \"$perfil\"; " +
            "if [ -n \"$clave\" ]; then nmcli connection modify uuid \"$perfil\" 802-11-wireless-security.key-mgmt wpa-psk 802-11-wireless-security.psk \"$clave\" >/dev/null 2>&1 || { echo ERROR; exit 0; }; fi; " +
            "nmcli connection up uuid \"$perfil\" >/dev/null 2>&1 && echo OK || echo ERROR; " +
            "else " +
            "if [ -n \"$clave\" ]; then nmcli dev wifi connect \"$ssid\" password \"$clave\"; else nmcli dev wifi connect \"$ssid\"; fi >/dev/null 2>&1 || { echo ERROR; exit 0; }; " +
            "buscar; [ -n \"$perfil\" ] && fijar \"$perfil\"; echo OK; fi",
            "selene-wifi", redSeleccionada, clave]
        conectorWifi.running = true
    }

    // Bluetooth solo desde esta pantalla (31 dic 2026): buscar,
    // emparejar, confiar y conectar sin terminal. Igual que Controles.
    Process {
        id: buscadorBt
        command: ["bash", "-c",
            "bluetoothctl power on >/dev/null 2>&1; " +
            "bluetoothctl --timeout 15 scan on >/dev/null 2>&1; echo FIN"]
        stdout: StdioCollector {
            onStreamFinished: {
                ventana.buscandoBt = false
                if (ventana.estadoBt === ventana.textos.buscandoBt)
                    ventana.estadoBt = ventana.dispositivosBt.length === 0
                        ? ventana.textos.btNoEncontrado
                        : ventana.textos.btToca
                ventana.refrescar()
            }
        }
    }
    function buscarBt() {
        if (buscadorBt.running) return
        buscandoBt = true
        estadoBt = textos.buscandoBt
        buscadorBt.running = true
        refrescoRapido.restart()
    }
    Process {
        id: conectorBt
        property string nombre: ""
        property bool desconectando: false
        stdout: StdioCollector {
            onStreamFinished: {
                var ok = text.includes("OK")
                ventana.estadoBt = ok
                    ? (conectorBt.desconectando
                        ? ventana.textos.btDesconectadoDe + conectorBt.nombre
                        : ventana.textos.conectadoA + conectorBt.nombre)
                    : ventana.textos.btError
                ventana.btEnCurso = ""
                ventana.refrescar()
            }
        }
    }
    function tocarBt(disp) {
        if (conectorBt.running) return
        btEnCurso = disp.mac
        conectorBt.nombre = disp.nombre
        conectorBt.desconectando = disp.conectado
        estadoBt = (disp.conectado
            ? textos.btDesconectando : textos.btEmparejando) + disp.nombre + "…"
        conectorBt.command = ["bash", "-c",
            "mac=\"$1\"; accion=\"$2\"; " +
            "bluetoothctl power on >/dev/null 2>&1; " +
            "if [ \"$accion\" = desconectar ]; then " +
            "bluetoothctl disconnect \"$mac\" >/dev/null 2>&1; " +
            "bluetoothctl info \"$mac\" 2>/dev/null | grep -q 'Connected: yes' && echo ERROR || echo OK; exit 0; fi; " +
            "if ! bluetoothctl info \"$mac\" 2>/dev/null | grep -q 'Paired: yes'; then " +
            "timeout 35 bluetoothctl --agent NoInputNoOutput pair \"$mac\" >/dev/null 2>&1; fi; " +
            "bluetoothctl trust \"$mac\" >/dev/null 2>&1; " +
            "timeout 20 bluetoothctl connect \"$mac\" >/dev/null 2>&1; " +
            "if ! bluetoothctl info \"$mac\" 2>/dev/null | grep -q 'Connected: yes'; then " +
            "sleep 2; timeout 20 bluetoothctl connect \"$mac\" >/dev/null 2>&1; fi; " +
            "bluetoothctl info \"$mac\" 2>/dev/null | grep -q 'Connected: yes' && echo OK || echo ERROR",
            "selene-bt", disp.mac, disp.conectado ? "desconectar" : "conectar"]
        conectorBt.running = true
    }

    // Audio (v3.27): drivers verificados en la ISO v39h: PipeWire,
    // WirePlumber, pipewire-pulse, ALSA y linux-firmware vienen;
    // faltaban alsa-utils, sof-firmware y pipewire-alsa. Se instalan
    // por boton con pkexec (agente polkit ya en la ISO), sin terminal.
    Process {
        id: instaladorDrivers
        command: ["bash", "-c",
            "pkexec pacman -S --needed --noconfirm alsa-utils sof-firmware pipewire-alsa >/dev/null 2>&1 && echo OK || echo ERROR"]
        stdout: StdioCollector {
            onStreamFinished: {
                ventana.instalandoDrivers = false
                ventana.estadoAudio = text.includes("OK")
                    ? ventana.textos.driversOk : ventana.textos.driversError
                ventana.refrescar()
            }
        }
    }
    function instalarDriversAudio() {
        if (instaladorDrivers.running) return
        instalandoDrivers = true
        estadoAudio = textos.instalandoDrivers
        instaladorDrivers.running = true
    }
    function probarSonido() {
        ejecutarYRefrescar(
            "wpctl set-mute @DEFAULT_AUDIO_SINK@ 0; " +
            "f=/usr/share/sounds/freedesktop/stereo/audio-test-signal.oga; " +
            "[ -f \"$f\" ] || f=/usr/share/sounds/freedesktop/stereo/bell.oga; " +
            "paplay \"$f\" 2>/dev/null || pw-play \"$f\" 2>/dev/null; true")
    }
    function repararAudio() {
        ejecutarYRefrescar(
            "systemctl --user restart pipewire wireplumber pipewire-pulse; " +
            "sleep 2; wpctl set-mute @DEFAULT_AUDIO_SINK@ 0; true")
    }

    // ---- Componentes reutilizados de Controles.qml ----
    component Deslizador : Item {
        id: desl
        property int valor: 0
        property bool disponible: true
        signal fijado(int pct)
        Layout.fillWidth: true; height: 30
        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width; height: 10; radius: 5
            color: Theme.panelSolido
            border.color: Theme.borde; border.width: 1
            Rectangle {
                width: parent.width * Math.max(0, Math.min(100, desl.valor)) / 100
                height: parent.height; radius: 5
                color: desl.disponible ? Theme.acento1 : Theme.borde
            }
        }
        MouseArea {
            anchors.fill: parent
            enabled: desl.disponible
            function aplicar(x) {
                var pct = Math.round(Math.max(0, Math.min(1, x / width)) * 100)
                desl.valor = pct
                desl.fijado(pct)
            }
            onPressed: mouse => aplicar(mouse.x)
            onPositionChanged: mouse => { if (pressed) aplicar(mouse.x) }
        }
    }

    component Interruptor : Rectangle {
        id: inter
        property bool encendido: false
        signal alternado()
        width: 52; height: 28; radius: 14
        color: encendido ? Theme.acento2 : Theme.panelSolido
        border.color: Theme.borde; border.width: 1
        Rectangle {
            width: 22; height: 22; radius: 11
            anchors.verticalCenter: parent.verticalCenter
            x: inter.encendido ? parent.width - 25 : 3
            color: Theme.texto
            Behavior on x { NumberAnimation { duration: 140 } }
        }
        MouseArea { anchors.fill: parent; onClicked: inter.alternado() }
    }

    component FilaInterruptor : RowLayout {
        property string etiqueta: ""
        property bool encendido: false
        signal alternado()
        Layout.fillWidth: true
        Text {
            text: parent.etiqueta
            color: Theme.texto
            font { family: Theme.fuente; pixelSize: 13 }
            Layout.fillWidth: true
        }
        Interruptor {
            encendido: parent.encendido
            onAlternado: parent.alternado()
        }
    }

    component TituloSeccion : Text {
        color: Theme.textoSuave
        font { family: Theme.fuente; pixelSize: 12; bold: true }
    }

    component Nota : Text {
        Layout.fillWidth: true
        wrapMode: Text.Wrap
        color: Theme.textoSuave
        font { family: Theme.fuente; pixelSize: 11 }
    }

    // Boton de opcion con estado activo (tema, perfil, escala, etc.)
    component Opcion : Rectangle {
        id: op
        property string etiqueta: ""
        property bool activa: false
        signal elegida()
        Layout.fillWidth: true; height: 38; radius: 10
        color: activa ? Theme.acento2 : Theme.panelSolido
        border.color: activa ? Theme.acento1 : Theme.borde
        border.width: 1
        Text {
            anchors.centerIn: parent
            text: op.etiqueta
            color: Theme.texto
            font { family: Theme.fuente; pixelSize: 12; bold: op.activa }
            elide: Text.ElideRight
            width: parent.width - 16
            horizontalAlignment: Text.AlignHCenter
        }
        MouseArea { anchors.fill: parent; onClicked: op.elegida() }
    }

    MouseArea { anchors.fill: parent; onClicked: ventana.cerrar() }

    Rectangle {
        // Pantalla completa por seccion (orden Angel 31 dic 2026):
        // cada seccion abre su pantalla entera, no una pestanita.
        anchors.fill: parent
        anchors.margins: ventana.maximizado ? 0 : 18
        radius: ventana.maximizado ? 0 : Theme.radio + 8
        color: Theme.panel
        border.color: Theme.borde; border.width: 1
        Cristal {}
        MouseArea { anchors.fill: parent } // no cerrar al tocar el panel
        Item {
            anchors.fill: parent
            focus: ventana.abierto
            Keys.onEscapePressed: ventana.cerrar()
        }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 20
            spacing: 14

            RowLayout {
                Layout.fillWidth: true
                Text {
                    text: "󰒓 " + ventana.textos.titulo
                    color: Theme.texto
                    font { family: Theme.fuente; pixelSize: 22; bold: true }
                }
                Item { Layout.fillWidth: true }
                // Trio rojo/amarillo/verde como Actualizaciones:
                // Ajustes es panel propio (no cliente Hyprland),
                // por eso solo tenia la X de CerrarBoton.
                Row {
                    spacing: 8
                    Repeater {
                        model: [
                            { color: "#ff5f57", accion: "cerrar" },
                            { color: "#febc2e", accion: "minimizar" },
                            { color: "#28c840", accion: "maximizar" }
                        ]
                        Rectangle {
                            required property var modelData
                            width: 20; height: 20; radius: 10
                            color: modelData.color
                            border.color: "#66ffffff"; border.width: 1
                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    if (modelData.accion === "maximizar")
                                        ventana.maximizado = !ventana.maximizado
                                    else
                                        ventana.cerrar()
                                }
                            }
                        }
                    }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 16

                // ---- Barra lateral de secciones ----
                ColumnLayout {
                    Layout.preferredWidth: 210
                    Layout.fillHeight: true
                    spacing: 6
                    Repeater {
                        model: [
                            { id: "apariencia", icono: "󰏘", etiqueta: ventana.textos.apariencia },
                            { id: "fondos",     icono: "󰸉", etiqueta: ventana.textos.fondos },
                            { id: "dock",       icono: "󰍜", etiqueta: ventana.textos.dock },
                            { id: "iconos",     icono: "󰀻", etiqueta: ventana.textos.iconos },
                            { id: "mouse",      icono: "󰍽", etiqueta: ventana.textos.mouse },
                            { id: "red",        icono: "󰖩", etiqueta: ventana.textos.red },
                            { id: "sonido",     icono: "󰕾", etiqueta: ventana.textos.sonido },
                            { id: "pantalla",   icono: "󰍹", etiqueta: ventana.textos.pantalla },
                            { id: "energia",    icono: "󰁹", etiqueta: ventana.textos.energia },
                            { id: "teclado",    icono: "󰌌", etiqueta: ventana.textos.teclado },
                            { id: "juego",      icono: "󰊗", etiqueta: ventana.textos.juego },
                            { id: "sistema",    icono: "󰒓", etiqueta: ventana.textos.sistema },
                            { id: "acerca",     icono: "☾",  etiqueta: ventana.textos.acerca }
                        ]
                        Rectangle {
                            required property var modelData
                            Layout.fillWidth: true; height: 38; radius: 10
                            color: ventana.seccion === modelData.id
                                   ? Theme.acento2 : "transparent"
                            border.color: ventana.seccion === modelData.id
                                          ? Theme.acento1 : Theme.borde
                            border.width: 1
                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                anchors.left: parent.left; anchors.leftMargin: 12
                                text: modelData.icono + "  " + modelData.etiqueta
                                color: Theme.texto
                                font { family: Theme.fuente; pixelSize: 13
                                       bold: ventana.seccion === modelData.id }
                            }
                            MouseArea {
                                anchors.fill: parent
                                onClicked: ventana.seccion = modelData.id
                            }
                        }
                    }
                    Item { Layout.fillHeight: true }
                }

                Rectangle {
                    Layout.fillHeight: true; width: 1
                    color: Theme.borde
                }

                // ---- Contenido de la seccion elegida (pantalla entera) ----
                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    spacing: 12
                    Text {
                        text: ventana.tituloSeccionActual()
                        color: Theme.texto
                        font { family: Theme.fuente; pixelSize: 26; bold: true }
                    }
                    Rectangle {
                        Layout.fillWidth: true; height: 1
                        color: Theme.borde
                    }
                Item {
                    Layout.fillWidth: true
                    Layout.fillHeight: true

                    // Apariencia: selector de temas estilo imagen
                    // (v3.24): vista grande arriba con barra y dock
                    // de muestra, miniaturas abajo, aplicar al tocar.
                    ColumnLayout {
                        anchors.fill: parent; spacing: 10
                        visible: ventana.seccion === "apariencia"
                        TituloSeccion { text: ventana.textos.selectorTemas }
                        // v3.33: el modo edicion de la barra vivia
                        // escondido en Personalizacion y Angel no lo
                        // encontraba: boton visible aqui que salta a
                        // esa seccion (posicion, transparencia, colores).
                        Rectangle {
                            Layout.fillWidth: true; height: 44; radius: 12
                            color: Theme.acento2
                            border.color: Theme.acento1; border.width: 1
                            Text {
                                anchors.centerIn: parent
                                text: ventana.textos.modoEdicionBarra + "  ›"
                                color: Theme.texto
                                font { family: Theme.fuente; pixelSize: 15; bold: true }
                            }
                            MouseArea {
                                anchors.fill: parent
                                onClicked: ventana.seccion = "dock"
                            }
                        }
                        Rectangle {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            Layout.minimumHeight: 220
                            radius: 16; clip: true
                            color: ventana.temaVistaData.fondo
                            border.width: 2
                            border.color: ventana.temaActual === ventana.temaVistaData.id
                                          ? ventana.temaVistaData.acento1
                                          : Theme.borde
                            Image {
                                anchors.fill: parent
                                source: "file://" + Quickshell.env("HOME")
                                        + "/.config/selene/wallpapers/"
                                        + ventana.temaVistaData.imagen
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
                            // Barra de muestra con los colores del tema
                            Rectangle {
                                anchors { top: parent.top; left: parent.left
                                          right: parent.right; margins: 12 }
                                height: 30; radius: 15; opacity: 0.92
                                color: ventana.temaVistaData.superficie
                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: 14; anchors.rightMargin: 14
                                    spacing: 8
                                    Rectangle { width: 12; height: 12; radius: 6
                                                color: ventana.temaVistaData.acento1 }
                                    Rectangle { width: 12; height: 12; radius: 6
                                                color: ventana.temaVistaData.acento2 }
                                    Text {
                                        text: "Selene OS"
                                        color: ventana.temaVistaData.texto
                                        font { family: Theme.fuente; pixelSize: 12; bold: true }
                                    }
                                    Item { Layout.fillWidth: true }
                                    Text {
                                        text: ventana.temaVistaData.etiqueta
                                        color: ventana.temaVistaData.texto
                                        font { family: Theme.fuente; pixelSize: 12 }
                                    }
                                }
                            }
                            // Dock lateral de muestra
                            Rectangle {
                                anchors { left: parent.left; leftMargin: 12
                                          verticalCenter: parent.verticalCenter }
                                width: 34; height: 170; radius: 17; opacity: 0.92
                                color: ventana.temaVistaData.superficie
                                ColumnLayout {
                                    anchors.centerIn: parent; spacing: 12
                                    Rectangle { width: 16; height: 16; radius: 8
                                                color: ventana.temaVistaData.acento1 }
                                    Rectangle { width: 16; height: 16; radius: 8
                                                color: ventana.temaVistaData.acento2 }
                                    Rectangle { width: 16; height: 16; radius: 8
                                                color: ventana.temaVistaData.texto }
                                    Rectangle { width: 16; height: 16; radius: 8
                                                color: ventana.temaVistaData.acento1 }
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
                                        text: ventana.temaVistaData.etiqueta
                                        color: ventana.temaVistaData.texto
                                        font { family: Theme.fuente; pixelSize: 28; bold: true }
                                    }
                                    Rectangle {
                                        visible: ventana.temaActual === ventana.temaVistaData.id
                                        width: textoAplicado.implicitWidth + 20
                                        height: 24; radius: 12
                                        color: ventana.temaVistaData.acento2
                                        Text {
                                            id: textoAplicado
                                            anchors.centerIn: parent
                                            text: ventana.textos.aplicado
                                            color: ventana.temaVistaData.texto
                                            font { family: Theme.fuente; pixelSize: 11; bold: true }
                                        }
                                    }
                                }
                                Text {
                                    Layout.fillWidth: true
                                    wrapMode: Text.Wrap
                                    text: ventana.temaVistaData.desc[ventana.idioma]
                                    color: ventana.temaVistaData.texto
                                    font { family: Theme.fuente; pixelSize: 13 }
                                }
                            }
                            MouseArea {
                                anchors.fill: parent
                                onClicked: ventana.aplicarTema(ventana.temaVistaData.id)
                            }
                        }
                        // Miniaturas abajo, como la imagen de Angel
                        Flickable {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 122
                            contentWidth: filaTemas.implicitWidth
                            contentHeight: height
                            flickableDirection: Flickable.HorizontalFlick
                            clip: true
                            Row {
                                id: filaTemas
                                spacing: 10
                                Repeater {
                                    model: ventana.temasSelene
                                    Column {
                                        required property var modelData
                                        width: 158; spacing: 4
                                        Rectangle {
                                            width: 158; height: 88
                                            radius: 10; clip: true
                                            color: modelData.fondo
                                            border.width: ventana.temaActual === modelData.id ? 3 : 1
                                            border.color: ventana.temaActual === modelData.id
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
                                                onEntered: ventana.temaVista = modelData.id
                                                onClicked: ventana.aplicarTema(modelData.id)
                                            }
                                        }
                                        Text {
                                            width: 158
                                            horizontalAlignment: Text.AlignHCenter
                                            elide: Text.ElideRight
                                            text: (ventana.temaActual === modelData.id ? "● " : "")
                                                  + modelData.etiqueta
                                            color: Theme.texto
                                            font { family: Theme.fuente; pixelSize: 12
                                                   bold: ventana.temaActual === modelData.id }
                                        }
                                    }
                                }
                            }
                        }
                        Nota { text: ventana.textos.notaTemas }
                        RowLayout {
                            Layout.fillWidth: true
                            Text {
                                text: ventana.textos.cristal
                                color: Theme.texto
                                font { family: Theme.fuente; pixelSize: 13 }
                                Layout.fillWidth: true
                            }
                            Interruptor {
                                encendido: ventana.cristalActivo
                                onAlternado: {
                                    ventana.cristalActivo = !ventana.cristalActivo
                                    ventana.guardar()
                                    ventana.ejecutarYRefrescar(
                                        "hyprctl eval 'hl.config({ decoration = { blur = { enabled = "
                                        + (ventana.cristalActivo ? "true" : "false") + " } } })'")
                                }
                            }
                        }
                    }

                    // Fondos de pantalla: su propia pantalla (v3.22)
                    ColumnLayout {
                        anchors.fill: parent; spacing: 12
                        visible: ventana.seccion === "fondos"
                        TituloSeccion { text: ventana.textos.fondo }
                        GridLayout {
                            Layout.fillWidth: true
                            columns: 4; columnSpacing: 8; rowSpacing: 8
                            Repeater {
                                model: ventana.temasSelene
                                Rectangle {
                                    required property var modelData
                                    Layout.fillWidth: true; height: 150; radius: 10
                                    color: Theme.panelSolido
                                    border.color: ventana.fondoElegido === modelData.id
                                                  ? Theme.acento1 : Theme.borde
                                    border.width: ventana.fondoElegido === modelData.id ? 2 : 1
                                    clip: true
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
                                        height: 24; color: Theme.panel
                                        Text {
                                            anchors.centerIn: parent
                                            text: modelData.etiqueta
                                            color: Theme.texto
                                            font { family: Theme.fuente; pixelSize: 12; bold: true }
                                        }
                                    }
                                    MouseArea {
                                        anchors.fill: parent
                                        onClicked: {
                                            ventana.fondoElegido = modelData.id
                                            ventana.guardar()
                                            ventana.ejecutarYRefrescar(
                                                "bash ~/.config/selene/theme/cambiar-tema.sh generar-fondo "
                                                + modelData.id
                                                + "; bash ~/.config/hypr/selene-fondo.sh estatico ~/.config/selene/wallpapers/"
                                                + modelData.id + ".png")
                                        }
                                    }
                                }
                            }
                        }
                        Opcion {
                            etiqueta: ventana.textos.fondoAnimado
                            onElegida: ventana.ejecutarYRefrescar(
                                "bash ~/.config/hypr/selene-fondo.sh animado")
                        }
                        Opcion {
                            etiqueta: ventana.textos.rotarFondo
                            onElegida: ventana.ejecutarYRefrescar(
                                "f=$(ls ~/.config/selene/wallpapers/*.png 2>/dev/null | shuf -n1); "
                                + "[ -n \"$f\" ] && bash ~/.config/hypr/selene-fondo.sh estatico \"$f\"")
                        }
                        Nota { text: ventana.textos.notaFondos }
                        Item { Layout.fillHeight: true }
                    }

                    // Temas de iconos: detectados del equipo (v3.22)
                    ColumnLayout {
                        anchors.fill: parent; spacing: 12
                        visible: ventana.seccion === "iconos"
                        TituloSeccion { text: ventana.textos.temaIconos }
                        Repeater {
                            model: ventana.temasIconos
                            Opcion {
                                required property var modelData
                                etiqueta: (ventana.iconosTema === modelData ? "● " : "○ ") + modelData
                                activa: ventana.iconosTema === modelData
                                onElegida: {
                                    ventana.iconosTema = modelData
                                    ventana.aplicarIconos()
                                }
                            }
                        }
                        Nota {
                            visible: ventana.temasIconos.length === 0
                            text: ventana.textos.noDisponible
                        }
                        Nota { text: ventana.textos.notaIconos }
                        Item { Layout.fillHeight: true }
                    }

                    // Mouse y puntero (v3.22)
                    Flickable {
                        anchors.fill: parent
                        visible: ventana.seccion === "mouse"
                        contentHeight: columnaMouse.implicitHeight
                        clip: true
                        ColumnLayout {
                            id: columnaMouse
                            width: parent.width
                            spacing: 12
                            RowLayout {
                                Layout.fillWidth: true
                                Text {
                                    text: ventana.textos.sensibilidad + ": "
                                          + ventana.sensibilidad.toFixed(2)
                                    color: Theme.texto
                                    font { family: Theme.fuente; pixelSize: 13 }
                                    Layout.fillWidth: true
                                }
                            }
                            Deslizador {
                                valor: Math.round((ventana.sensibilidad + 1) * 50)
                                onFijado: pct => {
                                    ventana.sensibilidad = pct / 50 - 1
                                    ventana.aplicarMouse()
                                }
                            }
                            TituloSeccion { text: ventana.textos.aceleracion }
                            RowLayout {
                                Layout.fillWidth: true; spacing: 8
                                Opcion {
                                    etiqueta: ventana.textos.sinAceleracion
                                    activa: ventana.aceleracion === "flat"
                                    onElegida: {
                                        ventana.aceleracion = "flat"
                                        ventana.aplicarMouse()
                                    }
                                }
                                Opcion {
                                    etiqueta: ventana.textos.conAceleracion
                                    activa: ventana.aceleracion === "adaptive"
                                    onElegida: {
                                        ventana.aceleracion = "adaptive"
                                        ventana.aplicarMouse()
                                    }
                                }
                            }
                            FilaInterruptor {
                                etiqueta: ventana.textos.scrollNatural
                                encendido: ventana.scrollNatural
                                onAlternado: {
                                    ventana.scrollNatural = !ventana.scrollNatural
                                    ventana.aplicarMouse()
                                }
                            }
                            FilaInterruptor {
                                etiqueta: ventana.textos.zurdo
                                encendido: ventana.zurdo
                                onAlternado: {
                                    ventana.zurdo = !ventana.zurdo
                                    ventana.aplicarMouse()
                                }
                            }
                            TituloSeccion { text: ventana.textos.punteroTema }
                            Repeater {
                                model: ventana.temasCursor
                                Opcion {
                                    required property var modelData
                                    etiqueta: (ventana.cursorTema === modelData ? "● " : "○ ") + modelData
                                    activa: ventana.cursorTema === modelData
                                    onElegida: {
                                        ventana.cursorTema = modelData
                                        ventana.aplicarCursor()
                                    }
                                }
                            }
                            Nota {
                                visible: ventana.temasCursor.length === 0
                                text: ventana.textos.noDisponible
                            }
                            TituloSeccion { text: ventana.textos.punteroTamano }
                            RowLayout {
                                Layout.fillWidth: true; spacing: 8
                                Repeater {
                                    model: [16, 24, 32, 48]
                                    Opcion {
                                        required property var modelData
                                        etiqueta: modelData + " px"
                                        activa: ventana.cursorTamano === modelData
                                        onElegida: {
                                            ventana.cursorTamano = modelData
                                            ventana.aplicarCursor()
                                        }
                                    }
                                }
                            }
                            Nota { text: ventana.textos.notaPuntero }
                        }
                    }

                    // Personalizacion: barra, dock, ventanas (v3.16)
                    Flickable {
                        anchors.fill: parent
                        visible: ventana.seccion === "dock"
                        contentHeight: columnaPers.implicitHeight
                        clip: true
                        ColumnLayout {
                            id: columnaPers
                            width: parent.width
                            spacing: 10

                            TituloSeccion { text: ventana.textos.modoEdicionBarra }
                            TituloSeccion { text: ventana.textos.barraPosicion }
                            RowLayout {
                                Layout.fillWidth: true; spacing: 8
                                Opcion {
                                    etiqueta: ventana.textos.arriba
                                    activa: ventana.barraPosicion === "arriba"
                                    onElegida: { ventana.barraPosicion = "arriba"; ventana.guardar() }
                                }
                                Opcion {
                                    etiqueta: ventana.textos.abajo
                                    activa: ventana.barraPosicion === "abajo"
                                    onElegida: { ventana.barraPosicion = "abajo"; ventana.guardar() }
                                }
                                Opcion {
                                    etiqueta: ventana.textos.central
                                    activa: ventana.barraPosicion === "central"
                                    onElegida: { ventana.barraPosicion = "central"; ventana.guardar() }
                                }
                            }
                            RowLayout {
                                Layout.fillWidth: true; spacing: 8
                                Opcion {
                                    etiqueta: ventana.textos.izquierda
                                    activa: ventana.barraPosicion === "izquierda"
                                    onElegida: { ventana.barraPosicion = "izquierda"; ventana.guardar() }
                                }
                                Opcion {
                                    etiqueta: ventana.textos.derecha
                                    activa: ventana.barraPosicion === "derecha"
                                    onElegida: { ventana.barraPosicion = "derecha"; ventana.guardar() }
                                }
                            }
                            RowLayout {
                                Layout.fillWidth: true
                                Text {
                                    text: ventana.textos.barraTransparencia
                                          + ": " + (100 - ventana.barraOpacidad) + "%"
                                    color: Theme.texto
                                    font { family: Theme.fuente; pixelSize: 13 }
                                    Layout.fillWidth: true
                                }
                            }
                            Deslizador {
                                valor: 100 - ventana.barraOpacidad
                                onFijado: pct => {
                                    ventana.barraOpacidad = 100 - pct
                                    ventana.guardar()
                                }
                            }
                            TituloSeccion { text: ventana.textos.barraColorFondo }
                            RowLayout {
                                Layout.fillWidth: true; spacing: 8
                                Opcion {
                                    etiqueta: ventana.textos.colorTema
                                    activa: ventana.barraColor === "tema"
                                    onElegida: { ventana.barraColor = "tema"; ventana.guardar() }
                                }
                                Opcion {
                                    etiqueta: ventana.textos.colorTransparente
                                    activa: ventana.barraColor === "transparente"
                                    onElegida: { ventana.barraColor = "transparente"; ventana.guardar() }
                                }
                                Opcion {
                                    etiqueta: ventana.textos.colorRosa
                                    activa: ventana.barraColor === "#ff5fa2"
                                    onElegida: { ventana.barraColor = "#ff5fa2"; ventana.guardar() }
                                }
                                Opcion {
                                    etiqueta: ventana.textos.colorVioleta
                                    activa: ventana.barraColor === "#9b5cff"
                                    onElegida: { ventana.barraColor = "#9b5cff"; ventana.guardar() }
                                }
                                Opcion {
                                    etiqueta: ventana.textos.colorAzul
                                    activa: ventana.barraColor === "#3a86ff"
                                    onElegida: { ventana.barraColor = "#3a86ff"; ventana.guardar() }
                                }
                            }
                            RowLayout {
                                Layout.fillWidth: true; spacing: 8
                                Opcion {
                                    etiqueta: ventana.textos.colorVerde
                                    activa: ventana.barraColor === "#2ec4b6"
                                    onElegida: { ventana.barraColor = "#2ec4b6"; ventana.guardar() }
                                }
                                Opcion {
                                    etiqueta: ventana.textos.colorNegro
                                    activa: ventana.barraColor === "#111111"
                                    onElegida: { ventana.barraColor = "#111111"; ventana.guardar() }
                                }
                                Opcion {
                                    etiqueta: ventana.textos.colorBlanco
                                    activa: ventana.barraColor === "#f5f5f5"
                                    onElegida: { ventana.barraColor = "#f5f5f5"; ventana.guardar() }
                                }
                            }
                            TituloSeccion { text: ventana.textos.barraColorAcento }
                            RowLayout {
                                Layout.fillWidth: true; spacing: 8
                                Opcion {
                                    etiqueta: ventana.textos.colorTema
                                    activa: ventana.barraAcento === "tema"
                                    onElegida: { ventana.barraAcento = "tema"; ventana.guardar() }
                                }
                                Opcion {
                                    etiqueta: ventana.textos.colorRosa
                                    activa: ventana.barraAcento === "#ff5fa2"
                                    onElegida: { ventana.barraAcento = "#ff5fa2"; ventana.guardar() }
                                }
                                Opcion {
                                    etiqueta: ventana.textos.colorVioleta
                                    activa: ventana.barraAcento === "#9b5cff"
                                    onElegida: { ventana.barraAcento = "#9b5cff"; ventana.guardar() }
                                }
                            }
                            RowLayout {
                                Layout.fillWidth: true; spacing: 8
                                Opcion {
                                    etiqueta: ventana.textos.colorAzul
                                    activa: ventana.barraAcento === "#3a86ff"
                                    onElegida: { ventana.barraAcento = "#3a86ff"; ventana.guardar() }
                                }
                                Opcion {
                                    etiqueta: ventana.textos.colorVerde
                                    activa: ventana.barraAcento === "#2ec4b6"
                                    onElegida: { ventana.barraAcento = "#2ec4b6"; ventana.guardar() }
                                }
                                Opcion {
                                    etiqueta: ventana.textos.colorDorado
                                    activa: ventana.barraAcento === "#f5b942"
                                    onElegida: { ventana.barraAcento = "#f5b942"; ventana.guardar() }
                                }
                            }
                            Nota { text: ventana.textos.notaBarra }

                            TituloSeccion { text: ventana.textos.barraSuperior }
                            FilaInterruptor {
                                etiqueta: ventana.textos.iconoLogo
                                encendido: ventana.barraLogo
                                onAlternado: { ventana.barraLogo = !ventana.barraLogo; ventana.guardar() }
                            }
                            FilaInterruptor {
                                etiqueta: ventana.textos.iconoEscritorios
                                encendido: ventana.barraEscritorios
                                onAlternado: { ventana.barraEscritorios = !ventana.barraEscritorios; ventana.guardar() }
                            }
                            FilaInterruptor {
                                etiqueta: ventana.textos.iconoClima
                                encendido: ventana.barraClima
                                onAlternado: { ventana.barraClima = !ventana.barraClima; ventana.guardar() }
                            }
                            FilaInterruptor {
                                etiqueta: ventana.textos.iconoReloj
                                encendido: ventana.barraReloj
                                onAlternado: { ventana.barraReloj = !ventana.barraReloj; ventana.guardar() }
                            }
                            FilaInterruptor {
                                etiqueta: ventana.textos.wifi
                                encendido: ventana.barraWifi
                                onAlternado: { ventana.barraWifi = !ventana.barraWifi; ventana.guardar() }
                            }
                            FilaInterruptor {
                                etiqueta: ventana.textos.bluetooth
                                encendido: ventana.barraBluetooth
                                onAlternado: { ventana.barraBluetooth = !ventana.barraBluetooth; ventana.guardar() }
                            }
                            FilaInterruptor {
                                etiqueta: ventana.textos.volumen
                                encendido: ventana.barraVolumen
                                onAlternado: { ventana.barraVolumen = !ventana.barraVolumen; ventana.guardar() }
                            }
                            FilaInterruptor {
                                etiqueta: ventana.textos.brillo
                                encendido: ventana.barraBrillo
                                onAlternado: { ventana.barraBrillo = !ventana.barraBrillo; ventana.guardar() }
                            }
                            FilaInterruptor {
                                etiqueta: ventana.textos.bateria
                                encendido: ventana.barraBateria
                                onAlternado: { ventana.barraBateria = !ventana.barraBateria; ventana.guardar() }
                            }
                            FilaInterruptor {
                                etiqueta: ventana.textos.actualizaciones
                                encendido: ventana.barraActualizaciones
                                onAlternado: { ventana.barraActualizaciones = !ventana.barraActualizaciones; ventana.guardar() }
                            }
                            FilaInterruptor {
                                etiqueta: ventana.textos.cortafuegos
                                encendido: ventana.barraCortafuegos
                                onAlternado: { ventana.barraCortafuegos = !ventana.barraCortafuegos; ventana.guardar() }
                            }
                            FilaInterruptor {
                                etiqueta: ventana.textos.titulo
                                encendido: ventana.barraAjustes
                                onAlternado: { ventana.barraAjustes = !ventana.barraAjustes; ventana.guardar() }
                            }
                            FilaInterruptor {
                                etiqueta: ventana.textos.iconoSesion
                                encendido: ventana.barraSesion
                                onAlternado: { ventana.barraSesion = !ventana.barraSesion; ventana.guardar() }
                            }
                            FilaInterruptor {
                                etiqueta: ventana.textos.barraEtiquetas
                                encendido: ventana.barraEtiquetas
                                onAlternado: { ventana.barraEtiquetas = !ventana.barraEtiquetas; ventana.guardar() }
                            }
                            FilaInterruptor {
                                etiqueta: ventana.textos.reloj24
                                encendido: ventana.reloj24h
                                onAlternado: { ventana.reloj24h = !ventana.reloj24h; ventana.guardar() }
                            }
                            TituloSeccion { text: ventana.textos.barraTamano }
                            RowLayout {
                                Layout.fillWidth: true; spacing: 8
                                Opcion {
                                    etiqueta: ventana.textos.compacta
                                    activa: ventana.barraTamano === "compacta"
                                    onElegida: { ventana.barraTamano = "compacta"; ventana.guardar() }
                                }
                                Opcion {
                                    etiqueta: ventana.textos.normal
                                    activa: ventana.barraTamano === "normal"
                                    onElegida: { ventana.barraTamano = "normal"; ventana.guardar() }
                                }
                                Opcion {
                                    etiqueta: ventana.textos.grande
                                    activa: ventana.barraTamano === "grande"
                                    onElegida: { ventana.barraTamano = "grande"; ventana.guardar() }
                                }
                            }

                            TituloSeccion { text: ventana.textos.ventanas }
                            RowLayout {
                                Layout.fillWidth: true; spacing: 8
                                Opcion {
                                    etiqueta: ventana.textos.flotantes
                                    activa: ventana.ventanasModo === "flotante"
                                    onElegida: {
                                        ventana.ventanasModo = "flotante"
                                        ventana.guardar()
                                        ventana.ejecutarYRefrescar("hyprctl reload")
                                    }
                                }
                                Opcion {
                                    etiqueta: ventana.textos.mosaico
                                    activa: ventana.ventanasModo === "mosaico"
                                    onElegida: {
                                        ventana.ventanasModo = "mosaico"
                                        ventana.guardar()
                                        ventana.ejecutarYRefrescar("hyprctl reload")
                                    }
                                }
                            }
                            Nota { text: ventana.textos.notaVentanas }
                            RowLayout {
                                Layout.fillWidth: true
                                Text {
                                    text: ventana.textos.redondez + ": " + ventana.redondez
                                    color: Theme.texto
                                    font { family: Theme.fuente; pixelSize: 13 }
                                    Layout.fillWidth: true
                                }
                            }
                            Deslizador {
                                valor: Math.round(ventana.redondez * 100 / 28)
                                onFijado: pct => {
                                    ventana.redondez = Math.round(pct * 28 / 100)
                                    ventana.guardar()
                                    ventana.ejecutarYRefrescar(
                                        "hyprctl eval 'hl.config({ decoration = { rounding = "
                                        + ventana.redondez + " } })'")
                                }
                            }

                            TituloSeccion { text: ventana.textos.dockPosicion }
                            RowLayout {
                                Layout.fillWidth: true; spacing: 8
                                Opcion {
                                    etiqueta: ventana.textos.izquierda
                                    activa: ventana.dockPosicion === "izquierda"
                                    onElegida: { ventana.dockPosicion = "izquierda"; ventana.guardar() }
                                }
                                Opcion {
                                    etiqueta: ventana.textos.derecha
                                    activa: ventana.dockPosicion === "derecha"
                                    onElegida: { ventana.dockPosicion = "derecha"; ventana.guardar() }
                                }
                            }
                            FilaInterruptor {
                                etiqueta: ventana.textos.magnificacion
                                encendido: ventana.dockMagnificacion
                                onAlternado: {
                                    ventana.dockMagnificacion = !ventana.dockMagnificacion
                                    ventana.guardar()
                                }
                            }
                            FilaInterruptor {
                                etiqueta: ventana.textos.dockOcultado
                                encendido: ventana.dockOcultadoInteligente
                                onAlternado: {
                                    ventana.dockOcultadoInteligente = !ventana.dockOcultadoInteligente
                                    ventana.guardar()
                                }
                            }
                            Nota { text: ventana.textos.notaDock }
                        }
                    }

                    // Red
                    ColumnLayout {
                        anchors.fill: parent; spacing: 10
                        visible: ventana.seccion === "red"
                        RowLayout {
                            Layout.fillWidth: true
                            Text {
                                text: "󰖩 " + ventana.textos.wifi
                                color: Theme.texto
                                font { family: Theme.fuente; pixelSize: 14; bold: true }
                                Layout.fillWidth: true
                            }
                            Interruptor {
                                encendido: ventana.wifiEncendido
                                onAlternado: ventana.ejecutarYRefrescar(
                                    "nmcli radio wifi " + (ventana.wifiEncendido ? "off" : "on"))
                            }
                        }
                        Repeater {
                            model: ventana.wifiEncendido ? ventana.redes : []
                            Rectangle {
                                required property var modelData
                                Layout.fillWidth: true; height: 36; radius: 10
                                color: ratonRed.containsMouse ? Theme.borde : "transparent"
                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: 10; anchors.rightMargin: 10
                                    Text {
                                        text: (modelData.activa ? "● " : "○ ") + modelData.ssid
                                        color: modelData.activa ? Theme.acentoSuave : Theme.texto
                                        font { family: Theme.fuente; pixelSize: 12 }
                                        elide: Text.ElideRight
                                        Layout.fillWidth: true
                                    }
                                    Text {
                                        text: modelData.senal + "%"
                                        color: Theme.textoSuave
                                        font { family: Theme.fuente; pixelSize: 11 }
                                    }
                                }
                                MouseArea {
                                    id: ratonRed
                                    anchors.fill: parent; hoverEnabled: true
                                    onClicked: {
                                        ventana.redSeleccionada =
                                            ventana.redSeleccionada === modelData.ssid
                                            ? "" : modelData.ssid
                                        ventana.estadoWifi = ""
                                    }
                                }
                            }
                        }
                        ColumnLayout {
                            Layout.fillWidth: true; spacing: 8
                            visible: ventana.wifiEncendido && ventana.redSeleccionada !== ""
                            Text {
                                text: ventana.textos.claveWifi + ventana.redSeleccionada
                                color: Theme.texto
                                font { family: Theme.fuente; pixelSize: 12; bold: true }
                                elide: Text.ElideRight; Layout.fillWidth: true
                            }
                            RowLayout {
                                Layout.fillWidth: true; spacing: 8
                                Rectangle {
                                    Layout.fillWidth: true; height: 38; radius: 10
                                    color: Theme.panelSolido
                                    border.color: Theme.borde; border.width: 1
                                    TextInput {
                                        id: claveWifiAjustes
                                        anchors.fill: parent
                                        anchors.leftMargin: 10; anchors.rightMargin: 10
                                        verticalAlignment: TextInput.AlignVCenter
                                        echoMode: TextInput.Password
                                        color: Theme.texto
                                        font { family: Theme.fuente; pixelSize: 13 }
                                        clip: true
                                        onAccepted: ventana.conectarWifi(text)
                                    }
                                    Text {
                                        visible: claveWifiAjustes.text === ""
                                        anchors.verticalCenter: parent.verticalCenter
                                        anchors.left: parent.left; anchors.leftMargin: 10
                                        text: ventana.textos.escribeClave
                                        color: Theme.textoSuave
                                        font { family: Theme.fuente; pixelSize: 12 }
                                    }
                                }
                                Rectangle {
                                    width: 104; height: 38; radius: 10
                                    color: ventana.conectandoWifi ? Theme.borde : Theme.acento2
                                    Text {
                                        anchors.centerIn: parent
                                        text: ventana.conectandoWifi
                                              ? ventana.textos.conectando
                                              : ventana.textos.conectar
                                        color: Theme.texto
                                        font { family: Theme.fuente; pixelSize: 12; bold: true }
                                    }
                                    MouseArea {
                                        anchors.fill: parent
                                        enabled: !ventana.conectandoWifi
                                        onClicked: ventana.conectarWifi(claveWifiAjustes.text)
                                    }
                                }
                            }
                            Text {
                                visible: ventana.estadoWifi !== ""
                                text: ventana.estadoWifi
                                color: Theme.textoSuave
                                wrapMode: Text.Wrap; Layout.fillWidth: true
                                font { family: Theme.fuente; pixelSize: 11 }
                            }
                        }
                        Nota {
                            visible: ventana.wifiEncendido && ventana.redes.length === 0
                            text: ventana.textos.buscando
                        }
                        RowLayout {
                            Layout.fillWidth: true
                            Text {
                                text: "󰂯 " + ventana.textos.bluetooth
                                color: Theme.texto
                                font { family: Theme.fuente; pixelSize: 14; bold: true }
                                Layout.fillWidth: true
                            }
                            Interruptor {
                                encendido: ventana.btEncendido
                                onAlternado: ventana.ejecutarYRefrescar(
                                    "bluetoothctl power " + (ventana.btEncendido ? "off" : "on"))
                            }
                        }
                        Rectangle {
                            visible: ventana.btEncendido
                            Layout.fillWidth: true; height: 38; radius: 10
                            color: ventana.buscandoBt ? Theme.borde : Theme.acento2
                            Text {
                                anchors.centerIn: parent
                                text: ventana.buscandoBt
                                      ? ventana.textos.buscandoBt.split("…")[0] + "…"
                                      : ventana.textos.buscarBt
                                color: Theme.texto
                                font { family: Theme.fuente; pixelSize: 12; bold: true }
                            }
                            MouseArea {
                                anchors.fill: parent
                                enabled: !ventana.buscandoBt
                                onClicked: ventana.buscarBt()
                            }
                        }
                        Repeater {
                            model: ventana.btEncendido ? ventana.dispositivosBt : []
                            Rectangle {
                                required property var modelData
                                Layout.fillWidth: true; height: 40; radius: 10
                                color: ratonBt.containsMouse ? Theme.borde : "transparent"
                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: 10; anchors.rightMargin: 10
                                    spacing: 8
                                    Text {
                                        text: (modelData.conectado ? "● " : "○ ") + modelData.nombre
                                        color: modelData.conectado ? Theme.acentoSuave : Theme.texto
                                        font { family: Theme.fuente; pixelSize: 12 }
                                        elide: Text.ElideRight
                                        Layout.fillWidth: true
                                    }
                                    Text {
                                        text: ventana.btEnCurso === modelData.mac ? "…"
                                            : modelData.conectado ? ventana.textos.btConectado
                                            : modelData.emparejado ? ventana.textos.btEmparejado
                                            : ventana.textos.btNuevo
                                        color: Theme.textoSuave
                                        font { family: Theme.fuente; pixelSize: 10 }
                                    }
                                }
                                MouseArea {
                                    id: ratonBt
                                    anchors.fill: parent; hoverEnabled: true
                                    enabled: ventana.btEnCurso === ""
                                    onClicked: ventana.tocarBt(modelData)
                                }
                            }
                        }
                        Nota {
                            visible: ventana.btEncendido && ventana.estadoBt !== ""
                            text: ventana.estadoBt
                        }
                        Nota {
                            visible: ventana.btEncendido && ventana.dispositivosBt.length === 0
                                  && ventana.estadoBt === ""
                            text: ventana.textos.sinBt
                        }
                        Item { Layout.fillHeight: true }
                    }

                    // Sonido
                    ColumnLayout {
                        anchors.fill: parent; spacing: 12
                        visible: ventana.seccion === "sonido"
                        TituloSeccion { text: ventana.textos.volumen }
                        RowLayout {
                            Layout.fillWidth: true; spacing: 10
                            Text {
                                text: ventana.silencio ? "󰖁" : "󰕾"
                                color: Theme.acentoSuave
                                font { family: Theme.fuente; pixelSize: 20 }
                                MouseArea {
                                    anchors.fill: parent
                                    onClicked: ventana.ejecutarYRefrescar(
                                        "wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle")
                                }
                            }
                            Deslizador {
                                valor: ventana.volumen
                                disponible: ventana.volumen >= 0
                                onFijado: pct => Quickshell.execDetached(
                                    ["wpctl", "set-volume", "@DEFAULT_AUDIO_SINK@", pct + "%"])
                            }
                            Text {
                                text: ventana.volumen >= 0 ? ventana.volumen + "%" : "--"
                                color: Theme.texto
                                font { family: Theme.fuente; pixelSize: 12 }
                            }
                        }
                        TituloSeccion {
                            text: ventana.textos.salida
                            visible: ventana.salidas.length > 0
                        }
                        Repeater {
                            model: ventana.salidas
                            Opcion {
                                required property var modelData
                                etiqueta: (modelData.activa ? "● " : "○ ") + modelData.nombre
                                activa: modelData.activa
                                onElegida: ventana.ejecutarYRefrescar(
                                    "wpctl set-default " + modelData.id)
                            }
                        }
                        Nota {
                            visible: ventana.salidas.length === 0
                            text: ventana.textos.noDisponible
                        }
                        TituloSeccion { text: ventana.textos.driversAudio }
                        Nota {
                            visible: ventana.audioInfo !== ""
                            text: ventana.audioInfo
                        }
                        Nota { text: ventana.textos.notaAudio }
                        RowLayout {
                            Layout.fillWidth: true; spacing: 8
                            Opcion {
                                etiqueta: ventana.textos.probarSonido
                                onElegida: ventana.probarSonido()
                            }
                            Opcion {
                                etiqueta: ventana.textos.repararAudio
                                onElegida: ventana.repararAudio()
                            }
                        }
                        Opcion {
                            etiqueta: ventana.instalandoDrivers
                                ? ventana.textos.instalandoDrivers
                                : ventana.textos.instalarDrivers
                            onElegida: ventana.instalarDriversAudio()
                        }
                        Nota {
                            visible: ventana.estadoAudio !== ""
                            text: ventana.estadoAudio
                        }
                        Item { Layout.fillHeight: true }
                    }

                    // Pantalla
                    ColumnLayout {
                        anchors.fill: parent; spacing: 12
                        visible: ventana.seccion === "pantalla"
                        Nota {
                            visible: ventana.monitorInfo !== ""
                            text: ventana.monitorInfo
                        }
                        TituloSeccion {
                            text: ventana.textos.brillo
                            visible: ventana.brillo >= 0
                        }
                        RowLayout {
                            Layout.fillWidth: true; spacing: 10
                            visible: ventana.brillo >= 0
                            Text {
                                text: "󰃠"
                                color: Theme.acentoSuave
                                font { family: Theme.fuente; pixelSize: 20 }
                            }
                            Deslizador {
                                valor: ventana.brillo
                                onFijado: pct => Quickshell.execDetached(
                                    ["brightnessctl", "set", Math.max(1, pct) + "%"])
                            }
                            Text {
                                text: ventana.brillo + "%"
                                color: Theme.texto
                                font { family: Theme.fuente; pixelSize: 12 }
                            }
                        }
                        Nota {
                            visible: ventana.brillo < 0
                            text: ventana.textos.brillo + ": " + ventana.textos.noDisponible
                        }
                        TituloSeccion { text: ventana.textos.escala }
                        RowLayout {
                            Layout.fillWidth: true; spacing: 8
                            Repeater {
                                model: ["1", "1.25", "1.5"]
                                Opcion {
                                    required property var modelData
                                    etiqueta: modelData + "×"
                                    onElegida: ventana.ejecutarYRefrescar(
                                        "hyprctl eval 'hl.monitor({ output = \"\", mode = \"preferred\", position = \"auto\", scale = "
                                        + modelData + " })'")
                                }
                            }
                        }
                        Opcion {
                            etiqueta: ventana.textos.resolucionAuto
                            onElegida: ventana.ejecutarYRefrescar(
                                "hyprctl eval 'hl.monitor({ output = \"\", mode = \"preferred\", position = \"auto\", scale = 1 })'")
                        }
                        Item { Layout.fillHeight: true }
                    }

                    // Energia
                    ColumnLayout {
                        anchors.fill: parent; spacing: 12
                        visible: ventana.seccion === "energia"
                        RowLayout {
                            Layout.fillWidth: true
                            visible: ventana.bateria !== ""
                            Text {
                                text: "󰁹 " + ventana.textos.bateria + ": " + ventana.bateria
                                color: Theme.texto
                                font { family: Theme.fuente; pixelSize: 14 }
                            }
                        }
                        Nota {
                            visible: ventana.bateria === ""
                            text: ventana.textos.bateria + ": " + ventana.textos.noDisponible
                        }
                        TituloSeccion {
                            text: ventana.textos.perfil
                            visible: ventana.perfilEnergia !== ""
                        }
                        RowLayout {
                            Layout.fillWidth: true; spacing: 8
                            visible: ventana.perfilEnergia !== ""
                            Repeater {
                                model: [
                                    { id: "power-saver", etiqueta: ventana.textos.ahorro },
                                    { id: "balanced",    etiqueta: ventana.textos.equilibrado },
                                    { id: "performance", etiqueta: ventana.textos.rendimiento }
                                ]
                                Opcion {
                                    required property var modelData
                                    etiqueta: modelData.etiqueta
                                    activa: ventana.perfilEnergia === modelData.id
                                    onElegida: ventana.ejecutarYRefrescar(
                                        "powerprofilesctl set " + modelData.id)
                                }
                            }
                        }
                        Nota {
                            visible: ventana.perfilEnergia === ""
                            text: ventana.textos.perfil + ": " + ventana.textos.noDisponible
                        }
                        Item { Layout.fillHeight: true }
                    }

                    // Teclado e idioma
                    ColumnLayout {
                        anchors.fill: parent; spacing: 12
                        visible: ventana.seccion === "teclado"
                        TituloSeccion { text: ventana.textos.distribucion }
                        RowLayout {
                            Layout.fillWidth: true; spacing: 8
                            Repeater {
                                model: [
                                    { id: "es", etiqueta: "Español" },
                                    { id: "pt", etiqueta: "Português" },
                                    { id: "us", etiqueta: "English (US)" }
                                ]
                                Opcion {
                                    required property var modelData
                                    etiqueta: modelData.etiqueta
                                    activa: ventana.tecladoElegido === modelData.id
                                    onElegida: {
                                        ventana.tecladoElegido = modelData.id
                                        ventana.guardar()
                                        // Elegida primero; las tres siguen
                                        // disponibles con Alt+Shift.
                                        var resto = ["es", "pt", "us"]
                                            .filter(x => x !== modelData.id).join(",")
                                        ventana.ejecutarYRefrescar(
                                            "hyprctl eval 'hl.config({ input = { kb_layout = \""
                                            + modelData.id + "," + resto + "\" } })'")
                                    }
                                }
                            }
                        }
                        Nota {
                            visible: ventana.tecladoActivo !== ""
                            text: ventana.textos.distribucionActual + ventana.tecladoActivo
                        }
                        Nota { text: ventana.textos.notaTeclado }
                        TituloSeccion { text: ventana.textos.idiomaInterfaz }
                        RowLayout {
                            Layout.fillWidth: true; spacing: 8
                            Repeater {
                                model: [
                                    { id: "es", etiqueta: "Español" },
                                    { id: "pt", etiqueta: "Português" },
                                    { id: "en", etiqueta: "English" }
                                ]
                                Opcion {
                                    required property var modelData
                                    etiqueta: modelData.etiqueta
                                    activa: ventana.idioma === modelData.id
                                    onElegida: {
                                        ventana.idiomaPref = modelData.id
                                        ventana.guardar()
                                    }
                                }
                            }
                        }
                        Nota { text: ventana.textos.notaIdioma }
                        Item { Layout.fillHeight: true }
                    }

                    // Modo Juego
                    ColumnLayout {
                        anchors.fill: parent; spacing: 12
                        visible: ventana.seccion === "juego"
                        RowLayout {
                            Layout.fillWidth: true
                            Text {
                                text: "󰊗 " + ventana.textos.modoJuego
                                color: Theme.texto
                                font { family: Theme.fuente; pixelSize: 16; bold: true }
                                Layout.fillWidth: true
                            }
                            Interruptor {
                                encendido: ventana.modoJuego
                                onAlternado: ventana.ejecutarYRefrescar(
                                    "bash ~/.config/hypr/modo-juego.sh")
                            }
                        }
                        Nota { text: ventana.textos.modoJuegoDesc }
                        Item { Layout.fillHeight: true }
                    }

                    // Sistema: accesos a pantallas existentes
                    ColumnLayout {
                        anchors.fill: parent; spacing: 12
                        visible: ventana.seccion === "sistema"
                        Rectangle {
                            Layout.fillWidth: true; height: 76; radius: 12
                            color: Theme.panelSolido
                            border.color: ratonAct.containsMouse ? Theme.acento1 : Theme.borde
                            border.width: 1
                            ColumnLayout {
                                anchors.fill: parent; anchors.margins: 14; spacing: 4
                                Text {
                                    text: "󰚰 " + ventana.textos.actualizaciones
                                    color: Theme.texto
                                    font { family: Theme.fuente; pixelSize: 15; bold: true }
                                }
                                Text {
                                    text: ventana.textos.actualizacionesDesc
                                    color: Theme.textoSuave
                                    font { family: Theme.fuente; pixelSize: 12 }
                                }
                            }
                            MouseArea {
                                id: ratonAct
                                anchors.fill: parent; hoverEnabled: true
                                onClicked: { ventana.cerrar(); ventana.actualizacionesClicked() }
                            }
                        }
                        Rectangle {
                            Layout.fillWidth: true; height: 76; radius: 12
                            color: Theme.panelSolido
                            border.color: ratonFw.containsMouse ? Theme.acento1 : Theme.borde
                            border.width: 1
                            ColumnLayout {
                                anchors.fill: parent; anchors.margins: 14; spacing: 4
                                Text {
                                    text: "󰒃 " + ventana.textos.cortafuegos
                                    color: Theme.texto
                                    font { family: Theme.fuente; pixelSize: 15; bold: true }
                                }
                                Text {
                                    text: ventana.textos.cortafuegosDesc
                                    color: Theme.textoSuave
                                    font { family: Theme.fuente; pixelSize: 12 }
                                }
                            }
                            MouseArea {
                                id: ratonFw
                                anchors.fill: parent; hoverEnabled: true
                                onClicked: { ventana.cerrar(); ventana.cortafuegosClicked() }
                            }
                        }
                        Rectangle {
                            Layout.fillWidth: true; height: 76; radius: 12
                            color: Theme.panelSolido
                            border.color: ratonDash.containsMouse ? Theme.acento1 : Theme.borde
                            border.width: 1
                            ColumnLayout {
                                anchors.fill: parent; anchors.margins: 14; spacing: 4
                                Text {
                                    text: "󰕮 " + ventana.textos.dashboard
                                    color: Theme.texto
                                    font { family: Theme.fuente; pixelSize: 15; bold: true }
                                }
                                Text {
                                    text: ventana.textos.dashboardDesc
                                    color: Theme.textoSuave
                                    font { family: Theme.fuente; pixelSize: 12 }
                                }
                            }
                            MouseArea {
                                id: ratonDash
                                anchors.fill: parent; hoverEnabled: true
                                onClicked: { ventana.cerrar(); ventana.dashboardClicked() }
                            }
                        }
                        Item { Layout.fillHeight: true }
                    }

                    // Acerca de: solo datos reales leidos del equipo
                    ColumnLayout {
                        anchors.fill: parent; spacing: 10
                        visible: ventana.seccion === "acerca"
                        Image {
                            source: Qt.resolvedUrl("logo-selene-os.png")
                            sourceClipRect: Qt.rect(90, 95, 330, 220)
                            fillMode: Image.PreserveAspectFit
                            Layout.preferredWidth: 220
                            Layout.preferredHeight: 110
                        }
                        Text {
                            text: "Selene OS"
                            color: Theme.texto
                            font { family: Theme.fuente; pixelSize: 26; bold: true }
                        }
                        Text {
                            text: "gamer · ligera · hermosa"
                            color: Theme.acentoSuave
                            font { family: Theme.fuente; pixelSize: 14 }
                        }
                        Nota {
                            visible: ventana.kernel !== ""
                            text: ventana.textos.kernel + ": " + ventana.kernel
                        }
                        Nota {
                            visible: ventana.ramTotal !== ""
                            text: ventana.textos.ram + ": " + ventana.ramTotal + " MB ("
                                  + ventana.ramDisponible + " MB "
                                  + ventana.textos.ramLibre + ")"
                        }
                        Nota {
                            visible: ventana.procesador !== ""
                            text: ventana.textos.procesador + ": " + ventana.procesador
                        }
                        Nota {
                            visible: ventana.temaActual !== ""
                            text: ventana.textos.tema + ": " + ventana.temaActual
                        }
                        Item { Layout.fillHeight: true }
                    }
                }
                }
            }
        }
    }
}
