-- Selene OS - Hyprland v0.1 (pack visual de Rayo, convertido a Lua para Hyprland 0.57)
-- Gamer primero: todo efecto visual se apaga con Modo Juego (SUPER+G).
hl.monitor({ output = "", mode = "preferred", position = "auto", scale = 1 })
-- Preferencias visuales de Ajustes (~/.config/selene/ajustes.json).
-- Se leen al iniciar sesion y al recargar (hyprctl reload).
local ajustes = ""
do
  local f = io.open(os.getenv("HOME") .. "/.config/selene/ajustes.json", "r")
  if f then ajustes = f:read("*a") or ""; f:close() end
end
local ventanas_mosaico = ajustes:find('"ventanasModo"%s*:%s*"mosaico"') ~= nil
local cristal = ajustes:find('"cristal"%s*:%s*false') == nil
local redondez = tonumber(ajustes:match('"redondez"%s*:%s*(%d+)')) or 14
-- Mouse y puntero (Ajustes > Mouse y puntero, v3.22)
local sensibilidad = tonumber(ajustes:match('"sensibilidad"%s*:%s*(-?[%d%.]+)')) or 0
if sensibilidad < -1 then sensibilidad = -1 end
if sensibilidad > 1 then sensibilidad = 1 end
local aceleracion = ajustes:match('"aceleracion"%s*:%s*"(%a+)"') or "adaptive"
if aceleracion ~= "flat" and aceleracion ~= "adaptive" then aceleracion = "adaptive" end
local scroll_natural = ajustes:find('"scrollNatural"%s*:%s*true') ~= nil
local zurdo = ajustes:find('"zurdo"%s*:%s*true') ~= nil
local cursor_tema = ajustes:match('"cursorTema"%s*:%s*"([%w%._%-]+)"') or "Adwaita"
local cursor_tamano = tonumber(ajustes:match('"cursorTamano"%s*:%s*(%d+)')) or 24
hl.env("XCURSOR_SIZE", tostring(cursor_tamano))
hl.env("XCURSOR_THEME", cursor_tema)
hl.env("HYPRCURSOR_SIZE", tostring(cursor_tamano))
hl.env("HYPRCURSOR_THEME", cursor_tema)
hl.env("QT_QPA_PLATFORMTHEME", "qt6ct")
hl.on("hyprland.start", function()
  hl.exec_cmd("quickshell")
  hl.exec_cmd("/usr/lib/hyprpolkitagent/hyprpolkitagent")
  -- bash explicito: los packs visuales llegan sin permiso de ejecucion (+x)
  hl.exec_cmd("bash " .. os.getenv("HOME") .. "/.config/hypr/selene-fondo.sh aplicar")
end)
hl.config({
  input = {
    kb_layout = "es,pt,us",
    kb_options = "grp:alt_shift_toggle",
    follow_mouse = 1,
    sensitivity = sensibilidad,
    accel_profile = aceleracion,
    natural_scroll = scroll_natural,
    left_handed = zurdo,
    touchpad = { natural_scroll = true },
  },
  general = {
    gaps_in = 6, gaps_out = 12, border_size = 2,
    layout = "dwindle", resize_on_border = true,
    extend_border_grab_area = 15,
  },
  decoration = {
    -- v3.29 rendimiento (CPU 70%, 75-80 C en la Samsung): blur
    -- size 4 / 1 pasada (antes 6/2), ventanas inactivas opacas
    -- (0.96 obligaba a componer translucidez siempre) y sombra
    -- mas corta. El cristal se sigue viendo; Modo Juego apaga todo.
    rounding = redondez, active_opacity = 1.0, inactive_opacity = 1.0,
    blur = { enabled = cristal, size = 4, passes = 1, new_optimizations = true },
    shadow = { enabled = true, range = 8, render_power = 2 },
  },
  animations = { enabled = true },
  cursor = { no_hardware_cursors = true },
  dwindle = { preserve_split = true },
  misc = { disable_hyprland_logo = true, disable_splash_rendering = true },
})
hl.curve("selene", { type = "bezier", points = { {0.25, 0.9}, {0.3, 1.0} } })
hl.animation({ leaf = "windows", enabled = true, speed = 4, bezier = "selene" })
hl.animation({ leaf = "windowsOut", enabled = true, speed = 3, bezier = "selene", style = "popin 80%" })
hl.animation({ leaf = "border", enabled = true, speed = 6, bezier = "default" })
hl.animation({ leaf = "fade", enabled = true, speed = 4, bezier = "default" })
hl.animation({ leaf = "workspaces", enabled = true, speed = 4, bezier = "selene", style = "slide" })
hl.layer_rule({ match = { namespace = "quickshell" }, blur = true, ignore_alpha = 0.2 })
hl.layer_rule({ match = { namespace = "selene-botones-ventana" }, blur = true, ignore_alpha = 0.2 })
-- Ventanas arrastrables (orden Angel 31 dic 2026: las pestanas
-- estaban fijas en mosaico). Por defecto flotantes: se arrastran
-- desde su barra o borde, y con ALT+arrastrar desde cualquier
-- punto. En Ajustes > Personalizacion se puede volver a mosaico.
-- El instalador queda en mosaico para que ocupe su pantalla, y un
-- juego en pantalla completa sigue a pantalla completa.
if not ventanas_mosaico then
  hl.window_rule({ name = "selene-flotantes", match = { class = ".*" }, float = true, center = true })
  hl.window_rule({ name = "selene-instalador", match = { class = "^(calamares|Calamares)$" }, tile = true })
