#!/usr/bin/env bash
# Cambiar el tema de colores de Selene OS sin cerrar sesion.
# Uso: cambiar-tema.sh [<tema>|lista|actual|generar-fondo <tema>]
# Temas v3.24: selene lavanda ciberpunk oceano bosque atardecer verde gris
# (cualquier id con su temas/<id>.json; el fondo .png se genera del
# degradado del tema si no existe, p. ej. temas nuevos del selector).
# Instalado en ~/.config/selene/theme/ junto a la carpeta temas/.
# Aplica a Hyprland (bordes/sombra, via hypr/tema.conf) y a Quickshell
# (barra/dashboard, regenerando quickshell/Theme.qml; Quickshell recarga
# solo al detectar el cambio). Para SDDM deja anotado el tema elegido en
# sddm-tema.txt: la pantalla de entrada se actualiza con permisos de
# administrador, no desde la sesion del usuario.
set -euo pipefail

DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TEMAS="$DIR/temas"
CONFIG="${XDG_CONFIG_HOME:-$HOME/.config}"
# Auto-reparacion: los packs visuales llegan sin +x (v3.26).
chmod +x "$DIR/cambiar-tema.sh" "$CONFIG/hypr/selene-fondo.sh" \
    "$CONFIG/hypr/modo-juego.sh" 2>/dev/null || true

listar() {
    echo "Temas de Selene OS:"
    for f in "$TEMAS"/*.json; do
        id="$(basename "$f" .json)"
        desc="$(sed -n 's/.*"descripcion": "\([^"]*\)".*/\1/p' "$f" | head -1)"
        echo "  $id - $desc"
    done
}

actual() {
    if [ -f "$DIR/theme-activo.json" ]; then
        sed -n 's/.*"id": "\([^"]*\)".*/\1/p' "$DIR/theme-activo.json" | head -1
    else
        echo "selene"
    fi
}

SOLO_FONDO=0
case "${1:-lista}" in
    lista) listar; echo "Activo: $(actual)"; exit 0 ;;
    actual) actual; exit 0 ;;
    generar-fondo)
        if [[ "${2:-}" =~ ^[a-z0-9-]+$ ]]; then TEMA="$2"; SOLO_FONDO=1
        else echo "Tema no conocido: ${2:-}" >&2; listar >&2; exit 1; fi ;;
    *)
        if [[ "$1" =~ ^[a-z0-9-]+$ ]]; then TEMA="$1"
        else echo "Tema no conocido: $1" >&2; listar >&2; exit 1; fi ;;
esac

JSON="$TEMAS/$TEMA.json"
[ -f "$JSON" ] || { echo "No existe $JSON" >&2; exit 1; }

# Leer un color "#rrggbb" o "#rrggbbaa" del JSON (formato controlado por nosotros)
color() {
    sed -n "s/.*\"$1\": \"\(#[0-9a-fA-F]*\)\".*/\1/p" "$JSON" | head -1
}
sin_numeral() { echo "${1#\#}"; }

