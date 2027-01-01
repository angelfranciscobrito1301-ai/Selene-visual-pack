#!/usr/bin/env bash
# Supervisor cava de Selene: UNA sola instancia por usuario.
# - flock: si ya hay supervisor, este sale sin arrancar otro cava.
# - Al arrancar mata huerfanos de la version anterior (bucle bash
#   con /tmp/selene-cava.conf) y cava sueltos de este supervisor.
# - Sin audio en reproduccion (pactl State: RUNNING) cava ni
#   arranca; con 6 s de silencio se apaga y espera 15 s.
# - En Modo Juego apaga cava y avisa __SELENE_JUEGO__ a la shell.
# - Limites: 8 fps, nice 10, RSS max 96 MiB, 128 descriptores.
#   Si cava muere al instante, espera 5 s (nada de bucle caliente).
set -u
RUNTIME="${XDG_RUNTIME_DIR:-/tmp}"
ESTADO_JUEGO="$RUNTIME/selene-modo-juego"
CONFIG="$RUNTIME/selene-cava.conf"
SILENCIO_MAX="${SELENE_CAVA_SILENCIO_SEG:-6}"
ESPERA_SILENCIO="${SELENE_CAVA_ESPERA_SEG:-15}"
POLL="${SELENE_CAVA_POLL_SEG:-2}"
command -v cava >/dev/null 2>&1 || exit 0

exec 9>"$RUNTIME/selene-cava.lock" || exit 0
flock -n 9 || exit 0

# Huerfanos de la version anterior y de un supervisor muerto a la
# fuerza. Solo patrones exactos de Selene, nunca el cava del usuario.
for pid in $(pgrep -f '/tmp/selene-cava\.conf' 2>/dev/null) \
           $(pgrep -f "cava -p $CONFIG" 2>/dev/null); do
    [ "$pid" != "$$" ] && kill "$pid" 2>/dev/null
done

printf '[general]\nbars=48\nframerate=8\n[output]\nmethod=raw\nraw_target=/dev/stdout\ndata_format=ascii\nascii_max_range=100\n' > "$CONFIG"

HIJO=""
LECTOR=""
detener() {
    if [ -n "$HIJO" ] && kill -0 "$HIJO" 2>/dev/null; then
        kill "$HIJO" 2>/dev/null
        wait "$HIJO" 2>/dev/null
    fi
    HIJO=""
    if [ -n "$LECTOR" ]; then
        exec {LECTOR}<&- 2>/dev/null
        LECTOR=""
    fi
}
trap 'detener; exit 0' TERM INT HUP
trap detener EXIT

hay_audio() {
    # Sin pactl o con error: se intenta cava igual y manda el
    # vigilante de silencio. Con pactl bien: solo si algo suena.
    command -v pactl >/dev/null 2>&1 || return 0
    local salida
    salida="$(pactl list sink-inputs 2>/dev/null)" || return 0
    [ -n "$salida" ] || return 1
    printf '%s\n' "$salida" | grep -q 'State: RUNNING'
}

lanzar() {
    if command -v prlimit >/dev/null 2>&1; then
        exec nice -n 10 prlimit --rss=100663296 --nofile=128 \
            cava -p "$CONFIG" 2>/dev/null
    else
        exec nice -n 10 cava -p "$CONFIG" 2>/dev/null
    fi
}

avisado_juego=0
while true; do
    if [ -f "$ESTADO_JUEGO" ]; then
        if [ "$avisado_juego" = 0 ]; then
            echo "__SELENE_JUEGO__"
            avisado_juego=1
        fi
        sleep "$POLL"
        continue
    fi
    avisado_juego=0
    if ! hay_audio; then
        sleep "$POLL"
        continue
    fi

    coproc CAVA { lanzar; }
    HIJO="$CAVA_PID"
    LECTOR="${CAVA[0]}"
    inicio="$SECONDS"
    ultimo_sonido="$SECONDS"
    murio_solo=0
    while kill -0 "$HIJO" 2>/dev/null; do
        if [ -f "$ESTADO_JUEGO" ]; then
            detener
            echo "__SELENE_JUEGO__"
            avisado_juego=1
            break
        fi
        if IFS= read -r -t 1 linea <&"$LECTOR"; then
            printf '%s\n' "$linea"
            if printf '%s' "$linea" | grep -Eq '(^|;)([3-9]|[1-9][0-9]+)(;|$)'; then
                ultimo_sonido="$SECONDS"
            elif [ $((SECONDS - ultimo_sonido)) -ge "$SILENCIO_MAX" ]; then
                detener
                sleep "$ESPERA_SILENCIO"
                break
            fi
        elif ! kill -0 "$HIJO" 2>/dev/null; then
            murio_solo=1
            break
        elif [ $((SECONDS - ultimo_sonido)) -ge "$SILENCIO_MAX" ]; then
            detener
            sleep "$ESPERA_SILENCIO"
            break
        fi
    done
    detener
    # Muerte instantanea (sin dispositivo, limite RSS): respiro.
    if [ "$murio_solo" = 1 ] && [ $((SECONDS - inicio)) -lt 5 ] \
       && [ ! -f "$ESTADO_JUEGO" ]; then
        sleep 5
    fi
done
