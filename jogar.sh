#!/usr/bin/env bash
# Roda o jogo. Na primeira vez (ou com --reimportar) importa os recursos.
cd "$(dirname "$0")"
GODOT="${GODOT:-godot}"
if [ ! -f .godot/global_script_class_cache.cfg ] || [ "$1" = "--reimportar" ]; then
	echo "Importando recursos (só na primeira vez)..."
	"$GODOT" --headless --path . --import
	[ "$1" = "--reimportar" ] && shift
fi
exec "$GODOT" --path . "$@"
