#!/usr/bin/env bash
# Fondo de pantalla Selene: estatico con swaybg, animado con mpvpaper.
# Uso: selene-fondo.sh [aplicar|animado|estatico] [archivo]
# - aplicar:  aplica lo guardado en ~/.config/selene/fondo-actual
# - animado:  elige el primer video de ~/.config/selene/wallpapers/
#             (o el archivo dado) y lo deja como fondo animado
# - estatico: vuelve al fondo estatico guardado o selene.png
# En Modo Juego nunca corre mpvpaper: se muestra el estatico (FPS primero).
set -u
DIR="${XDG_CONFIG_HOME:-$HOME/.config}/selene"
WALL="$DIR/wallpapers"
ACTUAL="$DIR/fondo-actual"
ESTADO_JUEGO="${XDG_RUNTIME_DIR:-/tmp}/selene-modo-juego"
mkdir -p "$WALL"

es_video() { case "$1" in *.mp4|*.webm|*.mkv|*.mov) return 0;; *) return 1;; esac; }

parar() { pkill -x mpvpaper 2>/dev/null; pkill -x swaybg 2>/dev/null; sleep 0.2; }

mostrar_estatico() {
    local f="$1"
    [ -f "$f" ] || f="$WALL/selene.png"
    parar
    nohup swaybg -i "$f" -m fill >/dev/null 2>&1 &
}

mostrar_animado() {
    local f="$1"
    if [ -f "$ESTADO_JUEGO" ] || ! command -v mpvpaper >/dev/null 2>&1; then
        # Sin mpvpaper o en Modo Juego: estatico, nunca pantalla negra.
        mostrar_estatico "$WALL/selene.png"
        return 0
    fi
    parar
    # no-audio + loop: fondo vivo sin sonido y sin gastar de mas.
    nohup mpvpaper -o "no-audio loop" '*' "$f" >/dev/null 2>&1 &
}

aplicar() {
    local f=""
    [ -f "$ACTUAL" ] && f="$(cat "$ACTUAL")"
    if [ -n "$f" ] && [ -f "$f" ] && es_video "$f"; then
        mostrar_animado "$f"
    else
        mostrar_estatico "$f"
    fi
}

case "${1:-aplicar}" in
    aplicar) aplicar ;;
    animado)
        f="${2:-}"
        if [ -z "$f" ]; then
            f="$(ls "$WALL"/*.mp4 "$WALL"/*.webm "$WALL"/*.mkv "$WALL"/*.mov 2>/dev/null | head -n1)"
        fi
        if [ -z "$f" ] || [ ! -f "$f" ]; then
            notify-send "Selene OS" "Pon un video en ~/.config/selene/wallpapers/ y vuelve a tocar Fondo animado" 2>/dev/null
            exit 1
        fi
        printf '%s\n' "$f" > "$ACTUAL"
        mostrar_animado "$f"
        ;;
    estatico)
        f="${2:-$WALL/selene.png}"
        printf '%s\n' "$f" > "$ACTUAL"
        mostrar_estatico "$f"
        ;;
    *) echo "Uso: selene-fondo.sh [aplicar|animado|estatico] [archivo]"; exit 2 ;;
esac
