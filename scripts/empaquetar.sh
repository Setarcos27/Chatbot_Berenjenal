#!/usr/bin/env bash
#
# empaquetar.sh — Prepara los dos artefactos desplegables del proyecto.
#
#   ./scripts/empaquetar.sh
#
# Hace dos cosas:
#   1. Copia el CSS y el JS del plugin a chat-page/assets/, para que la página
#      estática use exactamente el mismo widget (una sola fuente de verdad:
#      chatbot-berenjenal-widget/assets/).
#   2. Reempaqueta chatbot-berenjenal-widget.zip (Plugins → Añadir nuevo →
#      Subir plugin, en un WordPress con planes de pago o autoalojado).
#
# Avisa si chat-page/config.js sigue con la URL del backend sin rellenar.

set -euo pipefail

RAIZ="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PLUGIN="$RAIZ/chatbot-berenjenal-widget"
PAGINA="$RAIZ/chat-page"
ZIP="$RAIZ/chatbot-berenjenal-widget.zip"

# --- 0. Comprobaciones -------------------------------------------------------
if [ ! -f "$PLUGIN/chatbot-berenjenal-widget.php" ]; then
	echo "ERROR: no encuentro el plugin en $PLUGIN" >&2
	exit 1
fi

# --- 1. Sincronizar assets del plugin → página estática ----------------------
mkdir -p "$PAGINA/assets/css" "$PAGINA/assets/js"
cp "$PLUGIN/assets/css/chatbot-style.css" "$PAGINA/assets/css/chatbot-style.css"
cp "$PLUGIN/assets/js/chatbot-widget.js"  "$PAGINA/assets/js/chatbot-widget.js"
echo "✔ Assets sincronizados en chat-page/assets/"

# --- 2. Aviso si el endpoint sigue sin configurar ---------------------------
if grep -q 'PON-AQUI-TU-BACKEND' "$PAGINA/config.js"; then
	echo ""
	echo "⚠  chat-page/config.js todavía tiene la URL de ejemplo."
	echo "   Edita el campo \"endpoint\" con tu backend real (…/chat) antes de publicar."
	echo ""
fi

# --- 3. Reempaquetar el plugin de WordPress ---------------------------------
if command -v zip >/dev/null 2>&1; then
	rm -f "$ZIP"
	( cd "$RAIZ" && zip -r -q -X "$ZIP" "chatbot-berenjenal-widget" \
		-x '*.DS_Store' '*__MACOSX*' '*.git*' )
	echo "✔ Plugin empaquetado: chatbot-berenjenal-widget.zip ($(du -h "$ZIP" | cut -f1))"
else
	echo "⚠ 'zip' no está instalado: se omite el reempaquetado del plugin." >&2
	echo "   (En Debian/Ubuntu: sudo apt install zip)" >&2
fi

# --- 4. Recordatorio --------------------------------------------------------
echo ""
echo "Siguiente paso:"
echo "  · Página de chat → sube el contenido de chat-page/ a Netlify, Cloudflare Pages o GitHub Pages."
echo "  · WordPress      → Plugins → Añadir nuevo → Subir plugin (solo planes de pago o WP autoalojado)."
