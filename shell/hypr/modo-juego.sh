#!/usr/bin/env bash
# Modo Juego Selene completo: ningun efecto cuesta FPS.
# SUPER+G alterna. Tambien: modo-juego.sh --on | --off | --estado
# Apaga: blur, sombras, animaciones, opacidad de inactivas, cava
# (Visualizador) y fondo animado mpvpaper (queda el estatico).
# Al salir restaura todo, incluido el fondo animado si estaba elegido.
# GameMode de Feral es por juego: en Steam usa gamemoderun %command%
# en las opciones de lanzamiento; no se puede "activar global".
set -u
ESTADO="${XDG_RUNTIME_DIR:-/tmp}/selene-modo-juego"
FONDO="$HOME/.config/hypr/selene-fondo.sh"
# Auto-reparacion: los packs visuales llegan sin +x (v3.26).
chmod +x "$HOME/.config/hypr/modo-juego.sh" "$FONDO" \
    "$HOME/.config/selene/theme/cambiar-tema.sh" 2>/dev/null || true

activar() {
    touch "$ESTADO"
    hyprctl eval 'hl.config({ decoration = { blur = { enabled = false }, shadow = { enabled = false }, inactive_opacity = 1.0 }, animations = { enabled = false } })' >/dev/null 2>&1
    # cava y mpvpaper fuera: son los dos gastos constantes.
    # Solo el cava de Selene (config propia), nunca uno del usuario;
    # el supervisor selene-cava.sh tambien lo apaga al ver ESTADO.
    pkill -f 'cava -p .*/selene-cava\.conf' 2>/dev/null
    pkill -f '/tmp/selene-cava\.conf' 2>/dev/null
    [ -f "$FONDO" ] && bash "$FONDO" aplicar
    notify-send "Selene OS" "Modo Juego: efectos apagados, FPS primero" 2>/dev/null
}

desactivar() {
    rm -f "$ESTADO"
    hyprctl eval 'hl.config({ decoration = { blur = { enabled = true }, shadow = { enabled = true }, inactive_opacity = 1.0 }, animations = { enabled = true } })' >/dev/null 2>&1
    # Visualizador relanza cava solo al ver que ya no hay Modo Juego;
    # el fondo vuelve a animado si estaba elegido.
    [ -f "$FONDO" ] && bash "$FONDO" aplicar
    notify-send "Selene OS" "Modo normal: efectos visuales activados" 2>/dev/null
}

case "${1:-alternar}" in
    --on)  [ -f "$ESTADO" ] || activar ;;
    --off) [ -f "$ESTADO" ] && desactivar ;;
    --estado) [ -f "$ESTADO" ] && echo 1 || echo 0 ;;
    alternar) if [ -f "$ESTADO" ]; then desactivar; else activar; fi ;;
    *) echo "Uso: modo-juego.sh [--on|--off|--estado]"; exit 2 ;;
esac