FONDO="$(color fondo)"; SUPERFICIE="$(color superficie)"
TRANSLUCIDA="$(color superficieTranslucida)"
TEXTO="$(color texto)"; TEXTO_SUAVE="$(color textoSuave)"
ACENTO1="$(color acento1)"; ACENTO2="$(color acento2)"
ACENTO_SUAVE="$(color acentoSuave)"; BORDE="$(color borde)"
NOMBRE="$(sed -n 's/.*"nombre": "\([^"]*\)".*/\1/p' "$JSON" | head -1)"

# Fondo PNG del tema: si no existe (temas nuevos v3.24 viajan como
# SVG para la vista previa), se genera aqui con los colores del tema
# (degradado + brillo + luna) y queda en wallpapers/<tema>.png.
generar_png() {
    local destino="$(cd "$DIR/.." && pwd)/wallpapers/$TEMA.png"
    [ -f "$destino" ] && return 0
    mkdir -p "$(cd "$DIR/.." && pwd)/wallpapers"
    FONDO="$FONDO" SUPERFICIE="$SUPERFICIE" ACENTO1="$ACENTO1" \
    ACENTO2="$ACENTO2" ACENTO_SUAVE="$ACENTO_SUAVE" DESTINO="$destino" \
    python3 - <<'PYEOF'
import os
from PIL import Image, ImageChops, ImageDraw, ImageFilter
def rgb(h):
    h = h.lstrip("#"); return tuple(int(h[i:i+2], 16) for i in (0, 2, 4))
fondo, sup = rgb(os.environ["FONDO"]), rgb(os.environ["SUPERFICIE"])
a1, a2 = rgb(os.environ["ACENTO1"]), rgb(os.environ["ACENTO2"])
suave = rgb(os.environ["ACENTO_SUAVE"])
W, H = 1600, 900
base = Image.new("RGB", (256, 256))
for y in range(256):
    for x in range(256):
        t = (x + y) / 510.0
        c = tuple(int(fondo[i] + (sup[i] - fondo[i]) * min(t * 1.6, 1)) for i in range(3)) if t < 0.6 else \
            tuple(int(sup[i] + (a2[i] - sup[i]) * (t - 0.6) / 0.4) for i in range(3))
        base.putpixel((x, y), c)
img = base.resize((W, H), Image.BILINEAR).convert("RGBA")
for cx, cy, r, col in [(1250, 180, 520, a1), (240, 760, 560, a2)]:
    glow = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    ImageDraw.Draw(glow).ellipse([cx-r, cy-r, cx+r, cy+r], fill=col + (110,))
    img.alpha_composite(glow.filter(ImageFilter.GaussianBlur(160)))
d = ImageDraw.Draw(img)
for x0 in (-100, 150, 400, 900):
    d.line([(x0, H), (x0 + 800, 0)], fill=a2 + (70,), width=2)
luna = Image.new("RGBA", (W, H), (0, 0, 0, 0))
dl = ImageDraw.Draw(luna)
dl.ellipse([1132, 92, 1368, 328], fill=suave + (235,))
dl.ellipse([1210, 80, 1420, 290], fill=(0, 0, 0, 0))
mascara = Image.new("L", (W, H), 255)
ImageDraw.Draw(mascara).ellipse([1210, 80, 1420, 290], fill=0)
luna.putalpha(ImageChops.multiply(luna.getchannel('A'), mascara))
img.alpha_composite(luna)
img.convert("RGB").save(os.environ["DESTINO"], optimize=True)
PYEOF
}

if [ "$SOLO_FONDO" = "1" ]; then
    generar_png
    echo "$(cd "$DIR/.." && pwd)/wallpapers/$TEMA.png"
    exit 0
fi

# 1) Tema activo (lo lee quien necesite saber el tema actual)
cp "$JSON" "$DIR/theme-activo.json"

# 2) Hyprland: hyprland.conf carga este archivo al final (source), asi que
#    estos valores pisan los de por defecto sin tocar la config principal.
mkdir -p "$CONFIG/hypr"
cat > "$CONFIG/hypr/tema.lua" <<EOF
-- Generado por cambiar-tema.sh - tema: $NOMBRE ($TEMA). No editar a mano.
hl.config({
  general = { col = {
    active_border = { colors = { "rgba($(sin_numeral "$ACENTO1")ff)", "rgba($(sin_numeral "$ACENTO2")ff)" }, angle = 45 },
    inactive_border = "rgba($(sin_numeral "$BORDE")aa)",
  } },
  decoration = { shadow = { color = "rgba($(sin_numeral "$FONDO")88)" } },
})
EOF
# Hyprland recarga solo al cambiar el archivo; reload explicito por si acaso.
if command -v hyprctl >/dev/null 2>&1 && [ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ]; then
    hyprctl reload >/dev/null 2>&1 || true
fi

# 3) Quickshell: regenerar Theme.qml. El panel translucido pasa de
#    #rrggbbaa (JSON) a #aarrggbb (formato de color de Qt).
RGB="${TRANSLUCIDA:1:6}"; ALFA="${TRANSLUCIDA:7:2}"
mkdir -p "$CONFIG/quickshell"
cat > "$CONFIG/quickshell/Theme.qml" <<EOF
pragma Singleton
import QtQuick

// Generado por cambiar-tema.sh - tema: $NOMBRE ($TEMA). No editar a mano.
// Fuente: ~/.config/selene/theme/temas/$TEMA.json
QtObject {
    readonly property color fondo: "$FONDO"
    readonly property color panel: "#$ALFA$RGB"
    readonly property color panelSolido: "$SUPERFICIE"
    readonly property color acento1: "$ACENTO1"
    readonly property color acento2: "$ACENTO2"
    readonly property color acentoSuave: "$ACENTO_SUAVE"
    readonly property color texto: "$TEXTO"
    readonly property color textoSuave: "$TEXTO_SUAVE"
    readonly property color borde: "$BORDE"
    readonly property int radio: 14
    readonly property string fuente: "JetBrainsMono Nerd Font"
}
EOF

# 4) Fondo de pantalla: hyprpaper.conf persistente + cambio en caliente
#    si hyprpaper esta corriendo. Los fondos viven en ../wallpapers/
#    respecto a este script (~/.config/selene/wallpapers/).
FONDO_IMG="$(cd "$DIR/.." && pwd)/wallpapers/$TEMA.png"
[ -f "$FONDO_IMG" ] || generar_png || true
[ -f "$FONDO_IMG" ] || FONDO_IMG="$(cd "$DIR/.." && pwd)/wallpapers/$TEMA.svg"
mkdir -p "$CONFIG/selene"
printf '%s\n' "$FONDO_IMG" > "$CONFIG/selene/fondo-actual"
if command -v swaybg >/dev/null 2>&1 && [ -n "${WAYLAND_DISPLAY:-}" ] && [ -f "$FONDO_IMG" ]; then
    pkill -x swaybg >/dev/null 2>&1 || true
    sleep 0.2
    nohup swaybg -i "$FONDO_IMG" -m fill >/dev/null 2>&1 &
fi

# 5) SDDM: queda anotado cual aplicar (requiere administrador; las
#    variantes selene/selene-gris/selene-verde ya existen en el pack).
cat > "$DIR/sddm-tema.txt" <<EOF
Tema elegido para la pantalla de entrada (SDDM): $NOMBRE ($TEMA)
fondo=$FONDO superficie=$SUPERFICIE texto=$TEXTO textoSuave=$TEXTO_SUAVE
acento1=$ACENTO1 acento2=$ACENTO2 acentoSuave=$ACENTO_SUAVE borde=$BORDE
EOF

command -v notify-send >/dev/null 2>&1 && \
    notify-send "Selene OS" "Tema aplicado: $NOMBRE" || true
echo "Tema aplicado: $NOMBRE ($TEMA). SDDM queda anotado en sddm-tema.txt."
