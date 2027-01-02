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

error() { notify-send -u critical "Selene OS" "$1" 2>/dev/null; echo "$1" >&2; }

activar() {
    if ! hyprctl eval 'hl.config({ decoration = { blur = { enabled = false }, shadow = { enabled = false }, inactive_opacity = 1.0 }, animations = { enabled = false } })' >/dev/null 2>&1; then
        error "No se pudo activar el Modo Juego: Hyprland no aceptó apagar los efectos."
        return 1
    fi
    touch "$ESTADO"
    # cava y mpvpaper fuera: son los dos gastos constantes.
    # Solo el cava de Selene (config propia), nunca uno del usuario;
    # el supervisor selene-cava.sh tambien lo apaga al ver ESTADO.
    pkill -f 'cava -p .*/selene-cava\.conf' 2>/dev/null
    pkill -f '/tmp/selene-cava\.conf' 2>/dev/null
    if [ -f "$FONDO" ] && ! bash "$FONDO" aplicar; then
        error "Modo Juego activo, pero no se pudo cambiar el fondo a estático."
        return 1
    fi
    notify-send "Selene OS" "Modo Juego: efectos apagados, FPS primero" 2>/dev/null
}

desactivar() {
    # Restaurar el cristal elegido en Ajustes, no forzarlo encendido.
    local cristal=true
    grep -Eq '"cristal"[[:space:]]*:[[:space:]]*false' \
        "$HOME/.config/selene/ajustes.json" 2>/dev/null && cristal=false
    if ! hyprctl eval "hl.config({ decoration = { blur = { enabled = $cristal }, shadow = { enabled = true }, inactive_opacity = 1.0 }, animations = { enabled = true } })" >/dev/null 2>&1; then
        error "No se pudo salir del Modo Juego: Hyprland no aceptó restaurar los efectos."
        return 1
    fi
    rm -f "$ESTADO"
    # Visualizador relanza cava solo al ver que ya no hay Modo Juego;
    # el fondo vuelve a animado si estaba elegido.
    if [ -f "$FONDO" ] && ! bash "$FONDO" aplicar; then
        error "Modo normal activo, pero no se pudo restaurar el fondo."
        return 1
    fi
    notify-send "Selene OS" "Modo normal: efectos visuales activados" 2>/dev/null
}

case "${1:-alternar}" in
    --on)  [ -f "$ESTADO" ] || activar ;;
    --off) [ -f "$ESTADO" ] && desactivar || true ;;
    --estado) [ -f "$ESTADO" ] && echo 1 || echo 0 ;;
    alternar) if [ -f "$ESTADO" ]; then desactivar; else activar; fi ;;
    *) echo "Uso: modo-juego.sh [--on|--off|--estado]"; exit 2 ;;
esac
