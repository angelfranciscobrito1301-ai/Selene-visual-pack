#!/usr/bin/env bash
# Fondo de pantalla Selene: estatico con swaybg, animado con mpvpaper.
# Uso: selene-fondo.sh [aplicar|animado|estatico] [archivo]
# - aplicar:  aplica lo guardado en ~/.config/selene/fondo-actual
#             (autostart de hyprland.lua al entrar a la sesion)
# - animado:  elige el primer video de ~/.config/selene/wallpapers/
#             (o el archivo dado) y lo deja como fondo animado
# - estatico: guarda el archivo dado como fondo y lo muestra
# En Modo Juego nunca corre mpvpaper: se muestra el estatico (FPS primero).
#
# v3.26 (fondo desaparecia al cerrar sesion/reiniciar): el actualizador
# visual extrae los packs sin permiso de ejecucion (+x), asi que el
# autostart que ejecutaba este script directo fallaba en silencio y no
# habia fondo al reentrar. Ahora los llamadores usan "bash ..." y este
# script ademas restaura el +x de los scripts de Selene, repara
# fondo-actual si apunta a algo que ya no existe y reintenta swaybg
# por si al entrar el monitor/Wayland tarda en estar listo.
set -u
DIR="${XDG_CONFIG_HOME:-$HOME/.config}/selene"
WALL="$DIR/wallpapers"
ACTUAL="$DIR/fondo-actual"
ESTADO_JUEGO="${XDG_RUNTIME_DIR:-/tmp}/selene-modo-juego"
mkdir -p "$WALL" "$DIR"

# Auto-reparacion de permisos (ver nota v3.26 arriba).
chmod +x "$HOME/.config/hypr/selene-fondo.sh" \
    "$HOME/.config/hypr/modo-juego.sh" \
    "$HOME/.config/selene/theme/cambiar-tema.sh" 2>/dev/null || true

es_video() { case "$1" in *.mp4|*.webm|*.mkv|*.mov) return 0;; *) return 1;; esac; }

# Imprime la ruta real si el archivo existe; si la ruta guardada ya no
# existe prueba el mismo nombre dentro de wallpapers/. Vacio si nada.
resolver() {
    local f="${1:-}" b
    [ -n "$f" ] || return 0
    case "$f" in "~/"*) f="$HOME/${f#\~/}" ;; esac
    if [ ! -f "$f" ]; then
        b="$(basename "$f")"
        [ -f "$WALL/$b" ] && f="$WALL/$b"
    fi
    [ -f "$f" ] || return 0
    # swaybg no siempre lee SVG: si hay PNG hermano (temas v3.24), ese.
    case "$f" in
        *.svg) [ -f "${f%.svg}.png" ] && f="${f%.svg}.png" ;;
    esac
    printf '%s' "$f"
}

# Primer fondo estatico conocido que exista (nunca pantalla negra).
respaldo() {
    local f
    for f in "$WALL/selene.png" "$WALL/selene.jpg" "$WALL/selene.jpeg"; do
        [ -f "$f" ] && { printf '%s' "$f"; return 0; }
    done
    ls "$WALL"/*.png "$WALL"/*.jpg "$WALL"/*.jpeg "$WALL"/*.webp \
        2>/dev/null | head -n1
}

guardar() { # solo rutas que existen: fondo-actual nunca queda roto
    [ -n "${1:-}" ] && [ -f "$1" ] && printf '%s\n' "$1" > "$ACTUAL"
}

parar() { pkill -x mpvpaper 2>/dev/null; pkill -x swaybg 2>/dev/null; sleep 0.2; }

# mostrar_estatico <archivo> [guardar=1]
# guardar=0 es el reemplazo temporal de Modo Juego / sin mpvpaper:
# no pisa la eleccion guardada (p. ej. un fondo animado).
mostrar_estatico() {
    local f intento=0
    f="$(resolver "${1:-}")"
    [ -n "$f" ] || f="$(respaldo)"
    [ -n "$f" ] || return 1
    [ "${2:-1}" = "1" ] && guardar "$f"
    parar
    while [ "$intento" -lt 5 ]; do
        nohup swaybg -i "$f" -m fill >/dev/null 2>&1 &
        sleep 0.6
        pgrep -x swaybg >/dev/null 2>&1 && return 0
        intento=$((intento + 1))
        sleep 0.7
    done
    return 1
}

mostrar_animado() {
    local f
    f="$(resolver "${1:-}")"
    if [ -z "$f" ] || [ -f "$ESTADO_JUEGO" ] \
        || ! command -v mpvpaper >/dev/null 2>&1; then
        # Sin mpvpaper o en Modo Juego: estatico, nunca pantalla negra,
        # y sin pisar la eleccion animada guardada.
        mostrar_estatico "$(respaldo)" 0
        return $?
    fi
    guardar "$f"
    parar
    # no-audio + loop: fondo vivo sin sonido y sin gastar de mas.
    nohup mpvpaper -o "no-audio loop" '*' "$f" >/dev/null 2>&1 &
}

aplicar() {
    local f=""
    [ -f "$ACTUAL" ] && f="$(cat "$ACTUAL" 2>/dev/null)"
    f="$(resolver "$f")"
    if [ -n "$f" ] && es_video "$f"; then
        mostrar_animado "$f"
    else
        # Estatico (o fondo-actual vacio/roto: mostrar_estatico cae al
        # respaldo y lo deja guardado, asi el proximo inicio ya entra
        # con fondo sin que el usuario toque nada).
        mostrar_estatico "$f" 1
    fi
}

case "${1:-aplicar}" in
    aplicar) aplicar ;;
    animado)
        f="$(resolver "${2:-}")"
        if [ -z "$f" ]; then
            f="$(ls "$WALL"/*.mp4 "$WALL"/*.webm "$WALL"/*.mkv \
                "$WALL"/*.mov 2>/dev/null | head -n1)"
        fi
        if [ -z "$f" ] || [ ! -f "$f" ]; then
            notify-send "Selene OS" "Pon un video en ~/.config/selene/wallpapers/ y vuelve a tocar Fondo animado" 2>/dev/null
            exit 1
        fi
        mostrar_animado "$f"
        ;;
    estatico)
        # Si el archivo pedido no existe (p. ej. el PNG del tema no se
        # genero), se muestra y se guarda el respaldo en vez de dejar
        # fondo-actual apuntando a la nada.
        mostrar_estatico "${2:-$WALL/selene.png}" 1
        ;;
    *) echo "Uso: selene-fondo.sh [aplicar|animado|estatico] [archivo]"; exit 2 ;;
esac