end
-- Arrastrar sin barra de titulo (v3.17): asa junto a los botones
-- de ventana (BotonesVentana.qml), ALT+arrastrar o SUPER+arrastrar
-- desde cualquier punto, borde ancho para redimensionar.
local M = "SUPER"
hl.bind(M .. " + Q", hl.dsp.exec_cmd("kitty"))
hl.bind(M .. " + C", hl.dsp.window.close())
hl.bind(M .. " + M", hl.dsp.exit())
hl.bind(M .. " + E", hl.dsp.exec_cmd("thunar"))
hl.bind(M .. " + V", hl.dsp.window.float({ action = "toggle" }))
hl.bind(M .. " + F", hl.dsp.window.fullscreen())
hl.bind(M .. " + Space", hl.dsp.exec_cmd("wofi --show drun"))
hl.bind(M .. " + L", hl.dsp.exec_cmd("hyprlock"))
hl.bind(M .. " + G", hl.dsp.exec_cmd("bash " .. os.getenv("HOME") .. "/.config/hypr/modo-juego.sh"))
hl.bind(M .. " + T", hl.dsp.exec_cmd("qs ipc call selene temas"))
hl.bind("Print", hl.dsp.exec_cmd("grim -g \"$(slurp)\" - | wl-copy"))
hl.bind(M .. " + P", hl.dsp.window.pseudo())
hl.bind(M .. " + J", hl.dsp.layout("togglesplit"))
hl.bind(M .. " + left", hl.dsp.focus({ direction = "left" }))
hl.bind(M .. " + right", hl.dsp.focus({ direction = "right" }))
hl.bind(M .. " + up", hl.dsp.focus({ direction = "up" }))
hl.bind(M .. " + down", hl.dsp.focus({ direction = "down" }))
for i = 1, 9 do
  hl.bind(M .. " + " .. i, hl.dsp.focus({ workspace = i }))
  hl.bind(M .. " + SHIFT + " .. i, hl.dsp.window.move({ workspace = i }))
end
hl.bind(M .. " + mouse:272", hl.dsp.window.drag(), { mouse = true })
hl.bind(M .. " + mouse:273", hl.dsp.window.resize(), { mouse = true })
hl.bind("ALT + mouse:272", hl.dsp.window.drag(), { mouse = true })
hl.bind("ALT + mouse:273", hl.dsp.window.resize(), { mouse = true })
hl.bind("XF86AudioRaiseVolume", hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%+"), { locked = true, repeating = true })
hl.bind("XF86AudioLowerVolume", hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"), { locked = true, repeating = true })
hl.bind("XF86AudioMute", hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"), { locked = true, repeating = true })
hl.bind("XF86MonBrightnessUp", hl.dsp.exec_cmd("brightnessctl set 5%+"), { locked = true, repeating = true })
hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd("brightnessctl set 5%-"), { locked = true, repeating = true })
-- Colores del tema activo; lo regenera cambiar-tema.sh
dofile(os.getenv("HOME") .. "/.config/hypr/tema.lua")
